import SwiftUI
import Charts
import HealthKit

// What a watch hands to Apple Health, shown in the Körper tab: sleep, resting heart rate, steps and
// workouts (Garmin Connect, Apple Watch, any other). Read only, on this iPhone only: nothing is
// copied into the training log, sent anywhere or written back. Apple Health stays the one place
// these numbers live, so a late sync of the watch simply shows up at the next look. The heart rate
// of a workout and weigh-ins go into the log through AppleHealthPlugin, as before.
// Which of several overlapping records counts is decided in WatchCore/HealthDayCore.swift.

struct RFHealthDay: Identifiable, Equatable {
    let date: Date
    var night: HealthDayCore.Night?
    var resting: Double?
    var steps: Double?
    var id: Date { date }
}

struct RFHealthWorkout: Identifiable, Equatable {
    let id: String
    let name: String
    let icon: String
    let start: Date
    let end: Date
    let source: String
}

@MainActor final class RFHealthModel: ObservableObject {
    static let shared = RFHealthModel()
    private static let connectedKey = "redfit.health.connected"
    /// A year is read at once; the page then shows the part that is asked for.
    static let dayCount = HealthDayCore.Span.year.rawValue

    @Published private(set) var connected = UserDefaults.standard.bool(forKey: RFHealthModel.connectedKey)
    @Published private(set) var days: [RFHealthDay] = []
    @Published private(set) var workouts: [RFHealthWorkout] = []
    @Published private(set) var loaded = false
    @Published private(set) var connecting = false
    @Published var problem: String?

    private let store = HKHealthStore()
    private var refreshing = false
    private var refreshAgain = false

    nonisolated private static let restingType = HKQuantityType(.restingHeartRate)
    nonisolated private static let stepType = HKQuantityType(.stepCount)
    nonisolated private static let sleepType = HKCategoryType(.sleepAnalysis)

    var hasData: Bool { !workouts.isEmpty || days.contains { $0.night != nil || $0.resting != nil || $0.steps != nil } }

    /// iOS asks for each kind of data. It never tells an app whether reading was allowed, so
    /// "connected" means asked for; without permission Apple Health simply looks empty.
    func connect() async {
        guard !connecting else { return }
        connecting = true
        defer { connecting = false }
        problem = nil
        if !Self.demo {
            guard HKHealthStore.isHealthDataAvailable() else { problem = "Apple Health gibt es auf diesem Gerät nicht."; return }
            do {
                try await store.requestAuthorization(toShare: [], read: [Self.restingType, Self.stepType, Self.sleepType, HKObjectType.workoutType()])
            } catch {
                RFAppModel.log.error("RFHealth authorization failed: \(error.localizedDescription)")
                problem = "Apple Health liess sich nicht verbinden. Versuche es nochmals."
                return
            }
        }
        connected = true
        UserDefaults.standard.set(true, forKey: Self.connectedKey)
        await refresh()
    }

    /// Stops reading and forgets what was shown. Apple Health itself is not touched.
    func disconnect() {
        connected = false
        UserDefaults.standard.set(false, forKey: Self.connectedKey)
        days = []; workouts = []; loaded = false; problem = nil
    }

    func refresh() async {
        guard connected else { return }
        // Asked for while a pass runs (back from the Health app, say): one more pass follows it.
        if refreshing { refreshAgain = true; return }
        refreshing = true
        defer { refreshing = false }
        repeat { refreshAgain = false; await readOnce() } while refreshAgain && connected
    }

    private func readOnce() async {
        #if DEBUG
        if Self.demo { (days, workouts) = Self.demoData(); loaded = true; return }
        #endif
        guard HKHealthStore.isHealthDataAvailable() else { return }
        let cal = Calendar.current, now = Date()
        let dates = HealthDayCore.days(Self.dayCount, until: now, calendar: cal)
        guard let first = dates.first else { return }
        do {
            async let nights = readNights(from: first, calendar: cal)
            async let resting = readDaily(Self.restingType, .discreteAverage, from: first, to: now) { $0.averageQuantity()?.doubleValue(for: .count().unitDivided(by: .minute())) }
            async let steps = readDaily(Self.stepType, .cumulativeSum, from: first, to: now) { $0.sumQuantity()?.doubleValue(for: .count()) }
            async let sessions = readWorkouts(from: first)
            let (n, r, s, w) = try await (nights, resting, steps, sessions)
            guard connected else { return }   // switched off meanwhile
            days = dates.map { RFHealthDay(date: $0, night: n[$0], resting: r[$0], steps: s[$0]) }
            workouts = w
            loaded = true
            problem = nil
        } catch {
            // A locked iPhone keeps Apple Health closed: what is on screen stays, the next look reads again.
            if (error as? HKError)?.code == .errorDatabaseInaccessible { return }
            RFAppModel.log.error("RFHealth read failed: \(error.localizedDescription)")
            loaded = true
            problem = "Apple Health liess sich gerade nicht lesen."
        }
    }

