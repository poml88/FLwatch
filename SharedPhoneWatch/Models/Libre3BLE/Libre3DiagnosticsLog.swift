//
//  Libre3DiagnosticsLog.swift
//  FLwatch
//
//  Content policy, in two tiers:
//
//  * Support-safe rings — the rare-event ring, notable-event ring, and reconnect
//    trace may carry event names, durations, counts, error names and codes
//    (including CoreBluetooth's localized error text), signal strength, battery
//    level, sensor life counts, host and workout state, the scanner generation,
//    and GATT characteristic names or UUIDs. Characteristic UUIDs are protocol
//    constants. They must never carry glucose values, identifiers (sensor serial,
//    peripheral UUID, receiver ID, or account ID), credentials, keys or PINs, or
//    BLE payloads. The support-email blocks draw on these rings, while the
//    clipboard export and the watch log fetched over WatchConnectivity carry them
//    whole. That is why this policy applies to every line, not just those in the
//    email. The trace is a separate, bounded per-attempt timeline; it must never
//    be written into either event ring. `Libre3DirectManager.supportSafeDescription(for:)`
//    follows the same policy.
//  * Local stuck-glucose evidence — a maximum of ten anomaly snapshots. Each
//    contains only eight compact decoded realtime fingerprints; no decrypted
//    plaintext, credentials, or sensor identifiers. It is written only when the
//    stuck detector fires, exported only by an explicit developer clipboard
//    action, and never folded into a support email.
//

import Foundation

/// Compact evidence retained only when the diagnostic stuck detector fires.
/// Frames are kept as raw scalar fields so formatting work happens only when the
/// developer opens or exports the evidence.
struct Libre3StuckEvidenceSnapshot: Codable, Identifiable, Equatable {
    struct Frame: Codable, Equatable {
        let receivedAt: Date
        let lifeCount: UInt16
        let currentWord: UInt16
        let uncappedCurrentMgDL: UInt16
        let currentGlucoseMgDL: UInt16?
        let dqErrorRaw: UInt16
        let sensorConditionRaw: UInt8
        let actionableStatus: UInt8
        let rateOfChangeRaw: Int16
        let trendAndStatusByte: UInt8
        let isUsable: Bool
    }

    let id: UUID
    let detectedAt: Date
    let run: Int
    let frames: [Frame]
}

@MainActor
enum Libre3DiagnosticsLog {
    private static let storageEntryLimit = 100
    private static let supportEntryLimit = 20
    private static let supportCharacterLimit = 1_500
    // Increase the export cap whenever the ring grows, or 
    // WatchConnectivity truncates it on the way to the phone.
    static let reconnectTraceStorageEntryLimit = 120
    static let watchConnectivityExportByteLimit = 30 * 1_024
    private static let reconnectTraceSupportEntryLimit = 12
    private static let reconnectTraceSupportCharacterLimit = 1_200
    private static let notableEventStorageEntryLimit = 50
    private static let stuckSnapshotStorageLimit = 10
    nonisolated private static let truncationMarker = "…truncated"

