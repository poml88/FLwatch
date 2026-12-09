//
//  FLwatchFullGraphWidget.swift
//  LibreWrist
//
//  Created by Peter Mueller on 11.03.26.
//

import WidgetKit
import SwiftUI
import Charts

struct FLwatchFullGraphWidgetEntryView: View {
    var entry: FullGraphProvider.Entry
    
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) var colorScheme
    
    private var staleThreshold: TimeInterval { SharedData.cgmProviderKind.widgetStaleReadingAfter }
    
    var isStaleGlucose: Bool {
        Date().timeIntervalSince(entry.date) > staleThreshold && !(entry.lastGlucoseMeasurement.glucose.value <= 0)
    }
    
    var glucoseFontWeight: Font.Weight {
        isStaleGlucose ? .regular : .heavy
    }
    
    var glucose: String {
        if entry.lastGlucoseMeasurement.glucose.value <= 0 {
            return "--"
        }
        return entry.lastGlucoseMeasurement.glucose.value.asGlucose(glucoseUnitValue: entry.uom)
    }
    
    var currentIOB: String {
        if entry.currentIOB == -1 {
            return "-.-u"
        } else {
            return "\(String(format: "%.1f", entry.currentIOB))u"
        }
    }

    private var primaryColor: Color {
        colorScheme == .dark ? entry.lastGlucoseMeasurement.color.color : Color.black
    }

    private var secondaryColor: Color {
        colorScheme == .dark ? Color.gray : Color.black
    }

    /// No insulin on board at all: flag it, since it can mean a missed dose.
    private var hasNoIOB: Bool {
        entry.currentIOB == 0
    }

    /// Icon width when the icons stand in a column on the right, as in the large widget.
    private let rightIconColumnWidth: CGFloat = 24

    @ViewBuilder
    private var iobIcon: some View {
        if hasNoIOB {
            Image(systemName: "exclamationmark.triangle.fill")
                .imageScale(.small)
                .foregroundStyle(colorScheme == .dark ? Color.orange : Color.black)
        } else if entry.currentIOB > 0 {
            // Insulin still acting, decaying over time.
            Image(systemName: "chart.line.downtrend.xyaxis")
                .imageScale(.small)
                .foregroundStyle(secondaryColor)
        }
    }

    private var iobView: some View {
        HStack(spacing: 2) {
            iobIcon
            Text(currentIOB)
        }
    }

    /// Value first, icon after it in a fixed-width column, so values and icons line up on the right.
    private var iobViewIconOnRight: some View {
        HStack(spacing: 2) {
            Text(currentIOB)
            iobIcon
                .frame(width: rightIconColumnWidth)
        }
    }

    private var glucoseDelta: String? {
        WidgetGlucoseDelta.text(last: entry.lastGlucoseMeasurement, graph: entry.graph, uom: entry.uom)
    }

    private var unitLabel: String {
        GlucoseUnit(uom: entry.uom).description
    }

    /// Width template for the running timer: a timer text always fills the space it is given,
    /// so it is laid over an invisible text as wide as the longest value it will show for now.
    private var elapsedTemplate: String {
        Date.now.timeIntervalSince(entry.date) < 50 * 60 ? "00:00" : "0:00:00"
    }

    /// Time since the last reading. The icon is a separate view so it always takes the colour,
    /// and the digits sit on the icon's side of the template, never truncated.
    private func elapsedView(iconFont: Font = .subheadline.weight(.semibold), alignsRight: Bool = false) -> some View {
        HStack(spacing: alignsRight ? 2 : 3) {
            if !alignsRight {
                Image(systemName: "sensor")
                    .font(iconFont)
            }
            Text(verbatim: elapsedTemplate)
                .monospacedDigit()
                .lineLimit(1)
                .hidden()
                .overlay(alignment: alignsRight ? .trailing : .leading) {
                    Text(entry.date, style: .timer)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .multilineTextAlignment(alignsRight ? .trailing : .leading)
                }
            if alignsRight {
                // Digits, then the icon in the same right-hand column as the insulin icon.
                Image(systemName: "sensor")
                    .font(iconFont)
                    .frame(width: rightIconColumnWidth)
            }
        }
        .foregroundStyle(secondaryColor)
    }

    /// IOB and time since the last reading (and the delta, if asked) in one font, never truncated.
    private func footerRow(spacing: CGFloat, font: Font, iconFont: Font, showsDelta: Bool) -> some View {
        HStack(spacing: spacing) {
            if showsDelta, let glucoseDelta {
                Text(verbatim: glucoseDelta)
            }
            iobView
            elapsedView(iconFont: iconFont)
        }
        .font(font)
        .monospacedDigit()
        .lineLimit(1)
        .fixedSize()
        .foregroundColor(secondaryColor)
    }

    /// Opens FLwatch on the insulin entry screen.
    private var addInsulinButton: some View {
        Button(intent: OpenInsulinEntryIntent()) {
            Image(systemName: "plus")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(secondaryColor)
                .widgetRoundButton()
                .padding(2)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var refreshButton: some View {
        Button(intent: ReloadWidgetIntent()) {
            Image(systemName: "arrow.clockwise")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(secondaryColor)
                .widgetRoundButton()
                .padding(2)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    
    private var smallChartStyle: FullGraphWidgetChartStyle {
        .init(
            xAxisFont: .system(size: 7, weight: .regular),
            yAxisFont: .system(size: 7, weight: .regular),
            graphLineWidth: 2,
            graphPointSize: 4,
            minutePointSize: 4,
            overlayLineWidth: 1.5,
            insulinMarkerFontSize: 8,
            insulinAnnotationFont: .system(size: 7, weight: .regular)
        )
    }
    
    private var mediumChartStyle: FullGraphWidgetChartStyle {
        .init(
            xAxisFont: .system(size: 9, weight: .regular),
            yAxisFont: .system(size: 9, weight: .regular),
            graphLineWidth: 2,
            graphPointSize: 4,
            minutePointSize: 4,
            overlayLineWidth: 2,
            insulinMarkerFontSize: 10,
            insulinAnnotationFont: .system(size: 9, weight: .regular)
        )
    }
    
    private var largeChartStyle: FullGraphWidgetChartStyle {
        .init(
            xAxisFont: .system(size: 10, weight: .regular),
            yAxisFont: .system(size: 10, weight: .regular),
            graphLineWidth: 2,
            graphPointSize: 5,
            minutePointSize: 5,
            overlayLineWidth: 2,
            insulinMarkerFontSize: 12,
            insulinAnnotationFont: .system(size: 10, weight: .regular)
        )
    }

    /// Readings of the period the chart shows, for the statistics of the large widget.
    private var periodStats: FullGraphPeriodStats? {
        let start = Date.now.addingTimeInterval(-6 * 60 * 60)
        let values = entry.graph
            .filter { $0.glucose.value > 0 && $0.glucose.date >= start }
            .map(\.glucose.value)
        return FullGraphPeriodStats(values: values, targetLow: entry.targetLow, targetHigh: entry.targetHigh)
    }

    private var lastInsulinMarker: FullGraphGlucoseMeasurementIOBEntry.InsulinMarker? {
        entry.insulinMarkers.max { $0.timestamp < $1.timestamp }
    }

    private func statView<Value: View>(_ title: LocalizedStringKey, labelFont: Font, @ViewBuilder value: () -> Value) -> some View {
        VStack(spacing: 1) {
            Text(title)
                .font(labelFont)
                .textCase(.uppercase)
                .lineLimit(1)
            value()
                .font(.subheadline.weight(.heavy))
                .monospacedDigit()
                .lineLimit(1)
        }
    }

    /// Minimum, average, maximum and time of the last dose, all labels in one font.
    private func statsRow(labelFont: Font) -> some View {
        EqualColumns {
            statView("Min", labelFont: labelFont) {
                Text(verbatim: periodStats.map { $0.minimum.asGlucose(glucoseUnitValue: entry.uom) } ?? "--")
            }
            statView("Avg", labelFont: labelFont) {
                Text(verbatim: periodStats.map { $0.average.asGlucose(glucoseUnitValue: entry.uom) } ?? "--")
            }
            statView("Max", labelFont: labelFont) {
                Text(verbatim: periodStats.map { $0.maximum.asGlucose(glucoseUnitValue: entry.uom) } ?? "--")
            }
            // Only the time: the insulin on board at the top is what matters most.
            statView("Last dose", labelFont: labelFont) {
                if let marker = lastInsulinMarker {
                    Text(marker.timestamp, style: .time)
                } else {
                    Text(verbatim: "--")
                }
            }
        }
        // Thin lines between the four columns.
        .overlay {
            GeometryReader { proxy in
                ForEach(1..<4, id: \.self) { index in
                    Rectangle()
                        .fill(secondaryColor.opacity(0.35))
                        .frame(width: 1, height: proxy.size.height * 0.8)
                        .position(x: proxy.size.width * CGFloat(index) / 4, y: proxy.size.height / 2)
                }
            }
        }
    }

    private func rangeLegendItem(_ title: LocalizedStringKey, color: Color, percent: Int) -> some View {
        HStack(spacing: 3) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            Text(title)
            Text(verbatim: "\(percent)%")
                .fontWeight(.heavy)
                .monospacedDigit()
        }
    }

    private var largeWidget: some View {
        VStack(spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(verbatim: glucose)
                            .font(.system(size: 50, weight: glucoseFontWeight))
                            .strikethrough(isStaleGlucose)
                        Text(verbatim: entry.lastGlucoseMeasurement.trendArrow?.symbol ?? "-")
                            .font(.system(size: 38, weight: .heavy, design: .monospaced))
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .foregroundColor(primaryColor)
                    .widgetAccentable()
                    HStack(spacing: 6) {
                        Text(verbatim: unitLabel)
                        if let glucoseDelta {
                            Text(verbatim: glucoseDelta)
                                .fontWeight(.heavy)
                        }
                    }
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundColor(secondaryColor)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 6) {
                    HStack(spacing: 0) {
                        addInsulinButton
                        refreshButton
                    }
                    // Line the icon up with the right edge of the values below.
                    .padding(.trailing, -2)
                    // Values on the left of a column of icons, all lined up on the right.
                    iobViewIconOnRight
                    elapsedView(alignsRight: true)
                }
                .font(.body.weight(.heavy))
                .monospacedDigit()
                .lineLimit(1)
                .foregroundColor(secondaryColor)
            }

            graphView(style: largeChartStyle)
                .frame(maxHeight: .infinity)

            if let stats = periodStats {
                VStack(spacing: 4) {
                    TimeInRangeBar(stats: stats)
                    HStack(spacing: 10) {
                        rangeLegendItem("Low", color: .red, percent: stats.belowPercent)
                        rangeLegendItem("In range", color: .green, percent: stats.inRangePercent)
                        rangeLegendItem("High", color: .orange, percent: stats.abovePercent)
                    }
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                }
                .foregroundColor(secondaryColor)
            }

            // The first variant that fits is used, so all labels share one size.
            ViewThatFits(in: .horizontal) {
                statsRow(labelFont: .caption2.weight(.semibold))
                statsRow(labelFont: .system(size: 9, weight: .semibold))
            }
            .foregroundColor(secondaryColor)
            .padding(.top, 6)
        }
        .padding(16)
    }

    @ViewBuilder
    var body: some View {
        switch family {
        case .systemSmall:
            VStack {
                HStack {
                    Text(verbatim: glucose)
                        .font(.title2.weight(glucoseFontWeight))
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                        .foregroundColor(colorScheme == .dark ? entry.lastGlucoseMeasurement.color.color : Color.black)
                        .strikethrough(isStaleGlucose)
                    Text(verbatim: entry.lastGlucoseMeasurement.trendArrow?.symbol ?? "-")
                        .font(.title2.weight(.heavy).monospaced())
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                        .foregroundColor(colorScheme == .dark ? entry.lastGlucoseMeasurement.color.color : Color.black)
                    Spacer()
                }
                .overlay(alignment: .topTrailing) {
                    HStack(spacing: 0) {
                        // Opens FLwatch on the insulin entry screen.
                        Button(intent: OpenInsulinEntryIntent()) {
                            Image(systemName: "plus")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(colorScheme == .dark ? Color.gray : Color.black)
                                .widgetRoundButton()
                                .padding(EdgeInsets(top: 6, leading: 4, bottom: 4, trailing: 2))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Button(intent: ReloadWidgetIntent()) {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(colorScheme == .dark ? Color.gray : Color.black)
                                .widgetRoundButton()
                                // No content margins in this widget: keep clear of the rounded corner.
                                .padding(EdgeInsets(top: 6, leading: 2, bottom: 4, trailing: 12))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.leading, 24)
                .padding(.top, 5)
                .padding(.bottom, -2)

                graphView(style: smallChartStyle)

                // The first variant that fits is used, so the whole row always shares one size.
                ViewThatFits(in: .horizontal) {
                    footerRow(spacing: 5, font: .footnote.weight(.heavy), iconFont: .caption2.weight(.semibold), showsDelta: true)
                    footerRow(spacing: 5, font: .caption.weight(.heavy), iconFont: .caption2.weight(.semibold), showsDelta: true)
                    footerRow(spacing: 4, font: .caption2.weight(.heavy), iconFont: .caption2.weight(.semibold), showsDelta: true)
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 14)
                .padding(.bottom, 6)
            }
            .containerBackground(for: .widget) {
                if colorScheme == .dark {
                    Color.black
                } else {
                    WidgetRangeBackground(color: entry.lastGlucoseMeasurement.color.color)
                }
            }

        case .systemMedium:
            HStack(spacing: 0) {
                graphView(style: mediumChartStyle)
                    .padding()
                    .padding(.trailing, -10)

                VStack(spacing: 0) {
                    HStack {
                        Spacer()
                        addInsulinButton
                            // Keep the two buttons close together.
                            .padding(.trailing, -1)
                        refreshButton
                    }
                    Spacer(minLength: 0)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(verbatim: glucose)
                            .font(.system(size: 46, weight: glucoseFontWeight))
                            .strikethrough(isStaleGlucose)
                        Text(verbatim: entry.lastGlucoseMeasurement.trendArrow?.symbol ?? "-")
                            .font(.system(size: 34, weight: .heavy, design: .monospaced))
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .foregroundColor(primaryColor)
                    .widgetAccentable()
                    HStack(spacing: 6) {
                        Text(verbatim: unitLabel)
                        if let glucoseDelta {
                            Text(verbatim: glucoseDelta)
                                .fontWeight(.heavy)
                        }
                    }
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .foregroundColor(secondaryColor)
                    Spacer(minLength: 0)
                    ViewThatFits(in: .horizontal) {
                        footerRow(spacing: 8, font: .body.weight(.heavy), iconFont: .subheadline.weight(.semibold), showsDelta: false)
                        footerRow(spacing: 6, font: .subheadline.weight(.heavy), iconFont: .footnote.weight(.semibold), showsDelta: false)
                        footerRow(spacing: 6, font: .footnote.weight(.heavy), iconFont: .caption.weight(.semibold), showsDelta: false)
                    }
                }
                .frame(width: 150)
                .padding(.vertical, 8)
                .padding(.trailing, 10)
            }
            .containerBackground(for: .widget) {
                if colorScheme == .dark {
                    Color.black
                } else {
                    WidgetRangeBackground(color: entry.lastGlucoseMeasurement.color.color)
                }
            }
            
        case .systemLarge:
            largeWidget
                .containerBackground(for: .widget) {
                    if colorScheme == .dark {
                        Color.black
                    } else {
                        WidgetRangeBackground(color: entry.lastGlucoseMeasurement.color.color)
                    }
                }

        default:
            VStack(alignment: .center) {
                Text("default")
            }
            .containerBackground(for: .widget) {
                background()
            }
        }
    }
    
    fileprivate func graphView(style: FullGraphWidgetChartStyle) -> some View {
        FullGraphWidgetChart(entry: entry, showsAxes: true, style: style)
    }
}

/// Share of readings below, inside and above the target range, with the minimum,
/// average and maximum of the same readings.
private struct FullGraphPeriodStats {
    let below: Double
    let inRange: Double
    let above: Double
    let minimum: Int
    let average: Int
    let maximum: Int

    init?(values: [Int], targetLow: Int, targetHigh: Int) {
        guard let minimum = values.min(), let maximum = values.max() else { return nil }
        let count = Double(values.count)
        below = Double(values.filter { $0 < targetLow }.count) / count
        above = Double(values.filter { $0 > targetHigh }.count) / count
        inRange = max(0, 1 - below - above)
        self.minimum = minimum
        self.maximum = maximum
        average = Int((Double(values.reduce(0, +)) / count).rounded())
    }

    // Rounded so that the three shares always add up to 100 %.
    var belowPercent: Int { Int((below * 100).rounded()) }
    var abovePercent: Int { Int((above * 100).rounded()) }
    var inRangePercent: Int { max(0, 100 - belowPercent - abovePercent) }
}

/// Lays its subviews out in columns of equal width, each one centred in its column.
private struct EqualColumns: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        // Keep a little room on each side, clear of the separator lines.
        let neededWidth = ((sizes.map(\.width).max() ?? 0) + 8) * CGFloat(subviews.count)
        let height = sizes.map(\.height).max() ?? 0
        guard let proposedWidth = proposal.width, proposedWidth.isFinite else {
            return CGSize(width: neededWidth, height: height)
        }
        return CGSize(width: proposedWidth, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard !subviews.isEmpty else { return }
        let columnWidth = bounds.width / CGFloat(subviews.count)
        for (index, subview) in subviews.enumerated() {
            subview.place(
                at: CGPoint(x: bounds.minX + columnWidth * (CGFloat(index) + 0.5), y: bounds.midY),
                anchor: .center,
                proposal: ProposedViewSize(width: columnWidth, height: bounds.height)
            )
        }
    }
}

private struct TimeInRangeBar: View {
    let stats: FullGraphPeriodStats

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: 0) {
                Color.red.frame(width: proxy.size.width * stats.below)
                Color.green.frame(width: proxy.size.width * stats.inRange)
                Color.orange.frame(width: proxy.size.width * stats.above)
            }
        }
        .frame(height: 8)
        .clipShape(Capsule())
    }
}