    /// Nothing there, or not allowed: the same empty answer, as Apple intends.
    nonisolated private static func isEmptyAnswer(_ error: Error) -> Bool {
        guard let code = (error as? HKError)?.code else { return false }
        return code == .errorNoData || code == .errorAuthorizationDenied || code == .errorAuthorizationNotDetermined
    }

    nonisolated private func readDaily(_ type: HKQuantityType, _ options: HKStatisticsOptions, from: Date, to: Date, value: (HKStatistics) -> Double?) async throws -> [Date: Double] {
        let query = HKStatisticsCollectionQueryDescriptor(
            predicate: .quantitySample(type: type, predicate: HKQuery.predicateForSamples(withStart: from, end: to, options: .strictStartDate)),
            options: options, anchorDate: from, intervalComponents: DateComponents(day: 1))
        do {
            var out: [Date: Double] = [:]
            for s in try await query.result(for: store).statistics() { if let v = value(s), v > 0 { out[Calendar.current.startOfDay(for: s.startDate)] = v } }
            return out
        } catch where Self.isEmptyAnswer(error) { return [:] }
    }

    nonisolated private func readNights(from first: Date, calendar: Calendar) async throws -> [Date: HealthDayCore.Night] {
        // The first night starts on the evening before.
        let since = calendar.date(byAdding: .hour, value: -12, to: first) ?? first
        let query = HKSampleQueryDescriptor(
            predicates: [.categorySample(type: Self.sleepType, predicate: HKQuery.predicateForSamples(withStart: since, end: nil))],
            sortDescriptors: [SortDescriptor(\.startDate)])
        do {
            let segments = try await query.result(for: store).compactMap { sample -> HealthDayCore.SleepSegment? in
                let stage: HealthDayCore.Stage
                switch HKCategoryValueSleepAnalysis(rawValue: sample.value) {
                case .asleepDeep: stage = .deep
                case .asleepCore: stage = .core
                case .asleepREM: stage = .rem
                case .asleepUnspecified: stage = .asleep
                case .awake: stage = .awake
                default: return nil   // in bed is not asleep
                }
                return .init(start: sample.startDate, end: sample.endDate, stage: stage, source: sample.sourceRevision.source.bundleIdentifier)
            }
            return HealthDayCore.nights(segments, calendar: calendar)
        } catch where Self.isEmptyAnswer(error) { return [:] }
    }

