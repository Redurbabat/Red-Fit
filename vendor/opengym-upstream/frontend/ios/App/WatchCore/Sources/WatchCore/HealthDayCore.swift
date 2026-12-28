import Foundation

/// The rules behind the Apple Health card (App/REDFitHealth.swift): which of the overlapping records
/// in Apple Health count. Plain values, no HealthKit, so `swift test` covers it on the Mac
/// (HealthDayCoreTests). Compiled straight into the iPhone app, like HealthReadCore.
///
/// Steps are not here: HealthKit's own statistics already merge the watch and the iPhone. It does
/// not do that for sleep and workouts, where two apps can describe the same night or session.
public enum HealthDayCore {
    public enum Stage: String, CaseIterable, Sendable { case deep, core, rem, asleep, awake }

    public struct SleepSegment: Equatable, Sendable {
        public let start: Date, end: Date, stage: Stage, source: String
        public init(start: Date, end: Date, stage: Stage, source: String) {
            self.start = start; self.end = end; self.stage = stage; self.source = source
        }
    }

    public struct Night: Equatable, Sendable {
        /// Seconds per stage. `asleep` is sleep without a known stage.
        public let stages: [Stage: TimeInterval]
        public let asleep: TimeInterval
        public let source: String
        public init(stages: [Stage: TimeInterval], asleep: TimeInterval, source: String) {
            self.stages = stages; self.asleep = asleep; self.source = source
        }
    }

    public struct Workout: Equatable, Sendable {
        public let id: String, start: Date, end: Date, source: String
        public init(id: String, start: Date, end: Date, source: String) {
            self.id = id; self.start = start; self.end = end; self.source = source
        }
        var span: DateInterval { DateInterval(start: start, end: max(start, end)) }
    }

    public static func isGarmin(_ source: String) -> Bool { source.lowercased().hasPrefix("com.garmin.") }