private struct FullGraphWidgetChartStyle {
    let xAxisFont: Font
    let yAxisFont: Font
    let graphLineWidth: CGFloat
    let graphPointSize: CGFloat
    let minutePointSize: CGFloat
    let overlayLineWidth: CGFloat
    let insulinMarkerFontSize: CGFloat
    let insulinAnnotationFont: Font
}

private struct FullGraphWidgetChart: View {
    // The widget extension redraws this chart on every timeline entry, and it was
    // the biggest CPU cost there. These compact models let Charts render each
    // series as a vectorized plot instead of building a LineMark and a custom
    // SwiftUI symbol subtree for every reading.
    private struct GlucosePlotPoint {
        let timestamp: Date
        let value: Double
        let color: Color
        let strokeColor: Color
    }

    private struct PlotPoint {
        let timestamp: Date
        let value: Double
    }

    private var chartTimeLabel: LocalizedStringResource {
        LocalizedStringResource(
            "Time",
            comment: "Chart data label for the timestamp of glucose readings, insulin deliveries, insulin-on-board values, and activity values."
        )
    }

    let entry: FullGraphGlucoseMeasurementIOBEntry
    let showsAxes: Bool
    let style: FullGraphWidgetChartStyle

    @Environment(\.colorScheme) private var colorScheme
    