    nonisolated private func readWorkouts(from: Date) async throws -> [RFHealthWorkout] {
        let query = HKSampleQueryDescriptor(
            predicates: [.workout(HKQuery.predicateForSamples(withStart: from, end: nil))],
            sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)])
        do {
            let found = try await query.result(for: store)
            let byId = Dictionary(found.map { ($0.uuid.uuidString, $0) }, uniquingKeysWith: { a, _ in a })
            return HealthDayCore.workouts(found.map {
                .init(id: $0.uuid.uuidString, start: $0.startDate, end: $0.endDate, source: $0.sourceRevision.source.bundleIdentifier)
            }).compactMap { kept in
                guard let w = byId[kept.id] else { return nil }
                let kind = Self.kind(w.workoutActivityType)
                return RFHealthWorkout(id: kept.id, name: kind.name, icon: kind.icon, start: kept.start, end: kept.end,
                                       source: HealthDayCore.isGarmin(kept.source) ? "Garmin" : w.sourceRevision.source.name)
            }
        } catch where Self.isEmptyAnswer(error) { return [] }
    }

    /// What Apple Health hands over for one kind of data: on how many days, from when to when, from which apps.
    struct Supply: Identifiable {
        let id: String, days: Int, first: Date?, last: Date?, sources: [String]
    }

    /// Looks a year back, one kind at a time, so a kind that fails does not hide the others.
    func supply() async -> [Supply] {
        let cal = Calendar.current, now = Date()
        guard HKHealthStore.isHealthDataAvailable(), let from = cal.date(byAdding: .day, value: -365, to: cal.startOfDay(for: now)) else { return [] }
        func made(_ name: String, _ found: [(Date, String)]) -> Supply {
            let days = Set(found.map { cal.startOfDay(for: $0.0) })
            return Supply(id: name, days: days.count, first: days.min(), last: days.max(), sources: Set(found.map(\.1)).sorted())
        }
        var out: [Supply] = []
        for (name, type, options) in [("Ruhepuls", Self.restingType, HKStatisticsOptions.discreteAverage), ("Schritte", Self.stepType, .cumulativeSum)] {
            let query = HKStatisticsCollectionQueryDescriptor(
                predicate: .quantitySample(type: type, predicate: HKQuery.predicateForSamples(withStart: from, end: now, options: .strictStartDate)),
                options: [options, .separateBySource], anchorDate: from, intervalComponents: DateComponents(day: 1))
            let stats = (try? await query.result(for: store).statistics()) ?? []
            out.append(made(name, stats.flatMap { s in (s.sources ?? []).map { (s.startDate, $0.name) } }))
        }
        let span = HKQuery.predicateForSamples(withStart: from, end: nil)
        let sleep = (try? await HKSampleQueryDescriptor(predicates: [.categorySample(type: Self.sleepType, predicate: span)], sortDescriptors: [SortDescriptor(\.startDate)]).result(for: store)) ?? []
        out.append(made("Schlaf", sleep.map { ($0.endDate, $0.sourceRevision.source.name) }))
        let sessions = (try? await HKSampleQueryDescriptor(predicates: [.workout(span)], sortDescriptors: [SortDescriptor(\.startDate)]).result(for: store)) ?? []
        out.append(made("Trainings", sessions.map { ($0.startDate, $0.sourceRevision.source.name) }))
        return out
    }

    // MARK: meals from other apps

    nonisolated private static let foodTypes: [(HealthDayCore.Nutrient, HKQuantityType)] = [
        (.kcal, HKQuantityType(.dietaryEnergyConsumed)), (.protein, HKQuantityType(.dietaryProtein)),
        (.carbs, HKQuantityType(.dietaryCarbohydrates)), (.fat, HKQuantityType(.dietaryFatTotal))]

    struct FoundMeal: Identifiable {
        let meal: HealthDayCore.Meal, app: String
        var id: String { meal.id }
    }

    /// Asks once for the four food values, then reads every meal other apps keep in Apple Health.
    func findMeals() async throws -> [FoundMeal] {
        #if DEBUG
        if Self.demo { return Self.demoMeals() }
        #endif
        guard HKHealthStore.isHealthDataAvailable() else { return [] }
        try await store.requestAuthorization(toShare: [], read: Set(Self.foodTypes.map(\.1)))
        return try await readMeals()
    }

    nonisolated private func readMeals() async throws -> [FoundMeal] {
        var parts: [HealthDayCore.FoodPart] = [], apps: [String: String] = [:]
        for (nutrient, type) in Self.foodTypes {
            let query = HKSampleQueryDescriptor(predicates: [.quantitySample(type: type)], sortDescriptors: [SortDescriptor(\.startDate)])
            do {
                for s in try await query.result(for: store) {
                    let source = s.sourceRevision.source
                    if HealthReadCore.isOwn(source: source.bundleIdentifier, syncId: nil) { continue }
                    apps[source.bundleIdentifier] = source.name
                    parts.append(.init(id: s.uuid.uuidString, source: source.bundleIdentifier, start: s.startDate,
                                       name: s.metadata?[HKMetadataKeyFoodType] as? String, nutrient: nutrient,
                                       value: s.quantity.doubleValue(for: nutrient == .kcal ? .kilocalorie() : .gram())))
                }
            } catch where Self.isEmptyAnswer(error) { continue }
        }
        return HealthDayCore.meals(parts).map { FoundMeal(meal: $0, app: apps[$0.source] ?? "Andere App") }
    }

    /// `-REDFitHealthReport`: prints the supply (day counts and app names, no values) for a check over the cable.
    func reportIfAsked() async {
        guard ProcessInfo.processInfo.arguments.contains("-REDFitHealthReport") else { return }
        print("RFREPORT connected=\(connected) earliest=\(store.earliestPermittedSampleDate())")
        for s in await supply() { print("RFREPORT \(s.id) days=\(s.days) first=\(s.first.map { "\($0)" } ?? "-") last=\(s.last.map { "\($0)" } ?? "-") sources=\(s.sources)") }
        if (try? await store.statusForAuthorizationRequest(toShare: [], read: Set(Self.foodTypes.map(\.1)))) == .unnecessary {
            let found = (try? await readMeals()) ?? []
            for (app, list) in Dictionary(grouping: found, by: \.app) { print("RFREPORT food \(app) meals=\(list.count) named=\(list.filter { $0.meal.name != nil }.count) first=\(list.first!.meal.start) last=\(list.last!.meal.start)") }
            if found.isEmpty { print("RFREPORT food none") }
        } else { print("RFREPORT food not asked yet") }
        await refresh()
        print("RFREPORT shown nights=\(days.filter { $0.night != nil }.count) resting=\(days.filter { $0.resting != nil }.count) steps=\(days.filter { $0.steps != nil }.count) workouts=\(workouts.count) problem=\(problem ?? "-")")
        print("RFREPORT end"); fflush(stdout)
    }

    nonisolated private static func kind(_ type: HKWorkoutActivityType) -> (name: String, icon: String) {
        switch type {
        case .running: ("Laufen", "figure.run")
        case .walking: ("Gehen", "figure.walk")
        case .hiking: ("Wandern", "figure.hiking")
        case .cycling: ("Velo", "figure.outdoor.cycle")
        case .swimming: ("Schwimmen", "figure.pool.swim")
        case .traditionalStrengthTraining, .functionalStrengthTraining: ("Krafttraining", "dumbbell.fill")
        case .coreTraining: ("Rumpftraining", "figure.core.training")
        case .highIntensityIntervalTraining: ("Intervalltraining", "figure.highintensity.intervaltraining")
        case .rowing: ("Rudern", "figure.rower")
        case .elliptical: ("Crosstrainer", "figure.elliptical")
        case .stairClimbing, .stairs, .stepTraining: ("Treppen", "figure.stairs")
        case .jumpRope: ("Seilspringen", "figure.jumprope")
        case .yoga: ("Yoga", "figure.yoga")
        case .pilates: ("Pilates", "figure.pilates")
        case .flexibility: ("Dehnen", "figure.flexibility")
        case .mindAndBody: ("Atmen und Ruhe", "figure.mind.and.body")
        case .mixedCardio: ("Cardio", "figure.mixed.cardio")
        case .swimBikeRun: ("Triathlon", "figure.run")
        case .soccer: ("Fussball", "figure.soccer")
        case .tennis: ("Tennis", "figure.tennis")
        case .downhillSkiing: ("Ski", "figure.skiing.downhill")
        case .crossCountrySkiing: ("Langlauf", "figure.skiing.crosscountry")
        case .snowboarding: ("Snowboard", "figure.snowboarding")
        case .climbing: ("Klettern", "figure.climbing")
        default: ("Training", "figure.mixed.cardio")
        }
    }

    #if DEBUG
    /// Made-up numbers for the UI test (-REDFitHealthDemo): Debug builds only, never in the iPhone build.
    static let demo = ProcessInfo.processInfo.arguments.contains("-REDFitHealthDemo")
    private static func demoMeals() -> [FoundMeal] {
        let cal = Calendar.current
        return HealthDayCore.days(20, until: Date(), calendar: cal).flatMap { day in
            [(8, "Haferflocken mit Beeren", 420.0), (12, "Reis mit Poulet", 680), (19, "Lachs mit Gemüse", 610)].map { hour, name, kcal in
                let at = cal.date(byAdding: .hour, value: hour, to: day)!
                return FoundMeal(meal: .init(id: "health:demo-\(Int(at.timeIntervalSince1970))", source: "demo", start: at, name: name,
                                             values: [.kcal: kcal, .protein: kcal / 14, .carbs: kcal / 9, .fat: kcal / 32]), app: "Beispiel-App")
            }
        }
    }
    private static func demoData() -> ([RFHealthDay], [RFHealthWorkout]) {
        let cal = Calendar.current
        let days = HealthDayCore.days(dayCount, until: Date(), calendar: cal).enumerated().map { i, date in
            let m = Double([0, 25, -40, 10, 35, -15, 5][i % 7]) * 60
            let stages: [HealthDayCore.Stage: TimeInterval] = [.deep: 4500 + m / 2, .core: 14400 + m, .rem: 5400, .awake: 900]
            let night = HealthDayCore.Night(stages: stages, asleep: 24300 + m * 1.5, source: "com.garmin.connect.mobile")
            return RFHealthDay(date: date, night: i == 4 ? nil : night, resting: i == 4 ? nil : 52 + Double([0, 1, 3, 2, 0, -1, 1][i % 7]), steps: 6200 + Double(i * 977 % 6100))
        }
        func at(_ day: Int, _ hour: Int, _ minutes: Int) -> (Date, Date) {
            let start = cal.date(byAdding: .hour, value: hour, to: cal.date(byAdding: .day, value: -day, to: cal.startOfDay(for: Date()))!)!
            return (start, start.addingTimeInterval(Double(minutes) * 60))
        }
        let list: [(HKWorkoutActivityType, Int, Int, Int)] = [(.running, 1, 7, 48), (.traditionalStrengthTraining, 2, 18, 65), (.cycling, 4, 17, 92), (.hiking, 7, 9, 214)]
        return (days, list.map { type, day, hour, minutes in
            let (start, end) = at(day, hour, minutes), k = kind(type)
            return RFHealthWorkout(id: "demo-\(day)", name: k.name, icon: k.icon, start: start, end: end, source: "Garmin")
        })
    }
    #else
    static let demo = false
    #endif
}