    /// The days from `count - 1` days ago up to `now`, as local midnights, oldest first.
    public static func days(_ count: Int, until now: Date, calendar: Calendar) -> [Date] {
        let today = calendar.startOfDay(for: now)
        return (0..<max(0, count)).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }
    }

    /// The day a stretch of sleep counts for: the one it ends on, or the next one from 18:00.
    public static func nightDay(ending end: Date, calendar: Calendar) -> Date {
        let day = calendar.startOfDay(for: end)
        guard let evening = calendar.date(bySettingHour: 18, minute: 0, second: 0, of: day), end > evening else { return day }
        return calendar.date(byAdding: .day, value: 1, to: day) ?? day
    }

    /// Sleep per day. One source per night, never the sum of two: a source with stages before one
    /// without, then the one that saw more sleep. Repeated or overlapping stretches count once.
    public static func nights(_ segments: [SleepSegment], calendar: Calendar) -> [Date: Night] {
        let valid = segments.filter { $0.end > $0.start }
        let byDay = Dictionary(grouping: valid) { nightDay(ending: $0.end, calendar: calendar) }
        return byDay.compactMapValues { list in
            Dictionary(grouping: list, by: \.source)
                .map { night($0.value, source: $0.key) }
                .filter { $0.asleep > 0 }
                .max { a, b in
                    let sa = hasStages(a), sb = hasStages(b)
                    if sa != sb { return !sa }
                    return a.asleep == b.asleep ? a.source > b.source : a.asleep < b.asleep
                }
        }
    }

    private static func hasStages(_ n: Night) -> Bool {
        [Stage.deep, .core, .rem].contains { (n.stages[$0] ?? 0) > 0 }
    }

    /// Each moment goes to one stage only, the more telling one first.
    private static func night(_ list: [SleepSegment], source: String) -> Night {
        var covered: [DateInterval] = []
        var stages: [Stage: TimeInterval] = [:]
        for stage in [Stage.deep, .rem, .core, .awake, .asleep] {
            let before = length(covered)
            covered = union(covered + list.filter { $0.stage == stage }.map { DateInterval(start: $0.start, end: $0.end) })
            let added = length(covered) - before
            if added > 0 { stages[stage] = added }
        }
        return Night(stages: stages, asleep: stages.filter { $0.key != .awake }.values.reduce(0, +), source: source)
    }

    private static func length(_ list: [DateInterval]) -> TimeInterval { list.reduce(0) { $0 + $1.duration } }

    static func union(_ list: [DateInterval]) -> [DateInterval] {
        var out: [DateInterval] = []
        for i in list.sorted(by: { $0.start < $1.start }) {
            if let last = out.last, i.start <= last.end {
                out[out.count - 1] = DateInterval(start: last.start, end: max(last.end, i.end))
            } else { out.append(i) }
        }
        return out
    }

    /// How far back a chart looks, and what one bar or point of it stands for.
    public enum Span: Int, CaseIterable, Sendable {
        case twoWeeks = 14, month = 30, quarter = 90, year = 365
        public var unit: Calendar.Component { self == .year ? .month : self == .quarter ? .weekOfYear : .day }
    }

    /// The values of a span, averaged per day, week or month. Only days with a value count, so a watch
    /// left in the drawer does not pull an average down. Oldest first.
    public static func averages(_ values: [Date: Double], span: Span, until now: Date, calendar: Calendar) -> [(date: Date, value: Double)] {
        guard let first = days(span.rawValue, until: now, calendar: calendar).first else { return [] }
        return averages(values, from: first, to: now, unit: span.unit, calendar: calendar)
    }

    /// The same for any two dates, so a chart can look at an earlier stretch of time.
    public static func averages(_ values: [Date: Double], from first: Date, to last: Date, unit: Calendar.Component, calendar: Calendar) -> [(date: Date, value: Double)] {
        let kept = values.filter { $0.key >= first && $0.key <= last }
        let groups = Dictionary(grouping: kept) { calendar.dateInterval(of: unit, for: $0.key)?.start ?? $0.key }
        return groups.map { (date: $0.key, value: $0.value.map(\.value).reduce(0, +) / Double($0.value.count)) }.sorted { $0.date < $1.date }
    }

    /// Each point becomes the mean of itself and the points before it, `window` at most: the calm line
    /// through restless days.
    public static func smoothed(_ points: [(date: Date, value: Double)], window: Int) -> [(date: Date, value: Double)] {
        points.indices.map { i in
            let part = points[max(0, i - max(1, window) + 1)...i]
            return (date: points[i].date, value: part.map(\.value).reduce(0, +) / Double(part.count))
        }
    }

    // MARK: meals another app keeps in Apple Health

    public enum Nutrient: String, CaseIterable, Sendable { case kcal, protein, carbs, fat }

    /// Apple Health keeps a meal as loose numbers: one record per nutrient.
    public struct FoodPart: Equatable, Sendable {
        public let id: String, source: String, start: Date, name: String?, nutrient: Nutrient, value: Double
        public init(id: String, source: String, start: Date, name: String?, nutrient: Nutrient, value: Double) {
            self.id = id; self.source = source; self.start = start; self.name = name; self.nutrient = nutrient; self.value = value
        }
    }

    public struct Meal: Equatable, Sendable {
        /// Stays the same at every look, so taking meals over twice adds nothing.
        public let id: String, source: String, start: Date, name: String?, values: [Nutrient: Double]
    }

    /// Puts the numbers back together: same app, same moment, same name is one meal. Oldest first.
    public static func meals(_ parts: [FoodPart]) -> [Meal] {
        struct Key: Hashable { let source: String, start: Date, name: String? }
        return Dictionary(grouping: parts.filter { $0.value > 0 && $0.value.isFinite }) { Key(source: $0.source, start: $0.start, name: $0.name) }
            .compactMap { key, list -> Meal? in
                guard let id = (list.filter { $0.nutrient == .kcal }.map(\.id).min() ?? list.map(\.id).min()) else { return nil }
                return Meal(id: "health:" + id, source: key.source, start: key.start, name: key.name,
                            values: Dictionary(list.map { ($0.nutrient, $0.value) }, uniquingKeysWith: +))
            }
            .sorted { $0.start == $1.start ? $0.id < $1.id : $0.start < $1.start }
    }

    /// Apple Health does not say which meal it was, only when.
    public static func mealType(at date: Date, calendar: Calendar) -> String {
        switch calendar.component(.hour, from: date) {
        case 4..<11: "Frühstück"
        case 11..<15: "Mittagessen"
        case 17..<22: "Abendessen"
        default: "Snack"
        }
    }

    /// Whether two sessions are the same one: they share more than half of the shorter.
    public static func same(_ a: DateInterval, _ b: DateInterval) -> Bool {
        let shorter = min(a.duration, b.duration)
        guard shorter > 0, let shared = a.intersection(with: b) else { return false }
        return shared.duration > shorter / 2
    }

    /// Other apps' workouts, newest first. RED Fit's own are left out, and of the same session saved
    /// by two apps (Garmin Connect and Strava) one stays: Garmin's, otherwise the longer.
    /// One app saving the very same session twice counts once too.
    public static func workouts(_ all: [Workout]) -> [Workout] {
        let ranked = all.filter { $0.end > $0.start && !HealthReadCore.isOwn(source: $0.source, syncId: nil) }
            .sorted { a, b in
                if isGarmin(a.source) != isGarmin(b.source) { return isGarmin(a.source) }
                if a.span.duration != b.span.duration { return a.span.duration > b.span.duration }
                return a.id < b.id
            }
        var kept: [Workout] = []
        for w in ranked where !kept.contains(where: { $0.source == w.source ? $0.span == w.span : same($0.span, w.span) }) { kept.append(w) }
        return kept.sorted { $0.start > $1.start }
    }
}

