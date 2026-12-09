//
//  FLwatchGraphWidget.swift
//  LibreWrist
//
//  Created by Peter Müller on 20.01.26.
//

import WidgetKit
import SwiftUI
import Charts


struct FLwatchGraphWidgetEntryView : View {
    var entry: GraphProvider.Entry
    
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) var colorScheme
    
    private var staleThreshold: TimeInterval { SharedData.cgmProviderKind.widgetStaleReadingAfter }

    private var chartTimeLabel: LocalizedStringResource {
        LocalizedStringResource(
            "Time",
            comment: "Chart data label for the timestamp of glucose readings, insulin deliveries, insulin-on-board values, and activity values."
        )
    }
    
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

    private var iobView: some View {
        HStack(spacing: 2) {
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
            Text(currentIOB)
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
    private func elapsedView(iconFont: Font = .subheadline.weight(.semibold)) -> some View {
        HStack(spacing: 3) {
            Image(systemName: "sensor")
                .font(iconFont)
            Text(verbatim: elapsedTemplate)
                .monospacedDigit()
                .lineLimit(1)
                .hidden()
                .overlay(alignment: .leading) {
                    Text(entry.date, style: .timer)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .multilineTextAlignment(.leading)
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
//                            .font(.system(size: 25, weight: .heavy))
                        .foregroundColor(colorScheme == .dark ? entry.lastGlucoseMeasurement.color.color : Color.black)
                        .strikethrough(isStaleGlucose)
//                            .padding(.leading, 10)
                    Text(verbatim: entry.lastGlucoseMeasurement.trendArrow?.symbol  ?? "-")
                        .font(.title2.weight(.heavy).monospaced())
                            .minimumScaleFactor(0.7)
                            .lineLimit(1)
//                            .font(.system(size: 25, weight: .heavy, design: .monospaced))
                        .foregroundColor(colorScheme == .dark ? entry.lastGlucoseMeasurement.color.color : Color.black)
                    //                                .padding(.leading, 60)
                    //                                .padding(.trailing, 5)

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
                                      .font(.body.weight(.heavy))
                                          .minimumScaleFactor(0.7)
                                          .lineLimit(1)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(colorScheme == .dark ? Color.gray : Color.black)
                                .widgetRoundButton()
                                // No content margins in this widget: keep clear of the rounded corner.
                                .padding(EdgeInsets(top: 6, leading: 2, bottom: 4, trailing: 12))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
//                        .padding(.trailing, 5)
                }
                .padding(.leading, 24)
                .padding(.top, 5)
                .padding(.bottom, -2)

                //                    .padding(.trailing, 10)

                graphView()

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
                graphView()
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
            
        default:
            VStack(alignment: .center) {
                Text("default")
            }
            .containerBackground(for: .widget) {
                //                Color.clear
                background()
            }
        }
    }
    
    fileprivate func graphView() -> some View {
        //        return //                    .padding(.trailing, 10)
        
        let date: Date = Date.now
        
        let dateSixHoursTenAgo: Date = date.addingTimeInterval(-2 * 60 * 60 - 10 * 60)
//        let timeIntervalSince1970: Double = date.timeIntervalSince1970
//        let timeInternvalSixHoursAndTenAgo: Double = timeIntervalSince1970 - 3600 * 2 - 60 * 10
        
//        let rectXStart: Date = dateSixHoursTenAgo
//        let rectXStop: Date = date
        
        //Configuration
        var chartYScaleMin: Double { entry.uom == 0 ? 2.75 : 50 }
        let maxBG = entry.maxBG
        
        
        
        var chartYScaleMax: Double { if maxBG > 350 { entry.uom == 0 ? 27 : 500}
            else if maxBG > 250 { entry.uom == 0 ? 21 : 350}
            else { entry.uom == 0 ? 15 : 250}
        }
        
        // Fewer, rounder grid lines keep the small chart readable.
        var yAxisSteps: Double { entry.uom == 0 ? 5 : 100 }
        
        
        //        let maxBG = libreLinkUpHistory.maxBG
        
        let chartXScaleMin: Date = dateSixHoursTenAgo
        let chartXScaleMax: Date = date
        
        return Chart {
            //MARK: Glucose Graph
            if entry.graph.count > 1 {
                ForEach(entry.graph) { item in
                    var strokeColor: Color { colorScheme == .dark ? item.color.color : .black }
                    //                        PointMark(x: .value("Time", item.glucose.date),
                    //                                  y: .value("Glucose", item.glucose.value)
                    //                        )
                    //                        .foregroundStyle(item.color.color)
                    //                        .symbolSize(12)
                    let itemValue = item.glucose.value.displayedGlucoseValue(glucoseUnitValue: entry.uom)
                    LineMark(x: .value(chartTimeLabel, item.glucose.date),
                             y: .value("Glucose", itemValue),
                             series: .value("Curve", "Glucose")
                    )
                    //                            .foregroundStyle(colorScheme == .dark ? entry.lastGlucoseMeasurement.color.color : Color.black)
                    .interpolationMethod(.linear)
                    .lineStyle(.init(lineWidth: 2))
                    .symbol(){
                        Circle()
                            .fill(item.color.color)
                            .strokeBorder(strokeColor, lineWidth: 0.5)
                            .frame(width: 4, height: 4)
                    }
                }
            }
        }
        .chartXScale(domain: [chartXScaleMin, chartXScaleMax])
        .chartYScale(domain: [chartYScaleMin, chartYScaleMax])
        
        .chartXAxis {
            AxisMarks(values: .stride(by: .hour, count: 2)) { _ in
                AxisGridLine(stroke: .init(lineWidth: 0.5, dash: [2, 3]))
                AxisTick(length: -5, stroke: .init(lineWidth: 1))
//                    .foregroundStyle(entry.lastGlucoseMeasurement.glucose.value == 0 ? Color(white: 0.4) : Color.gray)
                //                        AxisValueLabel( anchor: .top)
                AxisValueLabel(format: .dateTime.hour(.defaultDigits(amPM: .narrow)), anchor: .top)
            }
            AxisMarks(values: .stride(by: .hour, count: 1)) { _ in
                //                        AxisGridLine(stroke: .init(lineWidth: 0.5, dash: [2, 3]))
                AxisTick(length: -5, stroke: .init(lineWidth: 1))
//                    .foregroundStyle(entry.lastGlucoseMeasurement.glucose.value == 0 ? Color(white: 0.4) : Color.gray)
            }
        }
        
        .chartYAxis {
            AxisMarks(position: .trailing, values: .stride(by: yAxisSteps)) { value in
                AxisGridLine(stroke: .init(lineWidth: 0.5))
                //                        AxisTick(length: 5, stroke: .init(lineWidth: 1))
//                    .foregroundStyle(entry.lastGlucoseMeasurement.glucose.value == 0 ? Color(white: 0.4) : Color.gray)
                AxisValueLabel()
                
            }
        }
        //                    .padding()
        //                    .padding(.trailing, -15)
    }
}

struct FLwatchGraphWidget: Widget {
    let kind: String = "FLwatchGraphWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: kind,
            provider: GraphProvider()
        ) { entry in
            FLwatchGraphWidgetEntryView(entry: entry)
        }
        .supportedFamilies([.systemSmall, .systemMedium])
        .configurationDisplayName("Glucose Graph Widget")
        .description("This widget displays the glucose graph and latest blood glucose value.")
        .contentMarginsDisabled()
    }
}