    /// Entries stay in UTC internally so persisted rings retain one sortable format.
    private static let storageTimestampFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter
    }()

    /// Human-readable diagnostics use the device's current time zone.
    private static let localTimestampFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        formatter.timeZone = TimeZone.current
        return formatter
    }()

    /// Records rare events only. Do not add per-reading events, lifecycle
    /// backoff retries, or ESA/data-quality episodes here.
    static func record(_ event: String) {
        let entry = timestamped(event, at: Date())
        SharedData.libre3DiagnosticEvents = appending(
            entry, to: SharedData.libre3DiagnosticEvents, limit: storageEntryLimit
        )
        NotificationCenter.default.post(name: .libre3DiagnosticsDidChange, object: nil)
    }

    /// Records a genuinely important line in both the general rare-event ring
    /// and the longer-lived notable-event ring using one identical timestamp.
    static func recordNotable(_ event: String, at date: Date = Date()) {
        let entry = timestamped(event, at: date)
        SharedData.libre3DiagnosticEvents = appending(
            entry, to: SharedData.libre3DiagnosticEvents, limit: storageEntryLimit
        )
        SharedData.libre3NotableEvents = appending(
            entry, to: SharedData.libre3NotableEvents, limit: notableEventStorageEntryLimit
        )
        NotificationCenter.default.post(name: .libre3DiagnosticsDidChange, object: nil)
    }

    static func recentEntries(limit: Int) -> [String] {
        guard limit > 0 else { return [] }
        return SharedData.libre3DiagnosticEvents
            .suffix(limit)
            .reversed()
            .map { localizedEntry($0) }
    }

    /// Records the compact connect/reconnect timeline separately from the
    /// rare-event ring. Callers must follow the same support-safe content policy.
    static func traceReconnect(_ line: String) {
        let entry = timestamped(line, at: Date())
        SharedData.libre3ReconnectTrace = appending(
            entry, to: SharedData.libre3ReconnectTrace, limit: reconnectTraceStorageEntryLimit
        )
        NotificationCenter.default.post(name: .libre3DiagnosticsDidChange, object: nil)
    }

    static func notableEntries() -> [String] {
        SharedData.libre3NotableEvents.reversed().map { localizedEntry($0) }
    }

    // MARK: - Stuck-glucose evidence (local developer diagnostics)

    /// Decode the compact snapshot ring. The raw key previously held the removed
    /// high-volume stream format; if that obsolete payload is encountered, clear
    /// it once instead of retaining or repeatedly trying to decode it.
    private static func storedStuckSnapshots() -> [Libre3StuckEvidenceSnapshot] {
        if let snapshots = SharedData.store.getArray(
            [Libre3StuckEvidenceSnapshot].self,
            forKey: .libre3StuckSnapshots
        ) {
            return snapshots
        }
        if SharedData.store.object(forKey: DefaultsKey.libre3StuckSnapshots.rawValue) != nil {
            SharedData.store.removeObject(forKey: DefaultsKey.libre3StuckSnapshots.rawValue)
        }
        return []
    }

    /// Retained anomaly snapshots, newest first.
    static func stuckSnapshots() -> [Libre3StuckEvidenceSnapshot] {
        storedStuckSnapshots().reversed()
    }

    /// One persistence write per detected anomaly — never per packet.
    static func recordStuckSnapshot(
        run: Int,
        frames: [Libre3StuckEvidenceSnapshot.Frame],
        at detectedAt: Date = Date()
    ) {
        var snapshots = storedStuckSnapshots()
        snapshots.append(
            Libre3StuckEvidenceSnapshot(
                id: UUID(),
                detectedAt: detectedAt,
                run: run,
                frames: frames
            )
        )
        if snapshots.count > stuckSnapshotStorageLimit {
            snapshots.removeFirst(snapshots.count - stuckSnapshotStorageLimit)
        }
        SharedData.store.setArray(snapshots, forKey: .libre3StuckSnapshots)
        NotificationCenter.default.post(name: .libre3DiagnosticsDidChange, object: nil)
    }

    static func stuckEvidenceExportText() -> String {
        let snapshots = stuckSnapshots()
        guard !snapshots.isEmpty else { return "" }
        let header = "\(appBuildDescription) — Libre 3 stuck-glucose evidence exported \(localTimestamp(from: Date()))"
        let blocks = snapshots.map { snapshot -> String in
            let head = "\(localTimestamp(from: snapshot.detectedAt)) run=\(snapshot.run)"
            let frames = snapshot.frames.map { frame in
                let glucose = frame.currentGlucoseMgDL.map(String.init) ?? "nil"
                let word = String(format: "0x%04x", Int(frame.currentWord))
                let dq = String(format: "0x%04x", Int(frame.dqErrorRaw))
                let trendStatus = String(format: "0x%02x", Int(frame.trendAndStatusByte))
                return "    \(localTimestamp(from: frame.receivedAt)) lc=\(frame.lifeCount) glucose=\(glucose) uncapped=\(frame.uncappedCurrentMgDL) word=\(word) dq=\(dq) condition=\(frame.sensorConditionRaw) actionable=\(frame.actionableStatus) rocRaw=\(frame.rateOfChangeRaw) trendStatus=\(trendStatus) usable=\(frame.isUsable)"
            }
            return ([head] + frames).joined(separator: "\n")
        }
        return ([header, ""] + blocks).joined(separator: "\n")
    }

    static func clearStuckSnapshots() {
        SharedData.store.removeObject(forKey: DefaultsKey.libre3StuckSnapshots.rawValue)
        NotificationCenter.default.post(name: .libre3DiagnosticsDidChange, object: nil)
    }

    /// All retained rare events and reconnect-trace lines, newest first.
    /// Both rings remain separate on the write side. The newest workout tally is
    /// promoted above later teardown lines so the fetched watch log opens with
    /// the workout-level result.
    static func mergedEntries() -> [String] {
        prioritizingLatestWorkoutTally(
            (SharedData.libre3DiagnosticEvents + SharedData.libre3ReconnectTrace)
                .sorted(by: >)
        )
            .map { localizedEntry($0) }
    }

    nonisolated static func prioritizingLatestWorkoutTally(
        _ newestFirstEntries: [String]
    ) -> [String] {
        guard let index = newestFirstEntries.firstIndex(where: {
            $0.contains(" workout-tally ")
        }), index != newestFirstEntries.startIndex else {
            return newestFirstEntries
        }
        var entries = newestFirstEntries
        let tally = entries.remove(at: index)
        entries.insert(tally, at: 0)
        return entries
    }

    /// Clipboard export of lifetime stats plus every entry still retained by the
    /// three bounded rings. Unlike email, this applies no additional caps.
    static func fullExportText() -> String {
        let header = "\(appBuildDescription) — Libre 3 diagnostics exported \(localTimestamp(from: Date()))"
        let glucoseOnlyLastSeen = SharedData.libre3GlucoseOnlyDeathLastSeen
            .map { localTimestamp(from: $0) } ?? "never"
        #if os(watchOS)
        var gateEstimate = Libre3ReconnectGateEstimate(
            sensorID: SharedData.libre3ReconnectGateSensorID,
            dropTimes: SharedData.libre3ReconnectGateDropTimes
        )
        gateEstimate.trim(at: Date())
        if gateEstimate.dropTimes != SharedData.libre3ReconnectGateDropTimes {
            SharedData.libre3ReconnectGateDropTimes = gateEstimate.dropTimes
        }
        let reconnectGateStats = [
            "Reconnect gate estimate: \(gateEstimate.dropTimes.count) timeouts in 5.8 h · \(gateEstimate.isGateLikely ? "likely" : "no")"
        ]
        #else
        let reconnectGateStats: [String] = []
        #endif
        let notable = notableEntries()
        let merged = mergedEntries()
        // Built step by step: one long `+` chain of array literals exceeds the
        // type checker's time limit on slower machines.
        var lines: [String] = [
            header,
            "",
            "Lifetime stats:",
            "Glucose-only deaths: \(SharedData.libre3GlucoseOnlyDeathCount) · last \(glucoseOnlyLastSeen)",
        ]
        lines += reconnectGateStats
        lines += ["", "Notable events:"]
        lines += notable.isEmpty ? ["None"] : notable
        lines += ["", "Merged retained log:"]
        lines += merged.isEmpty ? ["None"] : merged
        return lines.joined(separator: "\n")
    }

    /// WatchConnectivity diagnostics are intentionally bounded below its
    /// practical payload ceiling. The export is ordered newest-first, so a
    /// prefix keeps the most useful entries when the oldest tail is discarded.
    static func watchConnectivityExportText() -> String {
        truncatingNewestFirstExport(
            fullExportText(),
            maxUTF8ByteCount: watchConnectivityExportByteLimit
        )
    }

    /// UTF-8-safe truncation kept nonisolated so the byte-boundary behavior can
    /// be unit tested without involving the diagnostics store.
    nonisolated static func truncatingNewestFirstExport(
        _ text: String,
        maxUTF8ByteCount: Int
    ) -> String {
        guard maxUTF8ByteCount > 0 else { return "" }
        guard text.utf8.count > maxUTF8ByteCount else { return text }

        let markedSuffix = "\n\(truncationMarker)"
        guard markedSuffix.utf8.count <= maxUTF8ByteCount else {
            return utf8Prefix(truncationMarker, maxByteCount: maxUTF8ByteCount)
        }

        let contentBudget = maxUTF8ByteCount - markedSuffix.utf8.count
        let prefix = utf8Prefix(text, maxByteCount: contentBudget)
        // Prefer dropping the partially retained oldest line. If the cap lands
        // in the first line, keep its safe prefix rather than returning no text.
        let retained: String
        if let lastNewline = prefix.lastIndex(of: "\n") {
            retained = String(prefix[..<lastNewline])
        } else {
            retained = prefix
        }
        return retained + markedSuffix
    }

    nonisolated private static func utf8Prefix(
        _ text: String,
        maxByteCount: Int
    ) -> String {
        guard maxByteCount > 0 else { return "" }
        var result = ""
        var byteCount = 0
        for character in text {
            let characterText = String(character)
            let characterByteCount = characterText.utf8.count
            guard byteCount + characterByteCount <= maxByteCount else { break }
            result.append(character)
            byteCount += characterByteCount
        }
        return result
    }

    /// Owns support-mail formatting. Both the count and character caps matter:
    /// `mailto:` URL length is constrained, and long entries can hit that limit
    /// well before the 20-entry bound.
    static func supportEmailBlock() -> String {
        let header = "Libre3 diagnostics:"
        var lines = [header]
        var characterCount = header.count

        for entry in recentEntries(limit: supportEntryLimit) {
            let addedCharacters = 1 + entry.count   // separating newline + entry
            guard characterCount + addedCharacters <= supportCharacterLimit else { break }
            lines.append(entry)
            characterCount += addedCharacters
        }

        guard lines.count > 1 else { return "" }
        return lines.joined(separator: "\n")
    }

    static func reconnectTraceEmailBlock() -> String {
        let header = "Libre3 reconnect trace:"
        var lines = [header]
        var characterCount = header.count

        for storedEntry in SharedData.libre3ReconnectTrace
            .suffix(reconnectTraceSupportEntryLimit)
            .reversed() {
            let entry = localizedEntry(storedEntry)
            let addedCharacters = 1 + entry.count   // separating newline + entry
            guard characterCount + addedCharacters <= reconnectTraceSupportCharacterLimit else { break }
            lines.append(entry)
            characterCount += addedCharacters
        }

        guard lines.count > 1 else { return "" }
        return lines.joined(separator: "\n")
    }

    static func clear() {
        SharedData.libre3DiagnosticEvents = []
        NotificationCenter.default.post(name: .libre3DiagnosticsDidChange, object: nil)
    }

    static func clearReconnectTrace() {
        SharedData.libre3ReconnectTrace = []
        NotificationCenter.default.post(name: .libre3DiagnosticsDidChange, object: nil)
    }

    static func clearNotableEvents() {
        SharedData.libre3NotableEvents = []
        NotificationCenter.default.post(name: .libre3DiagnosticsDidChange, object: nil)
    }

    static func clearAllLogs() {
        // The reconnect-gate estimate mirrors system state, not log contents.
        SharedData.libre3DiagnosticEvents = []
        SharedData.libre3ReconnectTrace = []
        SharedData.libre3NotableEvents = []
        SharedData.store.removeObject(forKey: DefaultsKey.libre3StuckSnapshots.rawValue)
        NotificationCenter.default.post(name: .libre3DiagnosticsDidChange, object: nil)
    }

    static func resetLifetimeEventStats() {
        SharedData.libre3GlucoseOnlyDeathCount = 0
        SharedData.libre3GlucoseOnlyDeathLastSeen = nil
        NotificationCenter.default.post(name: .libre3DiagnosticsDidChange, object: nil)
    }

    /// Shared export header prefix, so the two clipboard exports always name the
    /// same build and identify which device produced the diagnostics.
    private static var appBuildDescription: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString")
            as? String ?? "unknown"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion")
            as? String ?? "unknown"
#if os(watchOS)
        let device = "Apple Watch"
#else
        let device = "iPhone"
#endif
        return "FLwatch \(version) (\(build)) on \(device)"
    }

    private static func timestamped(_ event: String, at date: Date) -> String {
        "\(storageTimestampFormatter.string(from: date)) \(event)"
    }

    private static func localTimestamp(from date: Date) -> String {
        // Refresh in case the device's time zone changed while the app was running.
        localTimestampFormatter.timeZone = TimeZone.current
        return localTimestampFormatter.string(from: date)
    }

    /// Converts the leading stored timestamp while leaving the diagnostic text intact.
    private static func localizedEntry(_ entry: String) -> String {
        guard let separator = entry.firstIndex(of: " ") else { return entry }
        let timestamp = String(entry[..<separator])
        guard let date = storageTimestampFormatter.date(from: timestamp) else { return entry }
        return localTimestamp(from: date) + String(entry[separator...])
    }

    private static func appending(_ entry: String, to existing: [String], limit: Int) -> [String] {
        var entries = existing
        entries.append(entry)
        if entries.count > limit {
            entries.removeFirst(entries.count - limit)
        }
        return entries
    }
}