// MARK: - texts

enum RFHealthText {
    static func hours(_ seconds: TimeInterval) -> String {
        let minutes = Int((seconds / 60).rounded())
        return minutes < 60 ? "\(minutes) min" : "\(minutes / 60) h \(String(format: "%02d", minutes % 60))"
    }
    static func spokenHours(_ seconds: TimeInterval) -> String {
        let minutes = Int((seconds / 60).rounded())
        return "\(minutes / 60) Stunden \(minutes % 60) Minuten"
    }
    static func day(_ date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "Heute" }
        if cal.isDateInYesterday(date) { return "Gestern" }
        return date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }
    static func whole(_ value: Double) -> String { Int(value.rounded()).formatted() }
}

/// Reads again whenever the page appears or the app comes back to the front. A task of its own:
/// one tied to the view is cancelled halfway when the page moves off screen.
struct RFHealthRefresh: ViewModifier {
    let health: RFHealthModel
    func body(content: Content) -> some View {
        content
            .onAppear { Task { await health.refresh() } }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in Task { await health.refresh() } }
    }
}

// MARK: - card in the Körper tab

struct RFHealthCard: View {
    @ObservedObject var model: RFAppModel
    @ObservedObject var health = RFHealthModel.shared

    var body: some View {
        RFCard(title: "Erholung und Alltag", systemImage: "heart.text.square") {
            if !health.connected { RFHealthConnect(health: health) }
            else if !health.loaded { ProgressView("Apple Health wird gelesen …").frame(maxWidth: .infinity, minHeight: 90) }
            else if !health.hasData { RFHealthEmpty(health: health) }
            else {
                RFHealthTiles(health: health)
                if let last = health.workouts.first { RFHealthWorkoutRow(workout: last, twin: nil) }
                if let problem = health.problem { Text(problem).font(.footnote).foregroundStyle(.secondary) }
                NavigationLink { RFHealthView(model: model) } label: {
                    HStack { Text("Verlauf ansehen"); Spacer(); Image(systemName: "chevron.right").font(.footnote.weight(.bold)) }
                        .font(.subheadline.weight(.semibold)).foregroundStyle(model.accent)
                        .frame(minHeight: 44).contentShape(.rect)
                }
                .buttonStyle(RFPressStyle())
                .accessibilityIdentifier("redfit-health-open")
            }
        }
        .modifier(RFHealthRefresh(health: health))
    }
}