    //    private let glucoseLineColor = Color(red: 0.54, green: 0.56, blue: 0.60)
    private let minuteGlucoseColor = Color(red: 0.96, green: 0.78, blue: 0.18) // #F5C72E
    
    private var IOBMarksLineColor: Color { entry.lastGlucoseMeasurement.color.color == .orange ? Color(red: 0.90, green: 0.52, blue: 0.12) : .orange }
    
    private var rangeColorIfGlucoseGreen: Color { entry.lastGlucoseMeasurement.color.color == .green && colorScheme == .light ? Color(red: 0.90, green: 0.52, blue: 0.12) : .green }
    
    private let date: Date = Date.now
    
    private var chartXScaleMin: Date {
        date.addingTimeInterval(-6 * 60 * 60 - 10 * 60)
    }
    
    private var chartXScaleMax: Date {
        date
    }
    
    private var chartYScaleMin: Double {
        entry.uom == 0 ? 2.75 : 50
    }
    
    private var chartYScaleMax: Double {
        let maxGlucoseValue = max(
            entry.maxBG,
            entry.graph.map(\.glucose.value).max() ?? 0,
            entry.minutePoints.map(\.valueInMgPerDl).max() ?? 0
        )
        if maxGlucoseValue > 350 {
            return entry.uom == 0 ? 27 : 500
        } else if maxGlucoseValue > 250 {
            return entry.uom == 0 ? 21 : 350
        } else {
            return entry.uom == 0 ? 15 : 250
        }
    }
    