#Preview("systSma", as: .systemSmall) {
    FLwatchGraphWidget()
} timeline: {
    //    SimpleEntry(date: .now, emoji: "😀")
    //    SimpleEntry(date: .now, emoji: "🤩")
    GraphGlucoseMeasurementIOBEntry.sampleEntry
}

#Preview("systMed", as: .systemMedium) {
    FLwatchGraphWidget()
} timeline: {
    //    SimpleEntry(date: .now, emoji: "😀")
    //    SimpleEntry(date: .now, emoji: "🤩")
    GraphGlucoseMeasurementIOBEntry.sampleEntry
}

/// Change since the previous reading, shown next to the glucose value in the Home Screen graph widgets.
enum WidgetGlucoseDelta {
    /// Looks back at most 16 minutes, so that both 1-minute and 15-minute histories give a recent delta.
    static func text(last: LibreLinkUpGlucose, graph: [LibreLinkUpGlucose], uom: Int) -> String? {
        text(
            latestValue: last.glucose.value,
            latestDate: last.glucose.date,
            readings: graph.map { (date: $0.glucose.date, value: $0.glucose.value) },
            uom: uom
        )
    }

    static func text(latestValue: Int, latestDate: Date, readings: [(date: Date, value: Int)], uom: Int) -> String? {
        guard latestValue > 0 else { return nil }
        let previous = readings
            .filter {
                $0.value > 0
                    && $0.date < latestDate.addingTimeInterval(-60)
                    && $0.date >= latestDate.addingTimeInterval(-16 * 60)
            }
            .max { $0.date < $1.date }
        guard let previous else { return nil }
        let difference = latestValue - previous.value

        if GlucoseUnit(uom: uom) == .mmoll {
            let mmol = (difference.toMmolL() * 10).rounded() / 10
            if mmol == 0 { return "±0" }
            return mmol.formatted(.number.precision(.fractionLength(1)).sign(strategy: .always()))
        }
        if difference == 0 { return "±0" }
        return difference.formatted(.number.sign(strategy: .always()))
    }
}

/// Light-mode background of the Home Screen graph widgets: a soft tint of the glucose range
/// colour on white, so the black text and the coloured graph points stay easy to read.
struct WidgetRangeBackground: View {
    let color: Color

    var body: some View {
        LinearGradient(
            colors: [color.opacity(0.30), color.opacity(0.55)],
            startPoint: .top,
            endPoint: .bottom
        )
        .background(Color.white)
    }
}

/// Subtle round backdrop that makes an icon in a widget read as a button.
private struct WidgetRoundButtonBackground: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .frame(width: 26, height: 26)
            .background(
                Circle()
                    .fill(colorScheme == .dark ? Color.white.opacity(0.12) : Color.black.opacity(0.08))
            )
    }
}

extension View {
    func widgetRoundButton() -> some View {
        modifier(WidgetRoundButtonBackground())
    }
}