private struct RFHealthConnect: View {
    @ObservedObject var health: RFHealthModel
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Sieh hier Schlaf, Ruhepuls, Schritte und Trainings deiner Uhr. RED Fit liest sie aus Apple Health, und alles bleibt auf deinem iPhone.")
                .font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Button { Task { await health.connect() } } label: { Text(health.connecting ? "Wird verbunden …" : "Mit Apple Health verbinden") }
                .buttonStyle(RFMainButtonStyle()).disabled(health.connecting)
                .accessibilityIdentifier("redfit-health-connect")
            if let problem = health.problem { Text(problem).font(.footnote).foregroundStyle(.secondary) }
        }
    }
}

private struct RFHealthEmpty: View {
    @ObservedObject var health: RFHealthModel
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if RFLook.current != .classic { RFGorillaPicture(pose: .heart, height: 230) }
            Text(health.problem ?? "Noch keine Daten in Apple Health").font(.subheadline.weight(.semibold))
            Text("1. Schalte in der App Garmin Connect das Teilen mit Apple Health ein.\n2. Erlaube RED Fit das Lesen: Health-App, dein Profilbild, Apps, RED Fit.")
                .font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Button { if let url = URL(string: "x-apple-health://") { UIApplication.shared.open(url) } } label: {
                Label("Health-App öffnen", systemImage: "arrow.up.forward.app").frame(minHeight: 32)
            }
            .buttonStyle(.glass)
        }
        .accessibilityIdentifier("redfit-health-empty")
    }
}