    private var yAxisStride: Double {
        entry.uom == 0 ? 5 : 100
    }
    
    private var quarterYAxisIOBCurve: Double {
        (chartYScaleMax - chartYScaleMin) / 4 + 0.25
    }
    
    private var chartYScaleMinIOBCurve: Double {
        entry.uom == 0 ? 3 : 50
    }
    
    private var maxIOB: Double {
        max(entry.maxIOB, 0.01)
    }
    
    private var maxActivity: Double {
        max(entry.maxActivity, 0.01)
    }
    
    private var targetLow: Double {
        scaledValue(entry.targetLow)
    }
    
    private var targetHigh: Double {
        scaledValue(entry.targetHigh)
    }
    
    private var alarmLow: Double {
        scaledValue(entry.alarmLow)
    }
    
    var body: some View {
        if showsAxes {
            baseChart
                .chartXAxis {
                    AxisMarks(values: .stride(by: .hour, count: 2)) { _ in
                        AxisGridLine(stroke: .init(lineWidth: 0.5, dash: [2, 3]))
                        AxisTick(length: -5, stroke: .init(lineWidth: 1))
                        //                            .foregroundStyle(.gray)
                        AxisValueLabel(format: .dateTime.hour(.defaultDigits(amPM: .narrow)), anchor: .top)
                            .font(style.xAxisFont)
                    }
                    AxisMarks(values: .stride(by: .hour, count: 1)) { _ in
                        AxisTick(length: -5, stroke: .init(lineWidth: 1))
                        //                            .foregroundStyle(.gray)
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .trailing, values: .stride(by: yAxisStride)) { _ in
                        AxisGridLine(stroke: .init(lineWidth: 0.5))
                        //                            .foregroundStyle(.gray.opacity(0.4))
                        AxisValueLabel()
                            .font(style.yAxisFont)
                    }
                }
        } else {
            baseChart
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
        }
    }
    