/// What the Analyzer tab says about a stretch of days. Counts only, no guesses: a sentence needs enough
/// days on both sides and a difference one would notice.
public enum AnalyzerCore {
    public enum Finding: Equatable, Sendable {
        /// Calories on training days against the other days: how much more (or less, below zero).
        case trainingDays(Double)
        /// Calories on Saturday and Sunday against Monday to Friday.
        case weekend(Double)
        /// Days that reached the protein goal, of all days with an entry.
        case protein(reached: Int, of: Int)
        /// Days with an entry, of all days looked at.
        case logged(Int, of: Int)
    }

    public static func findings(kcal: [Date: Double], protein: [Date: Double], proteinGoal: Double, training: Set<Date>, days: Int, calendar: Calendar) -> [Finding] {
        guard !kcal.isEmpty else { return [] }
        var out: [Finding] = []
        if let d = difference(kcal, { training.contains($0) }) { out.append(.trainingDays(d)) }
        if let d = difference(kcal, { calendar.isDateInWeekend($0) }) { out.append(.weekend(d)) }
        if proteinGoal > 0 { out.append(.protein(reached: protein.values.filter { $0 >= proteinGoal }.count, of: kcal.count)) }
        out.append(.logged(kcal.count, of: days))
        return out
    }

    /// Mean of the chosen days minus mean of the rest: three days on each side at least, and 5 % apart.
    static func difference(_ values: [Date: Double], _ chosen: (Date) -> Bool) -> Double? {
        let a = values.filter { chosen($0.key) }.map(\.value), b = values.filter { !chosen($0.key) }.map(\.value)
        guard a.count >= 3, b.count >= 3 else { return nil }
        let rest = b.reduce(0, +) / Double(b.count), d = a.reduce(0, +) / Double(a.count) - rest
        return rest > 0 && abs(d) >= rest * 0.05 ? d : nil
    }
}
