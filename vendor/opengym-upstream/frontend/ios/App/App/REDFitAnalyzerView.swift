import SwiftUI
import Charts

// The Analyzer tab: training, nutrition and body weight side by side, each against the stretch before,
// and what stands out between them. Everything is counted on the iPhone from what RED Fit has stored.
// The body page (weight, photos, measurements, Apple Health) opens from here.

struct RFAnalyzerView: View {
    @ObservedObject var model: RFAppModel
    @ObservedObject private var health = RFHealthModel.shared
    /// 0 until a stretch is chosen: then the shortest one that has something to show is open.
    @AppStorage("redfit.analyzer.stretch") private var chosen = 0
    private static let spans: [(days: Int, title: String, name: String)] = [(7, "7 T", "7 Tage"), (30, "30 T", "30 Tage"), (90, "90 T", "90 Tage"), (365, "1 J", "1 Jahr")]
    private static let enough = 4
    @ScaledMetric(relativeTo: .subheadline) private var iconWidth = 24.0

    private struct Stretch {
        var kcal: [Date: Double] = [:], protein: [Date: Double] = [:], volume: [Date: Double] = [:], weight: [Date: Double] = [:]
        var minutes: [Date: Double] = [:]
        var workouts = 0, watch = 0
    }
    private var cal: Calendar { .current }
    private func mean(_ v: [Date: Double]) -> Double? { v.isEmpty ? nil : v.values.reduce(0, +) / Double(v.count) }

    private func read(_ first: Date, _ last: Date) -> Stretch {
        var out = Stretch()
        func day(_ key: String) -> Date? { RFDates.date(key).map { cal.startOfDay(for: $0) }.flatMap { $0 >= first && $0 <= last ? $0 : nil } }
        for e in model.data.record("nutrition").records("entries") {
            guard let d = day(e.string("date")) else { continue }
            out.kcal[d, default: 0] += e.number("kcal"); out.protein[d, default: 0] += e.number("protein")
        }
        var own: [DateInterval] = []
        for w in model.data.records("workouts") {
            guard let d = day(w.string("d")) else { continue }
            out.workouts += 1; out.volume[d, default: 0] += w.number("volume")
            let start = w.number("start") / 1000, end = w.number("end") / 1000
            guard start > 0, end > start else { continue }
            own.append(DateInterval(start: Date(timeIntervalSince1970: start), end: Date(timeIntervalSince1970: end)))
            out.minutes[d, default: 0] += (end - start) / 60
        }
        // Sessions of the watch count too, except the ones RED Fit logged itself.
        for w in health.workouts {
            let d = cal.startOfDay(for: w.start), time = DateInterval(start: w.start, end: max(w.start, w.end))
            guard d >= first, d <= last, !own.contains(where: { HealthDayCore.same(time, $0) }) else { continue }
            out.workouts += 1; out.watch += 1; out.minutes[d, default: 0] += time.duration / 60
        }
        for w in model.data.records("bodyweight") where w.number("w") > 0 { if let d = day(w.string("d")) { out.weight[d] = w.number("w") } }
        return out
    }

    private func stretch(until last: Date) -> Int {
        if chosen > 0 { return chosen }
        let year = read(cal.date(byAdding: .day, value: -364, to: last) ?? last, last)
        // Every kind that has entries has to show some, so one busy kind does not leave the other card empty.
        let kinds = [Set(year.kcal.keys), Set(year.minutes.keys).union(year.volume.keys)].filter { !$0.isEmpty }
        guard !kinds.isEmpty else { return 30 }
        func fits(_ days: Int) -> Bool {
            kinds.allSatisfy { kind in kind.filter { (cal.dateComponents([.day], from: $0, to: last).day ?? 999) < days }.count >= min(Self.enough, kind.count) }
        }
        return Self.spans.dropFirst().first { fits($0.days) }?.days ?? 365
    }