private struct RFHealthTiles: View {
    @ObservedObject var health: RFHealthModel
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(alignment: .top, spacing: 10))
        let night = health.days.last { $0.night != nil }, pulse = health.days.last { $0.resting != nil }, steps = health.days.last { $0.steps != nil }
        layout {
            tile("Schlaf", "bed.double.fill", night?.night.map { RFHealthText.hours($0.asleep) }, night?.date, spoken: night?.night.map { RFHealthText.spokenHours($0.asleep) })
            tile("Ruhepuls", "heart.fill", pulse?.resting.map(RFHealthText.whole), pulse?.date, spoken: pulse?.resting.map { RFHealthText.whole($0) + " Schläge pro Minute" })
            tile("Schritte", "figure.walk", steps?.steps.map(RFHealthText.whole), steps?.date, spoken: nil)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("redfit-health-tiles")
    }

    /// The day is always named: a watch that has not synced yet must not pass off an old value as today's.
    private func tile(_ title: String, _ icon: String, _ value: String?, _ date: Date?, spoken: String?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: icon).foregroundStyle(RFTheme.accent).font(.subheadline).frame(minHeight: 20)
            Text(value ?? "–").font(.system(.title2, design: .rounded).weight(.bold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
            Text(title).font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
            Text(date.map(RFHealthText.day) ?? "Keine Daten").font(.footnote).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.primary.opacity(0.05), in: .rect(cornerRadius: 16))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): \(spoken ?? value ?? "keine Daten")\(date.map { ", " + RFHealthText.day($0) } ?? "")")
    }
}

private struct RFHealthWorkoutRow: View {
    let workout: RFHealthWorkout
    /// The RED Fit workout logged at the same time, if any.
    let twin: String?
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: workout.icon).font(.title3).foregroundStyle(RFTheme.accent).frame(width: 32)
            VStack(alignment: .leading, spacing: 3) {
                Text(workout.name).font(.subheadline.weight(.semibold))
                Text("\(RFHealthText.day(workout.start)) · \(workout.source)").font(.footnote).foregroundStyle(.secondary)
                if let twin { Text("Gleichzeitig mit «\(twin)» in RED Fit").font(.footnote).foregroundStyle(.secondary) }
            }
            Spacer(minLength: 8)
            Text(RFHealthText.hours(workout.end.timeIntervalSince(workout.start))).font(.subheadline.weight(.semibold)).monospacedDigit()
        }
        .frame(minHeight: 44)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - the page behind it