    private var baseChart: some View {
        // Vectorized plots read values through key paths, so resolve the
        // unit-dependent value and the scheme-dependent colors here.
        let glucosePlotPoints = entry.graph.map {
            GlucosePlotPoint(
                timestamp: $0.glucose.date,
                value: scaledValue($0.glucose.value),
                color: $0.color.color,
                strokeColor: colorScheme == .dark ? $0.color.color : .black
            )
        }
        let minutePlotPoints = entry.minutePoints.map {
            PlotPoint(timestamp: $0.timestamp, value: scaledValue($0.valueInMgPerDl))
        }
        let iobPlotPoints = entry.iobPoints.map {
            PlotPoint(timestamp: $0.timestamp, value: scaledIOBValue($0.value))
        }
        let activityPlotPoints = entry.activityPoints.map {
            PlotPoint(timestamp: $0.timestamp, value: scaledActivityValue($0.value))
        }
        let minuteStrokeColor: Color = colorScheme == .dark ? minuteGlucoseColor : .black
        // symbolSize takes an area in pt². The previous symbol was a Circle of
        // graphPointSize diameter whose 0.5 pt strokeBorder is drawn inset, so the
        // fill shows through one point smaller. Two plots reproduce that: a disc in
        // the border color, then the fill on top.
        let glucoseBorderArea: CGFloat = .pi * style.graphPointSize * style.graphPointSize / 4
        let glucoseFillArea: CGFloat = .pi * (style.graphPointSize - 1) * (style.graphPointSize - 1) / 4
        let minuteBorderArea: CGFloat = .pi * style.minutePointSize * style.minutePointSize / 4
        let minuteFillArea: CGFloat = .pi * (style.minutePointSize - 1) * (style.minutePointSize - 1) / 4

        return Chart {
            RectangleMark(
                xStart: .value("Rect Start Width", chartXScaleMin),
                xEnd: .value("Rect End Width", chartXScaleMax),
                yStart: .value("Rect Start Height", targetLow),
                yEnd: .value("Rect End Height", targetHigh)
            )
            .opacity(0.2)
            .foregroundStyle(rangeColorIfGlucoseGreen)

            if entry.alarmLow >= SensorSettings.minDrawableAlarmMgDl {
                RuleMark(y: .value("Lower limit", alarmLow))
                    .foregroundStyle(.red)
                    .lineStyle(.init(lineWidth: 1, dash: [2]))
            }

            // Keep the continuous line separate from the independently colored
            // points while rendering each collection as a single plot.
            LinePlot(
                glucosePlotPoints,
                x: .value(chartTimeLabel, \.timestamp),
                y: .value("Glucose", \.value),
                series: .value("Curve", "Glucose")
            )
            .interpolationMethod(.linear)
            //                .foregroundStyle(glucoseLineColor)
            .lineStyle(.init(lineWidth: style.graphLineWidth))

            PointPlot(
                glucosePlotPoints,
                x: .value(chartTimeLabel, \.timestamp),
                y: .value("Glucose", \.value)
            )
            // Keep vectorized key-path modifiers before modifiers that return
            // only `some ChartContent`, such as the constant symbol size.
            .foregroundStyle(\.strokeColor)
            .symbolSize(glucoseBorderArea)

            PointPlot(
                glucosePlotPoints,
                x: .value(chartTimeLabel, \.timestamp),
                y: .value("Glucose", \.value)
            )
            .foregroundStyle(\.color)
            .symbolSize(glucoseFillArea)

            PointPlot(
                minutePlotPoints,
                x: .value(chartTimeLabel, \.timestamp),
                y: .value("Glucose", \.value)
            )
            .foregroundStyle(minuteStrokeColor)
            .symbolSize(minuteBorderArea)

            PointPlot(
                minutePlotPoints,
                x: .value(chartTimeLabel, \.timestamp),
                y: .value("Glucose", \.value)
            )
            .foregroundStyle(minuteGlucoseColor)
            .symbolSize(minuteFillArea)

            if entry.showIOBCurve, !entry.iobPoints.isEmpty {
                LinePlot(
                    iobPlotPoints,
                    x: .value(chartTimeLabel, \.timestamp),
                    y: .value("Insulin", \.value),
                    series: .value("Curve", "Insulin")
                )
                .foregroundStyle(IOBMarksLineColor)
                .lineStyle(.init(lineWidth: style.overlayLineWidth))
            }

            if entry.showInsulinDeliveryMarks, !entry.insulinMarkers.isEmpty {
                
                

                ForEach(entry.insulinMarkers) { marker in
                    PointMark(
                        x: .value(chartTimeLabel, marker.timestamp),
                        y: .value("Insulin", markerYPosition(for: marker))
                    )
                    .symbol {
                        Image(systemName: "arrowtriangle.down.fill")
                            .foregroundColor(IOBMarksLineColor)
                            .font(.system(size: style.insulinMarkerFontSize))
                    }
                    .annotation(alignment: markerAlignment(for: marker.timestamp)) {
                        Text(marker.unitsText)
                            .font(style.insulinAnnotationFont)
                    }
                }
            }
            
            if entry.showActivityCurve, !entry.activityPoints.isEmpty {
                LinePlot(
                    activityPlotPoints,
                    x: .value(chartTimeLabel, \.timestamp),
                    y: .value("Activity", \.value),
                    series: .value("Curve", "Activity")
                )
                .foregroundStyle(.brown)
                .lineStyle(.init(lineWidth: style.overlayLineWidth))
            }
        }
        .chartXScale(domain: [chartXScaleMin, chartXScaleMax])
        .chartYScale(domain: [chartYScaleMin, chartYScaleMax])
    }
    