    var body: some View {
        let last = cal.startOfDay(for: Date()), span = stretch(until: last), first = cal.date(byAdding: .day, value: 1 - span, to: last) ?? last
        let now = read(first, last), before = read(cal.date(byAdding: .day, value: -span, to: first) ?? first, cal.date(byAdding: .day, value: -1, to: first) ?? first)
        let goal = model.data.record("goal"), unit = model.data.string("unit", "kg")
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Picker("Zeitraum", selection: Binding(get: { span }, set: { chosen = $0 })) { ForEach(Self.spans, id: \.days) { Text($0.title).accessibilityLabel($0.name).tag($0.days) } }.pickerStyle(.segmented)
                standsOut(now, goal.number("protein"), span)
                Button { model.selected = "training" } label: {
                    let change = now.workouts - before.workouts, volume = now.volume.values.reduce(0, +)
                    // Lifted weight when RED Fit logged any, else the minutes trained.
                    let lifted = volume > 0, minutes = now.minutes.values.reduce(0, +)
                    card("Training", "dumbbell.fill", figure: now.workouts > 0 ? "\(now.workouts)" : nil, unit: now.workouts == 1 ? "Training" : "Trainings", empty: health.connected && !health.loaded ? "Apple Health wird gelesen …" : "Noch kein Training in diesem Zeitraum",
                         lines: [lifted ? "\(RFHealthText.whole(volume)) \(unit) bewegt" : (minutes >= 1 ? "\(RFHealthText.whole(minutes)) Minuten" : nil), now.watch > 0 ? "\(now.watch) aus Apple Health" : nil,
                                 span == 365 ? nil : (change == 0 ? "gleich oft wie davor" : "\(abs(change)) \(change > 0 ? "mehr" : "weniger") als davor")],
                         points: lifted ? now.volume : now.minutes, first, last, span, line: false)
                }.accessibilityIdentifier("redfit-analyzer-training")
                NavigationLink { RFNutritionHistory(model: model) } label: {
                    let kcal = mean(now.kcal), target = goal.number("kcal")
                    card("Ernährung", "fork.knife", figure: kcal.map(RFHealthText.whole), unit: "kcal am Tag", empty: "Noch keine Mahlzeiten in diesem Zeitraum",
                         lines: [kcal.flatMap { target > 0 ? "\(Int(($0 / target * 100).rounded())) % vom Ziel" : nil }, mean(now.protein).map { "\(RFHealthText.whole($0)) g Protein" }],
                         points: now.kcal, goal: target, first, last, span, line: false)
                }.accessibilityIdentifier("redfit-analyzer-nutrition")
                NavigationLink { RFBodyView(model: model) } label: {
                    let sorted = now.weight.sorted { $0.key < $1.key }, change = (sorted.last?.value ?? 0) - (sorted.first?.value ?? 0)
                    card("Körper", "figure", figure: sorted.last.map { $0.value.formatted(.number.precision(.fractionLength(0...1))) }, unit: unit, empty: "Gewicht, Fotos, Masse, Schlaf und Schritte",
                         lines: [sorted.count > 1 ? (abs(change) < 0.05 ? "unverändert" : "\(abs(change).formatted(.number.precision(.fractionLength(1)))) \(unit) \(change > 0 ? "mehr" : "weniger") seit \(sorted[0].key.formatted(.dateTime.day().month(.abbreviated)))") : nil],
                         points: now.weight, first, last, span, line: true)
                }.accessibilityIdentifier("redfit-analyzer-body")
            }
            .buttonStyle(.plain).padding(.horizontal, 20).padding(.bottom, 32)
        }
        .scrollIndicators(.hidden).background(RFTheme.background.ignoresSafeArea())
        .modifier(RFHealthRefresh(health: health))
        .navigationTitle("Analyzer").accessibilityIdentifier("redfit-native-analyzer")
    }

    private func standsOut(_ now: Stretch, _ proteinGoal: Double, _ span: Int) -> some View {
        let found = AnalyzerCore.findings(kcal: now.kcal, protein: now.protein, proteinGoal: proteinGoal, training: Set(now.volume.keys).union(now.minutes.keys), days: span, calendar: cal)
        return RFCard(title: "Was auffällt", systemImage: "sparkle.magnifyingglass") {
            if found.isEmpty { Text("Trage ein paar Tage Mahlzeiten ein, dann vergleicht RED Fit sie hier.").font(.subheadline).foregroundStyle(.secondary) }
            ForEach(Array(found.enumerated()), id: \.offset) { _, f in
                let (icon, text) = sentence(f)
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Image(systemName: icon).foregroundStyle(RFTheme.accent).frame(width: iconWidth).accessibilityHidden(true)
                    Text(.init(text)).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
    private func sentence(_ f: AnalyzerCore.Finding) -> (String, String) {
        switch f {
        case .trainingDays(let d): ("dumbbell", "An Trainingstagen isst du im Schnitt **\(RFHealthText.whole(abs(d))) kcal \(d > 0 ? "mehr" : "weniger")** als an anderen Tagen.")
        case .weekend(let d): ("calendar", "Am Wochenende isst du im Schnitt **\(RFHealthText.whole(abs(d))) kcal \(d > 0 ? "mehr" : "weniger")** als unter der Woche.")
        case .protein(let n, let all): ("target", "Dein Proteinziel hast du an **\(n) von \(all)** erfassten \(all == 1 ? "Tag" : "Tagen") erreicht.")
        case .logged(let n, let all): ("checkmark.circle", "Mahlzeiten hast du an **\(n) von \(all)** Tagen eingetragen.")
        }
    }

    /// Four dates from the left; none so close to the right edge that its label would be cut off.
    private func marks(_ first: Date, _ last: Date, _ span: Int) -> [Date] {
        (0..<4).compactMap { cal.date(byAdding: .day, value: $0 * span / 4, to: first) }.map { span > 90 ? cal.dateInterval(of: .month, for: $0)?.start ?? $0 : $0 }
    }

    private func card(_ title: String, _ icon: String, figure: String?, unit: String, empty: String = "", lines: [String?], points: [Date: Double], goal: Double = 0, _ first: Date, _ last: Date, _ span: Int, line: Bool) -> some View {
        let step: Calendar.Component = span > 90 ? .month : (span > 31 ? .weekOfYear : .day)
        let shown = HealthDayCore.averages(points, from: first, to: last, unit: step, calendar: cal)
        let low = line ? (shown.map(\.value).min() ?? 0) - 1 : 0, high = max((shown.map(\.value).max() ?? 1) + (line ? 1 : 0), low + 1, goal * 1.1)
        return VStack(alignment: .leading, spacing: 14) {
            HStack { Label(title, systemImage: icon).font(.subheadline.weight(.semibold)).foregroundStyle(RFTheme.accent); Spacer(); Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.secondary) }
            VStack(alignment: .leading, spacing: 3) {
                if let figure { RFFigure(value: figure, unit: unit) }
                let line = figure == nil ? empty : lines.compactMap(\.self).joined(separator: " · ")
                if !line.isEmpty { Text(line).font(.footnote).foregroundStyle(.secondary) }
            }
            .fixedSize(horizontal: false, vertical: true)
            if shown.count > (line ? 1 : 0) {
                Chart {
                    ForEach(shown, id: \.date) { p in
                    if line {
                        LineMark(x: .value("Tag", p.date, unit: step), y: .value(title, p.value)).interpolationMethod(.monotone).foregroundStyle(RFTheme.accent).lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    } else {
                        BarMark(x: .value("Tag", p.date, unit: step), y: .value(title, p.value), width: .ratio(0.62)).foregroundStyle(RFTheme.accent).cornerRadius(3)
                    }
                    }
                    if goal > 0 { RuleMark(y: .value("Ziel", goal)).foregroundStyle(.secondary).lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4])) }
                }
                .chartXScale(domain: (cal.dateInterval(of: step, for: first)?.start ?? first)...(cal.dateInterval(of: step, for: last)?.end ?? last))
                .chartYScale(domain: low...high).chartYAxis(.hidden)
                .chartXAxis { AxisMarks(values: marks(first, last, span)) { _ in AxisValueLabel(format: span > 90 ? .dateTime.month(.abbreviated) : .dateTime.day().month(.abbreviated)) } }
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .frame(height: 92).modifier(RFChartReveal(bars: !line)).id(span).accessibilityHidden(true)
            }
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(RFTheme.card, in: .rect(cornerRadius: RFTheme.radius)).contentShape(.rect(cornerRadius: RFTheme.radius))
        .accessibilityElement(children: .combine)
    }
}
