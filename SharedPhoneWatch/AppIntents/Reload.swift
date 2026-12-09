//
//  Reload.swift
//  LibreWrist
//
//  Created by Peter Müller on 10.10.24.
//



import AppIntents

struct ReloadWidgetIntent: AppIntent {
    static var title: LocalizedStringResource = "Reload widget"
    static var description = IntentDescription("Reload widget.")

    init() {}

    func perform() async throws -> some IntentResult {
        return .result()
    }
}

/// Opens FLwatch on the insulin entry screen: the "+" button of the Home Screen widgets.
struct OpenInsulinEntryIntent: AppIntent {
    static var title: LocalizedStringResource = "Add insulin"
    static var description = IntentDescription("Open FLwatch to record an insulin dose.")
    static var openAppWhenRun: Bool = true
    static var isDiscoverable: Bool = false

    /// Set by the intent and cleared by the app once it shows the insulin entry screen.
    static let requestKey = "openInsulinEntryRequested"
    static let requestNotification = Notification.Name("FLwatchOpenInsulinEntryRequested")

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        UserDefaults.group.set(true, forKey: Self.requestKey)
        NotificationCenter.default.post(name: Self.requestNotification, object: nil)
        return .result()
    }
}