    private func scaledValue(_ valueInMgPerDl: Int) -> Double {
        valueInMgPerDl.displayedGlucoseValue(glucoseUnitValue: entry.uom)
    }
    
    private func scaledIOBValue(_ value: Double) -> Double {
        chartYScaleMinIOBCurve + value * quarterYAxisIOBCurve / maxIOB
    }
    
    private func scaledActivityValue(_ value: Double) -> Double {
        chartYScaleMinIOBCurve + value * quarterYAxisIOBCurve / maxActivity
    }
    
    private func markerYPosition(for marker: FullGraphGlucoseMeasurementIOBEntry.InsulinMarker) -> Double {
        let shiftInYValue = showsAxes ? 10 : 5
        let shiftInY = entry.uom == 0 ? Double(shiftInYValue).toMmolL() : Double(shiftInYValue)
        let curvePoint = entry.iobPoints.first(where: { $0.timestamp > marker.timestamp })
        return chartYScaleMinIOBCurve + shiftInY + scaledIOBComponent(curvePoint?.value ?? 0, maxValue: maxIOB)
    }
    
    private func scaledIOBComponent(_ value: Double, maxValue: Double) -> Double {
        value * quarterYAxisIOBCurve / maxValue
    }
    
    private func markerAlignment(for timestamp: Date) -> Alignment {
        let timestampValue = timestamp.timeIntervalSince1970
        let chartMin = chartXScaleMin.timeIntervalSince1970
        let chartMax = chartXScaleMax.timeIntervalSince1970
        let edgePadding: TimeInterval = 30 * 60
        
        if timestampValue > chartMax - edgePadding {
            return .trailing
        } else if timestampValue < chartMin + edgePadding {
            return .leading
        }
        return .center
    }
}

private extension FullGraphGlucoseMeasurementIOBEntry.InsulinMarker {
    var unitsText: String {
        String(format: "%.1fu", Double(insulinUnitsInHundredths) / 100)
    }
}

struct FLwatchFullGraphWidget: Widget {
    let kind: String = "FLwatchFullGraphWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: kind,
            provider: FullGraphProvider()
        ) { entry in
            FLwatchFullGraphWidgetEntryView(entry: entry)
        }
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .configurationDisplayName("Glucose Full Graph Widget")
        .description("This widget displays the full glucose graph and latest blood glucose value.")
        .contentMarginsDisabled()
    }
}

#Preview("fullGraphSystSma", as: .systemSmall) {
    FLwatchFullGraphWidget()
} timeline: {
    FullGraphGlucoseMeasurementIOBEntry.sampleEntry
}

#Preview("fullGraphSystMed", as: .systemMedium) {
    FLwatchFullGraphWidget()
} timeline: {
    FullGraphGlucoseMeasurementIOBEntry.sampleEntry
}

#Preview("fullGraphSystLarge", as: .systemLarge) {
    FLwatchFullGraphWidget()
} timeline: {
    FullGraphGlucoseMeasurementIOBEntry.sampleEntry
}