struct RFHealthView: View {
    @ObservedObject var model: RFAppModel
    @ObservedObject var health = RFHealthModel.shared
    @AppStorage("redfit.health.span") private var spanDays = HealthDayCore.Span.quarter.rawValue
    @State private var allSessions = false
    private var range: HealthDayCore.Span { HealthDayCore.Span(rawValue: spanDays) ?? .quarter }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if !health.connected {
                    if RFLook.current != .classic { RFGorillaPicture(pose: .sleep, height: 250) }
                    RFCard(title: "Apple Health", systemImage: "heart.text.square") { RFHealthConnect(health: health) }
                } else if !health.loaded {
                    ProgressView("Apple Health wird gelesen …").frame(maxWidth: .infinity, minHeight: 200)
                } else {
                    if !health.hasData { RFCard(title: "Apple Health", systemImage: "heart.text.square") { RFHealthEmpty(health: health) } }
                    else {
                        Picker("Zeitraum", selection: $spanDays) {
                            Text("2 Wochen").tag(14); Text("30 Tage").tag(30); Text("90 Tage").tag(90); Text("1 Jahr").tag(365)
                        }
                        .pickerStyle(.segmented).accessibilityIdentifier("redfit-health-span")
                        Group { sleep; pulse; steps }.id(spanDays)
                        sessions
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("RED Fit liest diese Werte nur und speichert keine Kopie. Fehlt etwas, öffne zuerst Garmin Connect, damit die Uhr ihre Daten abgibt.")
                            .font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        Button("Verbindung ausschalten") { health.disconnect() }
                            .font(.subheadline.weight(.semibold)).frame(minHeight: 44)
                            .accessibilityIdentifier("redfit-health-disconnect")
                    }
                    .padding(.horizontal, 4)
                }
            }
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .refreshable { await health.refresh() }
        .background(RFTheme.background.ignoresSafeArea())
        .navigationTitle("Erholung und Alltag").navigationBarTitleDisplayMode(.inline)
        .modifier(RFHealthRefresh(health: health))
        .accessibilityIdentifier("redfit-health-page")
    }

    private static let stages: [(HealthDayCore.Stage, String)] = [(.deep, "Tief"), (.core, "Leicht"), (.rem, "REM"), (.asleep, "Schlaf")]
    private func average(_ values: [Double]) -> Double? { values.isEmpty ? nil : values.reduce(0, +) / Double(values.count) }
    private var shown: [RFHealthDay] { Array(health.days.suffix(range.rawValue)) }
    private func averages(_ value: (RFHealthDay) -> Double?) -> [(date: Date, value: Double)] {
        HealthDayCore.averages(Dictionary(shown.compactMap { d in value(d).map { (d.date, $0) } }, uniquingKeysWith: { a, _ in a }),
                               span: range, until: Date(), calendar: .current)
    }
    /// The whole span stays on the axis, so a missing night is a gap and not a shorter chart.
    private var span: ClosedRange<Date> {
        let cal = Calendar.current, first = shown.first?.date ?? Date(), last = shown.last?.date ?? Date()
        return (cal.dateInterval(of: range.unit, for: first)?.start ?? first)...(cal.dateInterval(of: range.unit, for: last)?.end ?? last)
    }
    private var dayAxis: some AxisContent {
        AxisMarks(values: range == .year ? .stride(by: .month, count: 2) : .stride(by: .day, count: [14: 4, 30: 7][range.rawValue] ?? 21)) { _ in
            AxisValueLabel(format: range == .year ? .dateTime.month(.abbreviated) : .dateTime.day().month(.abbreviated))
        }
    }
    private var spanText: String { [14: "letzte zwei Wochen", 30: "letzte 30 Tage", 90: "letzte 90 Tage, pro Woche gemittelt"][range.rawValue] ?? "letztes Jahr, pro Monat gemittelt" }
    /// Says how much the average rests on: a few nights are not a habit.
    private func basis(_ count: Int, _ word: String) -> String { " · \(count) \(word)" }

    private var sleep: some View {
        let nights = shown.filter { $0.night != nil }
        let bars = used(nights).map { stage in (stage: stage, points: averages { $0.night.map { n in n.stages[stage.0] ?? 0 } }) }
        return section("Schlaf", "bed.double.fill", average(nights.compactMap { $0.night?.asleep }).map { "Im Schnitt \(RFHealthText.hours($0)) pro Nacht" + basis(nights.count, nights.count == 1 ? "Nacht" : "Nächte") }) {
            Chart {
                ForEach(bars, id: \.stage.1) { bar in
                    ForEach(bar.points, id: \.date) { p in
                        BarMark(x: .value("Tag", p.date, unit: range.unit), y: .value("Stunden", p.value / 3600), width: .ratio(0.62))
                            .foregroundStyle(by: .value("Phase", bar.stage.1))
                    }
                }
            }
            .chartForegroundStyleScale(domain: bars.map(\.stage.1), range: bars.map { color($0.stage.0) })
            .chartXScale(domain: span).chartXAxis { dayAxis }
            .chartYAxis { AxisMarks(values: .automatic(desiredCount: 4)) { AxisGridLine(); AxisValueLabel(format: Decimal.FormatStyle().notation(.automatic)) } }
            .modifier(RFChartReveal(bars: true))
            .accessibilityLabel("Schlaf pro Nacht in Stunden, \(spanText)")
        }
    }
    private func used(_ nights: [RFHealthDay]) -> [(HealthDayCore.Stage, String)] {
        Self.stages.filter { stage in nights.contains { ($0.night?.stages[stage.0] ?? 0) > 0 } }
    }
    private func color(_ stage: HealthDayCore.Stage) -> Color {
        switch stage {
        case .deep, .asleep: RFTheme.accent
        case .core: RFTheme.accent.opacity(0.45)
        case .rem: Color.primary.opacity(0.7)
        case .awake: Color.primary.opacity(0.2)
        }
    }

    private var pulse: some View {
        let all = shown.compactMap(\.resting), points = averages(\.resting)
        let low = (points.map(\.value).min() ?? 40) - 3, high = (points.map(\.value).max() ?? 80) + 3
        return section("Ruhepuls", "heart.fill", average(all).map { "Im Schnitt \(RFHealthText.whole($0)) Schläge pro Minute" + basis(all.count, all.count == 1 ? "Tag" : "Tage") }) {
            Chart(points, id: \.date) { p in
                LineMark(x: .value("Tag", p.date, unit: range.unit), y: .value("Ruhepuls", p.value)).foregroundStyle(model.accent)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round)).interpolationMethod(.monotone)
                PointMark(x: .value("Tag", p.date, unit: range.unit), y: .value("Ruhepuls", p.value)).foregroundStyle(model.accent).symbolSize(28)
            }
            .chartXScale(domain: span).chartYScale(domain: low...high).chartXAxis { dayAxis }
            .modifier(RFChartReveal())
            .accessibilityLabel("Ruhepuls, \(spanText)")
        }
    }

    private var steps: some View {
        let points = averages(\.steps)
        // Today is not over yet and would pull the average down.
        let full = shown.filter { !Calendar.current.isDateInToday($0.date) }.compactMap(\.steps)
        return section("Schritte", "figure.walk", average(full).map { "Im Schnitt \(RFHealthText.whole($0)) pro Tag, ohne heute" + basis(full.count, full.count == 1 ? "Tag" : "Tage") }) {
            Chart(points, id: \.date) { p in
                BarMark(x: .value("Tag", p.date, unit: range.unit), y: .value("Schritte", p.value), width: .ratio(0.62))
                    .foregroundStyle(model.accent.gradient).cornerRadius(4)
            }
            .chartXScale(domain: span).chartXAxis { dayAxis }
            .modifier(RFChartReveal(bars: true))
            .accessibilityLabel("Schritte pro Tag, \(spanText)")
        }
    }

    /// One metric: its chart, or a plain line when Apple Health has nothing of it.
    private func section<C: View>(_ title: String, _ icon: String, _ summary: String?, @ViewBuilder chart: () -> C) -> some View {
        RFCard(title: title, systemImage: icon) {
            if summary == nil && !hasAny(title) {
                if RFLook.current != .classic, let pose = [ "Schlaf": .sleep, "Ruhepuls": .heart, "Schritte": .steps ][title] as RFGorillaPicture.Pose? { RFGorillaPicture(pose: pose, height: 180) }
                Text("Keine Daten in diesem Zeitraum. Wähle oben einen längeren.").font(.subheadline).foregroundStyle(.secondary)
            } else {
                if let summary { Text(summary).font(.subheadline).foregroundStyle(.secondary) }
                chart().frame(height: 160)
            }
        }
    }
    private func hasAny(_ title: String) -> Bool { title == "Schritte" && shown.contains { $0.steps != nil } }

    private var sessions: some View {
        RFCard(title: "Trainings deiner Uhr", systemImage: "applewatch") {
            let from = shown.first?.date ?? .distantPast, found = health.workouts.filter { $0.start >= from }
            let list = allSessions ? found : Array(found.prefix(8))
            if found.isEmpty {
                Text("Keine Trainings in diesem Zeitraum.").font(.subheadline).foregroundStyle(.secondary)
            } else {
                let own = model.data.records("workouts")
                VStack(spacing: 12) {
                    ForEach(list) { w in
                        RFHealthWorkoutRow(workout: w, twin: twin(of: w, in: own))
                        if w.id != list.last?.id { Divider() }
                    }
                }
                if found.count > list.count {
                    Button("Alle \(found.count) anzeigen") { allSessions = true }.font(.subheadline.weight(.semibold)).frame(minHeight: 44)
                }
                Text("Sie zählen nicht zu deiner Wochenserie.").font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
    private func twin(of workout: RFHealthWorkout, in own: [RFRecord]) -> String? {
        let span = DateInterval(start: workout.start, end: max(workout.start, workout.end))
        return own.first { w in
            let start = w.number("start") / 1000, end = w.number("end") / 1000
            guard start > 0, end > start else { return false }
            return HealthDayCore.same(span, DateInterval(start: Date(timeIntervalSince1970: start), end: Date(timeIntervalSince1970: end)))
        }?.string("name", "Training")
    }
}
