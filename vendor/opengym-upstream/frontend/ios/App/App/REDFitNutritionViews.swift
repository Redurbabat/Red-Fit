import SwiftUI
import Charts

enum RFDay {
    static func key(_ date: Date) -> String {
        let formatter = DateFormatter(); formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX"); formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}

/// A progress ring that fills from empty to its value when it appears and glides to new values.
struct RFRing: View {
    let value: Double
    let color: Color
    var lineWidth: CGFloat = 10
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = 0.0
    var body: some View {
        ZStack {
            Circle().stroke(color.opacity(0.18), lineWidth: lineWidth)
            Circle().trim(from: 0, to: shown)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            // Past the goal: a second lap in a lighter tone, so too much is visible at a glance.
            if value > 1 {
                Circle().trim(from: 0, to: min(1, value - 1) * min(1, shown))
                    .stroke(color.opacity(0.55), style: StrokeStyle(lineWidth: lineWidth * 0.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
        }
        .onAppear { set(value) }
        .onChange(of: value) { _, new in set(new) }
    }
    private func set(_ v: Double) {
        let target = min(1, max(0, v))
        if reduceMotion { shown = target } else { withAnimation(.spring(response: 0.9, dampingFraction: 0.85)) { shown = target } }
    }
}

struct RFMacroSummary: View {
    let totals: RFRecord
    let goal: RFRecord
    @Environment(\.dynamicTypeSize) private var textSize
    private static let macros: [(label: String, key: String, color: Color)] = [
        ("Protein", "protein", .blue), ("Kohlenhydrate", "carbs", .orange), ("Fett", "fat", .purple)]

    private func share(_ key: String) -> Double {
        let target = goal.number(key)
        return target > 0 ? totals.number(key) / target : 0
    }

    var body: some View {
        // Very large text: the nutrients stand under the ring, so no number breaks in the middle.
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 18)) : AnyLayout(HStackLayout(spacing: 22))
        layout {
            ZStack {
                RFRing(value: share("kcal"), color: RFTheme.accent, lineWidth: 14)
                VStack(spacing: 0) {
                    Text(totals.number("kcal").formatted(.number.precision(.fractionLength(0))))
                        .font(.system(.title, design: .rounded).weight(.bold))
                        .contentTransition(.numericText())
                        .animation(.snappy, value: Int(totals.number("kcal")))
                    Text(goal.number("kcal") > 0 ? "von \(Int(goal.number("kcal")))" : "kcal")
                        .font(.caption2).foregroundStyle(.secondary)
                }
                .minimumScaleFactor(0.6).lineLimit(1).padding(18)
            }
            .frame(width: 124, height: 124)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Kalorien")
            .accessibilityValue(goal.number("kcal") > 0 ? "\(Int(totals.number("kcal"))) von \(Int(goal.number("kcal"))) Kilokalorien" : "\(Int(totals.number("kcal"))) Kilokalorien")

            VStack(alignment: .leading, spacing: 12) {
                ForEach(Self.macros, id: \.key) { macro in
                    HStack(spacing: 10) {
                        RFRing(value: share(macro.key), color: macro.color, lineWidth: 5).frame(width: 28, height: 28)
                        VStack(alignment: .leading, spacing: 1) {
                            HStack(alignment: .firstTextBaseline, spacing: 3) {
                                Text(totals.number(macro.key).formatted(.number.precision(.fractionLength(0...1))) + " g")
                                    .font(.subheadline.weight(.semibold)).foregroundStyle(macro.color)
                                    .contentTransition(.numericText())
                                    .animation(.snappy, value: totals.number(macro.key))
                                if goal.number(macro.key) > 0 {
                                    Text("/ \(Int(goal.number(macro.key))) g").font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                            .lineLimit(1).minimumScaleFactor(0.7)
                            Text(macro.label).font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 10)
        .monospacedDigit()
    }
}

struct RFNutritionView: View {
    @ObservedObject var model: RFAppModel
    @State private var day = Date()
    @State private var addFood = false
    @State private var addMeal: MealSlot?
    @State private var addRecipe = false
    private struct MealSlot: Identifiable { let id: String }
    private var meals: [RFRecord] { model.data.record("nutrition").records("entries").filter { $0.string("date") == RFDay.key(day) } }
    private var totals: RFRecord {
        var total: [String: Any] = [:]
        for key in ["kcal", "protein", "carbs", "fat"] { total[key] = meals.reduce(0) { $0 + $1.number(key) } }
        return RFRecord(total)
    }
    var body: some View {
        List { Group {
            if model.look != .classic { Section { RFNutritionHero(meals: meals, kcal: totals.number("kcal"), goal: model.data.record("goal").number("kcal")).listRowInsets(EdgeInsets()).listRowBackground(Color.clear).listRowSeparator(.hidden) } }
            Section {
                RFWeekStrip(day: $day, logged: Set(model.data.record("nutrition").records("entries").map { $0.string("date") }))
                RFMacroSummary(totals: totals, goal: model.data.record("goal"))
            }
            Section("Mahlzeiten") {
                ForEach(["Frühstück", "Mittagessen", "Abendessen", "Snack"], id: \.self) { type in
                    let entries = meals.filter { $0.string("mealType") == type }
                    mealHeader(type, entries)
                    ForEach(entries) { meal in
                        HStack(spacing: 12) {
                            if RFLook.current != .classic { RFFoodPicture(name: meal.string("foodName"), version: 0).frame(width: 46, height: 42) }
                            VStack(alignment: .leading, spacing: 5) {
                                Text(meal.string("foodName"))
                                Text(meal.bool("portion") ? "1 Portion" : meal.number("grams").formatted(.number.precision(.fractionLength(0...1))) + " g").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer(); Text("\(Int(meal.number("kcal").rounded())) kcal").font(.subheadline).monospacedDigit()
                        }
                        .padding(.leading, RFLook.current == .classic ? 44 : 0)
                        .swipeActions { Button("Entfernen", role: .destructive) { model.perform("removeMeal", ["id": meal.id]) } }
                    }
                }
            }
            Section("Verlauf") {
                NavigationLink { RFNutritionHistory(model: model) } label: { Label("Kalorien und Nährwerte", systemImage: "chart.bar.fill") }.accessibilityIdentifier("redfit-nutrition-history")
                NavigationLink { RFMealImport(model: model) } label: { Label("Aus anderer App übernehmen", systemImage: "square.and.arrow.down") }.accessibilityIdentifier("redfit-meal-import")
            }
            Section("Planen & vorbereiten") {
                NavigationLink { RFMealPlanView(model: model) } label: { Label("Wochen-Essensplan", systemImage: "calendar") }
                NavigationLink { RFShoppingView(model: model) } label: { Label("Einkaufsliste", systemImage: "basket") }
                Button("Rezept erstellen", systemImage: "book.closed") { addRecipe = true }
                Button("Lebensmittel anlegen", systemImage: "plus") { addFood = true }
                NavigationLink { RFGoalsView(model: model) } label: { Label("Ernährungsziele", systemImage: "target") }
            }
            Section("Deine Lebensmittel & Rezepte") {
                ForEach(model.data.record("nutrition").records("foods")) { food in
                    HStack {
                        if RFLook.current == .classic { Label(food.string("name"), systemImage: food.raw["recipe"] is [String: Any] ? "book.closed" : "carrot") }
                        else {
                            RFFoodPicture(name: food.string("name"), version: 0).frame(width: 46, height: 42)
                            Text(food.string("name"))
                            if food.raw["recipe"] is [String: Any] { Image(systemName: "book.closed").font(.footnote).foregroundStyle(.secondary).accessibilityLabel("Rezept") }
                        }
                        Spacer(); Text("\(Int(food.number("kcal100").rounded())) / 100 g").font(.caption).foregroundStyle(.secondary)
                    }
                }
                if model.data.record("nutrition").records("foods").isEmpty { Text("Lege ein Lebensmittel mit den Nährwerten seiner Verpackung an.").foregroundStyle(.secondary) }
            }
        }.listRowBackground(RFTheme.card) }.rfScreen().navigationTitle("Ernährung").accessibilityIdentifier("redfit-native-nutrition")
            .sheet(item: $addMeal) { RFFoodStage(model: model, date: day, meal: $0.id) }
            .sheet(isPresented: $addFood) { RFFoodEditor(model: model) }
            .sheet(isPresented: $addRecipe) { RFRecipeEditor(model: model) }
    }
}

extension RFNutritionView {
    private static let icons = ["Frühstück": "sunrise.fill", "Mittagessen": "sun.max.fill", "Abendessen": "moon.stars.fill", "Snack": "leaf.fill"]

    /// The last time this meal was logged before the chosen day.
    private func earlier(_ type: String) -> [RFRecord] {
        let before = model.data.record("nutrition").records("entries").filter { $0.string("mealType") == type && $0.string("date") < RFDay.key(day) }
        guard let last = before.map({ $0.string("date") }).max() else { return [] }
        return before.filter { $0.string("date") == last }
    }

    private func mealHeader(_ type: String, _ entries: [RFRecord]) -> some View {
        let last = entries.isEmpty ? earlier(type) : []
        return HStack(spacing: 12) {
            Image(systemName: Self.icons[type] ?? "fork.knife").foregroundStyle(entries.isEmpty ? AnyShapeStyle(.secondary) : AnyShapeStyle(RFTheme.accent)).frame(width: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(type).font(.headline)
                Text(entries.isEmpty ? "Noch nichts erfasst" : "\(Int(entries.reduce(0) { $0 + $1.number("kcal") }.rounded())) kcal").font(.footnote).foregroundStyle(.secondary).monospacedDigit()
            }
            Spacer(minLength: 4)
            if !last.isEmpty {
                Button { again(last) } label: { Image(systemName: "arrow.counterclockwise").frame(width: 44, height: 44).contentShape(.circle) }
                    .disabled(model.pending > 0).accessibilityLabel("\(type) vom letzten Mal wiederholen: \(last.map { $0.string("foodName") }.joined(separator: ", "))")
            }
            Button { addMeal = MealSlot(id: type) } label: { Image(systemName: "plus.circle.fill").font(.title2).frame(width: 44, height: 44).contentShape(.circle) }
                .accessibilityLabel("\(type) erfassen").accessibilityIdentifier("redfit-add-\(type)")
        }
        .buttonStyle(.borderless).tint(RFTheme.accent)
    }

    private func again(_ entries: [RFRecord]) {
        model.perform("addMeals", ["entries": entries.map { $0.raw.merging(["id": UUID().uuidString, "date": RFDay.key(day)]) { _, new in new } }])
    }
}

/// The week of the chosen day; a dot marks days with something logged. The month opens for any other day.
private struct RFWeekStrip: View {
    @Binding var day: Date
    let logged: Set<String>
    private var week: [Date] {
        let cal = Calendar.current, start = cal.dateInterval(of: .weekOfYear, for: day)?.start ?? day
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
    }
    var body: some View {
        VStack(spacing: 10) {
            HStack {
                move(-7, "chevron.left", "Woche zurück")
                Spacer()
                DatePicker("Tag", selection: $day, displayedComponents: .date).labelsHidden()
                Spacer()
                move(7, "chevron.right", "Woche vor")
            }
            HStack(spacing: 4) {
                ForEach(week, id: \.self) { date in
                    let on = Calendar.current.isDate(date, inSameDayAs: day), has = logged.contains(RFDay.key(date))
                    Button { day = date } label: {
                        VStack(spacing: 4) {
                            Text(date.formatted(.dateTime.weekday(.narrow))).font(.caption2)
                            Text(date.formatted(.dateTime.day())).font(.subheadline.weight(.bold)).monospacedDigit()
                            Circle().fill(on ? RFTheme.onAccent : RFTheme.accent).frame(width: 5, height: 5).opacity(has ? 1 : 0)
                        }
                        .foregroundStyle(on ? RFTheme.onAccent : Calendar.current.isDateInToday(date) ? RFTheme.accent : Color.primary)
                        .frame(maxWidth: .infinity, minHeight: 58)
                        .background(on ? RFTheme.accent : Color.primary.opacity(0.05), in: .rect(cornerRadius: 14))
                    }
                    .accessibilityLabel(date.formatted(.dateTime.weekday(.wide).day().month(.wide)) + (has ? ", mit Einträgen" : ""))
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .buttonStyle(.borderless).padding(.vertical, 6)
    }
    private func move(_ days: Int, _ icon: String, _ label: String) -> some View {
        Button { day = Calendar.current.date(byAdding: .day, value: days, to: day) ?? day } label: { Image(systemName: icon).frame(width: 44, height: 44).contentShape(.rect) }.accessibilityLabel(label)
    }
}

/// Calories and macros over time, from what is logged in RED Fit. Days without an entry are left out.
struct RFNutritionHistory: View {
    @ObservedObject var model: RFAppModel
    /// Days looked at; 0 is everything there is.
    @AppStorage("redfit.nutrition.history.span") private var span = 365
    /// How many stretches back from today.
    @State private var page = 0
    // The colours of the rings on the nutrition page: the same data keeps its colour.
    private static let kinds: [(title: String, key: String, unit: String, color: Color)] = [
        ("Kalorien", "kcal", "kcal", RFTheme.accent), ("Protein", "protein", "g", .blue), ("Kohlenhydrate", "carbs", "g", .orange), ("Fett", "fat", "g", .purple)]
    private static let spans: [(days: Int, short: String, long: String)] = [
        (14, "2 W", "2 Wochen"), (30, "30 T", "30 Tage"), (90, "90 T", "90 Tage"), (365, "1 J", "1 Jahr"), (0, "Alles", "Alles")]

    private func perDay() -> [String: [Date: Double]] {
        var out: [String: [Date: Double]] = [:]
        for e in model.data.record("nutrition").records("entries") {
            guard let date = RFDates.date(e.string("date")) else { continue }
            let day = Calendar.current.startOfDay(for: date)
            for kind in Self.kinds { out[kind.key, default: [:]][day, default: 0] += e.number(kind.key) }
        }
        return out
    }
    var body: some View {
        let cal = Calendar.current, today = cal.startOfDay(for: Date()), all = perDay()
        let oldest = min(all["kcal"]?.keys.min() ?? today, today)
        let last = span == 0 ? today : cal.date(byAdding: .day, value: -page * span, to: today) ?? today
        let first = span == 0 ? oldest : cal.date(byAdding: .day, value: 1 - span, to: last) ?? last
        ScrollView {
            VStack(spacing: 18) {
                Picker("Zeitraum", selection: $span) { ForEach(Self.spans, id: \.days) { Text($0.short).tag($0.days).accessibilityLabel($0.long) } }
                    .pickerStyle(.segmented).onChange(of: span) { page = 0 }
                HStack {
                    move(1, "chevron.left", "Früher").disabled(span == 0 || first <= oldest)
                    Text(first.formatted(.dateTime.day().month(.abbreviated).year()) + " bis " + last.formatted(.dateTime.day().month(.abbreviated).year()))
                        .font(.subheadline.weight(.medium)).multilineTextAlignment(.center).frame(maxWidth: .infinity).contentTransition(.opacity)
                        .accessibilityIdentifier("redfit-history-range")
                    move(-1, "chevron.right", "Später").disabled(span == 0 || page == 0)
                }
                let dates = all["kcal"].map { Array($0.keys) } ?? []
                if !dates.contains(where: { $0 >= first && $0 <= last }) {
                    nothing(dates.filter { $0 <= last }.max(), today)
                } else { ForEach(Self.kinds, id: \.key) { kind in
                    RFNutrientCard(title: kind.title, key: kind.key, unit: kind.unit, color: kind.color, all: all[kind.key] ?? [:], goal: model.data.record("goal").number(kind.key), first: first, last: last, span: span)
                } }
            }
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 32)
        }
        .scrollIndicators(.hidden).background(RFTheme.background.ignoresSafeArea())
        .navigationTitle("Verlauf").navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("redfit-nutrition-history-page")
    }
    /// One card instead of four empty ones, with the way to the newest entries.
    private func nothing(_ newest: Date?, _ today: Date) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            if RFLook.current != .classic { RFGorillaPicture(pose: .harvest, height: 230) }
            Text("Hier ist nichts eingetragen").font(.headline)
            Text(newest.map { "Dein letzter Eintrag ist vom " + $0.formatted(.dateTime.day().month(.wide).year()) + "." } ?? "Sobald du Mahlzeiten einträgst, siehst du sie hier.")
                .font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if let newest, span > 0 {
                Button("Letzte Einträge zeigen") {
                    withAnimation(.easeOut(duration: 0.25)) { page = max(0, (Calendar.current.dateComponents([.day], from: newest, to: today).day ?? 0) / span) }
                }
                .buttonStyle(RFMainButtonStyle()).accessibilityIdentifier("redfit-history-newest")
            }
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading).background(RFTheme.card, in: .rect(cornerRadius: RFTheme.radius))
    }
    private func move(_ by: Int, _ icon: String, _ label: String) -> some View {
        Button { withAnimation(.easeOut(duration: 0.25)) { page = max(0, page + by) } } label: { Image(systemName: icon).frame(width: 44, height: 44).contentShape(.rect) }
            .accessibilityLabel(label).accessibilityIdentifier(by > 0 ? "redfit-history-earlier" : "redfit-history-later")
    }
}

/// The number of a card, its unit small beside it.
struct RFFigure: View {
    let value: String
    var unit = ""
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(value).font(.system(.largeTitle, design: .rounded).weight(.bold)).monospacedDigit().contentTransition(.numericText())
            Text(unit).font(.system(.body, design: .rounded).weight(.semibold)).foregroundStyle(.secondary)
        }
        .lineLimit(1).minimumScaleFactor(0.6)
    }
}

/// One nutrient over time. Bars, line or calendar: every card keeps the kind chosen for it.
private struct RFNutrientCard: View {
    enum Look: String, CaseIterable {
        case bars, line, calendar
        var icon: String { switch self { case .bars: "chart.bar.fill"; case .line: "chart.xyaxis.line"; case .calendar: "square.grid.3x3.fill" } }
        var name: String { switch self { case .bars: "Balken"; case .line: "Linie"; case .calendar: "Kalender" } }
    }
    let title: String, key: String, unit: String, color: Color
    let all: [Date: Double]
    let goal: Double
    let first: Date, last: Date
    let span: Int
    @AppStorage private var look: Look
    @State private var picked: Date?
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(title: String, key: String, unit: String, color: Color, all: [Date: Double], goal: Double, first: Date, last: Date, span: Int) {
        self.title = title; self.key = key; self.unit = unit; self.color = color; self.all = all; self.goal = goal
        self.first = first; self.last = last; self.span = span
        _look = AppStorage(wrappedValue: .bars, "redfit.nutrition.history.look.\(key)")
    }

    private var cal: Calendar { .current }
    private var length: Int { max(1, (cal.dateComponents([.day], from: first, to: last).day ?? 0) + 1) }
    private var step: Calendar.Component { length > 120 ? .month : length > 31 ? .weekOfYear : .day }
    private var days: [Date: Double] { all.filter { $0.key >= first && $0.key <= last } }
    private func mean(_ values: [Date: Double]) -> Double? { values.isEmpty ? nil : values.values.reduce(0, +) / Double(values.count) }
    private func amount(_ value: Double) -> String { "\(RFHealthText.whole(value)) \(unit)" }

    var body: some View {
        let days = days, points = HealthDayCore.averages(all, from: first, to: last, unit: step, calendar: cal)
        VStack(alignment: .leading, spacing: 16) {
            let top = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(alignment: .top))
            top {
                headline(days, points).frame(maxWidth: .infinity, alignment: .leading)
                switcher
            }
            if days.isEmpty {
                Text("Keine Einträge in diesem Zeitraum.").font(.subheadline).foregroundStyle(.secondary).frame(maxWidth: .infinity, minHeight: 80, alignment: .leading)
            } else {
                Group {
                    if look == .calendar { calendarGrid(days) } else { chart(points) }
                }
                .id("\(look.rawValue)-\(first)-\(last)").transition(.opacity)
            }
        }
        .padding(18).background(RFTheme.card, in: .rect(cornerRadius: RFTheme.radius))
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: look)
        .onChange(of: first) { picked = nil }.onChange(of: look) { picked = nil }.onChange(of: last) { picked = nil }
        .sensoryFeedback(.selection, trigger: shown(points)?.date)
    }

    /// What a finger rests on: the day in the calendar, else the bar or point beneath it.
    private func shown(_ points: [(date: Date, value: Double)]) -> (date: Date, value: Double)? {
        guard let picked else { return nil }
        if look == .calendar { return all[picked].map { (picked, $0) } }
        return points.min { abs(middle($0.date).timeIntervalSince(picked)) < abs(middle($1.date).timeIntervalSince(picked)) }
    }
    private func middle(_ date: Date) -> Date { cal.dateInterval(of: step, for: date).map { $0.start.addingTimeInterval($0.duration / 2) } ?? date }
    private func label(_ date: Date) -> String {
        if look == .calendar || step == .day { return date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).year()) }
        return step == .month ? "Schnitt " + date.formatted(.dateTime.month(.wide).year()) : "Schnitt Woche ab " + date.formatted(.dateTime.day().month(.abbreviated))
    }

    /// One number, one line beneath it: the chart is the point, not the text above it.
    private func headline(_ days: [Date: Double], _ points: [(date: Date, value: Double)]) -> some View {
        let now = mean(days), touched = shown(points)
        let before = span == 0 ? nil : mean(all.filter { $0.key < first && $0.key >= cal.date(byAdding: .day, value: -length, to: first) ?? first })
        return VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(color).accessibilityAddTraits(.isHeader)
            if let value = touched?.value ?? now {
                RFFigure(value: RFHealthText.whole(value), unit: unit)
                Text(touched.map { label($0.date) } ?? "Schnitt am Tag\(change(value, before))").font(.footnote).foregroundStyle(.secondary).contentTransition(.opacity)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
    /// Against the stretch before, in percent; a wobble under 3 % is not worth a word.
    private func change(_ now: Double, _ before: Double?) -> String {
        guard let before, before > 0 else { return "" }
        let percent = Int(((now / before - 1) * 100).rounded())
        return abs(percent) < 3 ? " · wie davor" : " · \(abs(percent)) % \(percent < 0 ? "weniger" : "mehr")"
    }

    private var switcher: some View {
        Picker("\(title) anzeigen als", selection: $look) {
            ForEach(Look.allCases, id: \.self) { Image(systemName: $0.icon).accessibilityLabel($0.name).tag($0) }
        }
        .pickerStyle(.segmented).frame(width: 138).accessibilityIdentifier("redfit-history-\(key)-look")
    }

    private func chart(_ points: [(date: Date, value: Double)]) -> some View {
        let start = cal.dateInterval(of: step, for: first)?.start ?? first, end = cal.dateInterval(of: step, for: last)?.end ?? last
        let touched = shown(points), calm = step == .day ? HealthDayCore.smoothed(points, window: 7) : points
        return VStack(alignment: .leading, spacing: 8) {
            Chart {
                if look == .bars {
                    ForEach(points, id: \.date) { p in
                        BarMark(x: .value("Tag", p.date, unit: step), y: .value(title, p.value), width: .ratio(0.62)).cornerRadius(4)
                            .foregroundStyle(color.opacity(touched == nil || touched?.date == p.date ? 1 : 0.35))
                    }
                } else {
                    ForEach(calm, id: \.date) { p in
                        AreaMark(x: .value("Tag", p.date, unit: step), y: .value(title, p.value)).interpolationMethod(.monotone)
                            .foregroundStyle(LinearGradient(colors: [color.opacity(0.28), color.opacity(0)], startPoint: .top, endPoint: .bottom))
                        LineMark(x: .value("Tag", p.date, unit: step), y: .value(title, p.value)).interpolationMethod(.monotone)
                            .foregroundStyle(color).lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    }
                    ForEach(points, id: \.date) { p in
                        PointMark(x: .value("Tag", p.date, unit: step), y: .value(title, p.value))
                            .symbolSize(touched?.date == p.date ? 90 : 18).foregroundStyle(touched?.date == p.date ? color : color.opacity(0.45))
                    }
                }
                if goal > 0 {
                    RuleMark(y: .value("Ziel", goal)).foregroundStyle(.secondary).lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                }
            }
            .chartXScale(domain: start...end)
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                    AxisValueLabel(format: length > 400 ? .dateTime.month(.abbreviated).year(.twoDigits) : step == .month ? .dateTime.month(.abbreviated) : .dateTime.day().month(.abbreviated))
                }
            }
            .chartYAxis {
                AxisMarks(values: .automatic(desiredCount: 3)) { AxisGridLine().foregroundStyle(Color.primary.opacity(0.08)); AxisValueLabel() }
            }
            // A tap stays until the next one, so the number can be read with the finger away.
            .chartGesture { proxy in
                SpatialTapGesture().onEnded { tap in
                    let old = touched?.date
                    picked = proxy.value(atX: tap.location.x, as: Date.self)
                    if let old, shown(points)?.date == old { picked = nil }
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .frame(height: 170).modifier(RFChartReveal(bars: look == .bars))
            .accessibilityLabel("\(title) im Verlauf, \(look.name)")
            // Beneath the plot, so it never lies on the data.
            let notes = [goal > 0 ? "Gestrichelt: Ziel \(amount(goal))" : nil, look == .line && step == .day ? "Linie: Schnitt über 7 Einträge" : nil].compactMap(\.self)
            if !notes.isEmpty { Text(notes.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
        }
    }

    /// One square per day, the fuller the closer to the goal. Up to a month as a calendar page, longer
    /// stretches as weeks side by side that open at the newest one.
    private func calendarGrid(_ days: [Date: Double]) -> some View {
        let top = goal > 0 ? goal : max(days.values.max() ?? 1, 1)
        let start = cal.dateInterval(of: .weekOfYear, for: first)?.start ?? first
        let weeks = ((cal.dateComponents([.day], from: start, to: last).day ?? 0) / 7) + 1
        func day(_ week: Int, _ weekday: Int) -> Date { cal.date(byAdding: .day, value: week * 7 + weekday, to: start) ?? start }
        return VStack(alignment: .leading, spacing: 8) {
            if length <= 31 {
                Grid(horizontalSpacing: 5, verticalSpacing: 5) {
                    ForEach(0..<weeks, id: \.self) { week in
                        GridRow { ForEach(0..<7, id: \.self) { square(day(week, $0), days, top, big: true) } }
                    }
                }
            } else {
                // Opens at the newest week with a few days in it, not at an empty stretch after it.
                let counts = Dictionary(grouping: days.keys) { (cal.dateComponents([.day], from: start, to: $0).day ?? 0) / 7 }.mapValues(\.count)
                let newest = counts.filter { $0.value >= 3 }.keys.max() ?? counts.keys.max() ?? weeks - 1
                ScrollViewReader { reader in ScrollView(.horizontal) {
                    LazyHStack(alignment: .top, spacing: 3) {
                        ForEach(0..<weeks, id: \.self) { week in
                            VStack(spacing: 3) {
                                ForEach(0..<7, id: \.self) { square(day(week, $0), days, top, big: false) }
                                Color.clear.frame(width: 17, height: 16).overlay(alignment: .leading) {
                                    // The month stands under the week that holds its first day.
                                    if let one = (0..<7).map({ day(week, $0) }).first(where: { cal.component(.day, from: $0) == 1 && $0 <= last }) {
                                        Text(one.formatted(cal.component(.month, from: one) == 1 ? .dateTime.month(.abbreviated).year(.twoDigits) : .dateTime.month(.abbreviated))).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize()
                                    }
                                }
                            }
                        }
                    }
                    .frame(height: 7 * 20 + 16)
                }
                .scrollIndicators(.hidden).onAppear { reader.scrollTo(min(newest + 1, weeks - 1), anchor: .trailing) } }
            }
            Text("Kräftige Farbe heisst nahe am Ziel").font(.caption).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title) im Kalender, \(days.count) Tage erfasst" + (goal > 0 ? ", \(days.values.filter { $0 >= goal }.count) davon am Ziel" : ""))
    }
    private func square(_ date: Date, _ days: [Date: Double], _ top: Double, big: Bool) -> some View {
        let value = days[date], strength = value.map { 0.18 + 0.82 * min(1, $0 / top) } ?? 0, inside = date >= first && date <= last
        return RoundedRectangle(cornerRadius: big ? 9 : 4)
            .fill(value == nil ? Color.primary.opacity(inside ? 0.06 : 0) : color.opacity(strength))
            .frame(width: big ? nil : 17, height: big ? 44 : 17).frame(maxWidth: big ? .infinity : 17)
            .overlay { if big, inside { Text(date.formatted(.dateTime.day())).font(.system(size: 13, weight: .medium)).foregroundStyle(strength > (scheme == .dark ? (key == "kcal" ? 0.5 : 0.7) : 0.85) ? AnyShapeStyle(key == "kcal" ? RFTheme.onAccent : (key == "carbs" ? .black : .white)) : AnyShapeStyle(.primary)) } }
            .overlay { if picked == date, value != nil { RoundedRectangle(cornerRadius: big ? 9 : 4).strokeBorder(Color.primary, lineWidth: 2) } }
            .contentShape(.rect).onTapGesture { picked = picked == date || value == nil ? nil : date }
    }
}

/// Takes the meals another app (MCI, for example) keeps in Apple Health over into RED Fit.
/// They become ordinary entries: in the totals, the history and the backup.
struct RFMealImport: View {
    @ObservedObject var model: RFAppModel
    @State private var found: [RFHealthModel.FoundMeal]?
    @State private var busy = false
    @State private var message = ""

    var body: some View {
        Form { Group {
            Section {
                Text("RED Fit liest Mahlzeiten, die andere Apps in Apple Health gespeichert haben, und legt sie in deinem Tagebuch ab. Die andere App bleibt unverändert.").font(.subheadline)
                Button(busy ? "Wird gesucht …" : "Mahlzeiten suchen") { search() }.disabled(busy).frame(minHeight: 44).accessibilityIdentifier("redfit-meal-search")
            } footer: { Text("Schalte zuerst in der anderen App das Schreiben in Apple Health ein. In MCI: Einstellungen, Apple Health.") }
            if let found {
                let apps = Dictionary(grouping: found, by: \.app).sorted { $0.key < $1.key }
                if apps.isEmpty {
                    Section { RFEmptyScene(title: "Nichts gefunden", symbol: "magnifyingglass", text: "Keine Mahlzeiten in Apple Health gefunden.", pose: .search) }
                }
                ForEach(apps, id: \.key) { app, meals in
                    Section(app) {
                        Text("\(meals.count) \(meals.count == 1 ? "Eintrag" : "Einträge"), \(day(meals.first)) bis \(day(meals.last))")
                        Button("Übernehmen") { take(meals, app) }.disabled(model.pending > 0).frame(minHeight: 44).accessibilityIdentifier("redfit-meal-take")
                    }
                }
            }
            if !message.isEmpty { Section { Text(message).accessibilityIdentifier("redfit-meal-result") } }
        }.listRowBackground(RFTheme.card) }
        .rfScreen().navigationTitle("Mahlzeiten übernehmen").navigationBarTitleDisplayMode(.inline)
    }
    private func day(_ m: RFHealthModel.FoundMeal?) -> String { m?.meal.start.formatted(.dateTime.day().month().year()) ?? "" }
    private func search() {
        busy = true; message = ""
        Task {
            defer { busy = false }
            do { found = try await RFHealthModel.shared.findMeals() }
            catch { message = "Apple Health liess sich gerade nicht lesen. Entsperre das iPhone und versuche es nochmals." }
        }
    }
    private func take(_ meals: [RFHealthModel.FoundMeal], _ app: String) {
        let entries: [[String: Any]] = meals.map { m in
            let name = (m.meal.name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return ["id": m.id, "date": RFDay.key(m.meal.start), "mealType": HealthDayCore.mealType(at: m.meal.start, calendar: .current),
                    "foodName": name.isEmpty ? "Mahlzeit aus \(app)" : String(name.prefix(100)), "grams": 1, "portion": true,
                    "kcal": m.meal.values[.kcal] ?? 0, "protein": m.meal.values[.protein] ?? 0, "carbs": m.meal.values[.carbs] ?? 0, "fat": m.meal.values[.fat] ?? 0]
        }
        Task {
            do {
                let added = ((try await model.request("addMeals", ["entries": entries]))["added"] as? NSNumber)?.intValue ?? 0
                message = added == 0 ? "Alles war schon da." : "\(added) \(added == 1 ? "Eintrag" : "Einträge") übernommen."
            } catch { model.error = error.localizedDescription }
        }
    }
}

extension RFAppModel {
    /// `-REDFitMealFile`: takes over Documents/redfit-meals.json (a list of meal entries put there over
    /// the cable). A day that already has other meals is left alone, a known ID adds nothing, and the
    /// file is deleted once every entry is stored. Prints day counts only, no values.
    func takeMealFileIfAsked() async {
        guard ProcessInfo.processInfo.arguments.contains("-REDFitMealFile") else { return }
        defer { print("RFMEALS end"); fflush(stdout) }
        let file = URL.documentsDirectory.appending(path: "redfit-meals.json")
        guard let raw = try? Data(contentsOf: file), let list = try? JSONSerialization.jsonObject(with: raw) as? [[String: Any]] else { print("RFMEALS no readable file"); return }
        func id(_ e: [String: Any]) -> String { e["id"] as? String ?? "" }
        let stored = { self.data.record("nutrition").records("entries") }
        let own = Set(list.map(id)), taken = Set(stored().filter { !own.contains($0.string("id")) }.map { $0.string("date") })
        let fresh = list.filter { !taken.contains($0["date"] as? String ?? "") }
        do {
            let added = (try await request("addMeals", ["entries": fresh]))["added"] as? NSNumber
            try? await Task.sleep(for: .seconds(2))
            let now = Dictionary(stored().map { ($0.string("id"), $0) }, uniquingKeysWith: { a, _ in a })
            let same = fresh.filter { e in ["kcal", "protein", "carbs", "fat"].allSatisfy { abs((now[id(e)]?.number($0) ?? -1) - ((e[$0] as? NSNumber)?.doubleValue ?? -2)) < 0.01 } }.count
            print("RFMEALS file=\(list.count) added=\(added?.intValue ?? 0) same=\(same) skipped=\(taken.intersection(list.compactMap { $0["date"] as? String }).sorted())")
            if same == fresh.count { try? FileManager.default.removeItem(at: file) }
        } catch { print("RFMEALS failed: \(error.localizedDescription)") }
    }
}

struct RFFoodEditor: View {
    @ObservedObject var model: RFAppModel
    /// The scanned number of a product the food list does not know.
    var code = ""
    var saved: ((RFStageFood) -> Void)?
    @Environment(\.dismiss) var dismiss
    @State private var name = ""
    @State private var kcal = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""
    @State private var barcode = ""
    var body: some View {
        NavigationStack {
            Form {
                Section("Lebensmittel") { TextField("Name", text: $name).accessibilityIdentifier("redfit-food-name"); TextField("Barcode (optional)", text: $barcode).keyboardType(.numberPad) }
                Section("Nährwerte pro 100 g") {
                    RFLabeledNumber(label: "Kalorien (kcal)", text: $kcal)
                    RFLabeledNumber(label: "Protein (g)", text: $protein)
                    RFLabeledNumber(label: "Kohlenhydrate (g)", text: $carbs)
                    RFLabeledNumber(label: "Fett (g)", text: $fat)
                }
            }.navigationTitle("Lebensmittel").navigationBarTitleDisplayMode(.inline).toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Speichern") { save() }.disabled(model.pending > 0 || name.trimmingCharacters(in: .whitespaces).isEmpty) }
            }
        }.onAppear { if barcode.isEmpty { barcode = code } }
    }
    private func save() {
        guard let k = RFNumber(kcal), let p = RFNumber(protein), let c = RFNumber(carbs), let f = RFNumber(fat) else { model.error = "Bitte alle Nährwerte als Zahlen eingeben."; return }
        model.perform("food", ["food": ["id": UUID().uuidString, "name": name, "kcal100": k, "protein100": p, "carbs100": c, "fat100": f, "barcode": barcode]]) { dismiss(); saved?(RFStageFood(name: name.trimmingCharacters(in: .whitespaces), kcal: k, protein: p, carbs: c, fat: f, code: FoodCore.productNumber(barcode), grams: RFFoodPhoto.portion(name))) }
    }
}

struct RFMealEditor: View {
    @ObservedObject var model: RFAppModel
    var date: Date
    let planned: Bool
    /// The meal chosen on Home; nil starts with breakfast as before.
    var meal: String?
    @Environment(\.dismiss) var dismiss
    @State private var foodId = ""
    @State private var grams = "100"
    @State private var mealType = "Frühstück"
    @State private var cooked = false
    @State private var yieldFactor = "3"
    @State private var selectedDate = Date()
    @State private var newFood = false
    @State private var entryId = UUID().uuidString
    private var foods: [RFRecord] { model.data.record("nutrition").records("foods") }
    private var food: RFRecord { foods.first { $0.id == foodId } ?? RFRecord() }
    private var factor: Double { (RFNumber(grams) ?? 0) / (cooked ? max(0.1, RFNumber(yieldFactor) ?? 1) : 1) / 100 }
    var body: some View {
        NavigationStack {
            Form {
                Section("Mahlzeit") {
                    DatePicker("Tag", selection: $selectedDate, displayedComponents: .date)
                    Picker("Mahlzeit", selection: $mealType) { ForEach(["Frühstück", "Mittagessen", "Abendessen", "Snack"], id: \.self) { Text($0) } }
                    Picker("Lebensmittel", selection: $foodId) { Text("Bitte wählen").tag(""); ForEach(foods) { Text($0.string("name")).tag($0.id) } }
                    Button("Neues Lebensmittel") { newFood = true }
                    RFLabeledNumber(label: "Abgewogene Menge (g)", text: $grams)
                }
                Section {
                    Toggle("Gekocht abgewogen", isOn: $cooked)
                    if cooked { RFLabeledNumber(label: "Gekochtes / rohes Gewicht", text: $yieldFactor); Text("Zum Beispiel 300 g gekocht aus 100 g roh: Faktor 3. Die Nährwerte werden aus der Rohmenge berechnet.").font(.footnote).foregroundStyle(.secondary) }
                }
                if !foodId.isEmpty { Section("Berechnete Nährwerte") { RFMacroSummary(totals: RFRecord(["kcal": food.number("kcal100") * factor, "protein": food.number("protein100") * factor, "carbs": food.number("carbs100") * factor, "fat": food.number("fat100") * factor]), goal: RFRecord()) } }
            }.navigationTitle(planned ? "Mahlzeit planen" : "Mahlzeit erfassen").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button(planned ? "Planen" : "Speichern") {
                        guard let grams = RFNumber(grams), let yield = cooked ? RFNumber(yieldFactor) : 1 else { model.error = "Bitte gültige Mengen eingeben."; return }
                        model.perform(planned ? "planMeal" : "meal", ["id": entryId, "foodId": foodId, "grams": grams, "yieldFactor": yield, "cooked": cooked, "mealType": mealType, "date": RFDay.key(selectedDate)]) { dismiss() }
                    }.disabled(foodId.isEmpty || model.pending > 0) }
                }.sheet(isPresented: $newFood) { RFFoodEditor(model: model) }
        }.onAppear { selectedDate = date; if let meal { mealType = meal } }
    }
}

private struct RFRecipeEditor: View {
    @ObservedObject var model: RFAppModel
    @Environment(\.dismiss) var dismiss
    @State private var name = ""
    @State private var servings = "2"
    @State private var yield = ""
    @State private var foodId = ""
    @State private var grams = "100"
    @State private var ingredients: [RFRecord] = []
    @State private var recipeId = UUID().uuidString
    private var foods: [RFRecord] { model.data.record("nutrition").records("foods") }
    var body: some View {
        NavigationStack {
            Form {
                Section("Rezept") { TextField("Name", text: $name); RFLabeledNumber(label: "Portionen", text: $servings); RFLabeledNumber(label: "Fertiges Gesamtgewicht (g)", text: $yield) }
                Section("Zutaten") {
                    ForEach(Array(ingredients.enumerated()), id: \.offset) { _, row in LabeledContent(row.string("name"), value: row.number("grams").formatted() + " g") }.onDelete { ingredients.remove(atOffsets: $0) }
                    Picker("Lebensmittel", selection: $foodId) { Text("Bitte wählen").tag(""); ForEach(foods) { Text($0.string("name")).tag($0.id) } }
                    RFLabeledNumber(label: "Rohe Zutatenmenge (g)", text: $grams)
                    Button("Zutat hinzufügen", systemImage: "plus") {
                        guard let grams = RFNumber(grams), grams > 0, let food = foods.first(where: { $0.id == foodId }) else { model.error = "Bitte eine Zutat und Menge wählen."; return }
                        ingredients.append(RFRecord(["id": UUID().uuidString, "foodId": food.id, "name": food.string("name"), "grams": grams]))
                    }.disabled(foodId.isEmpty)
                }
                Section { Text("Die Zutaten und ihre Nährwerte werden im Rezept gespeichert. Spätere Änderungen an Lebensmitteln verändern bereits erfasste Mahlzeiten nicht.").font(.footnote).foregroundStyle(.secondary) }
            }.navigationTitle("Neues Rezept").navigationBarTitleDisplayMode(.inline).toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Speichern") {
                    guard let servings = RFNumber(servings), let yield = RFNumber(yield) else { model.error = "Bitte Portionen und Gesamtgewicht eingeben."; return }
                    model.perform("recipe", ["id": recipeId, "name": name, "servings": servings, "yieldGrams": yield, "ingredients": ingredients.map { ["foodId": $0.string("foodId"), "grams": $0.number("grams")] }]) { dismiss() }
                }.disabled(name.isEmpty || ingredients.isEmpty || model.pending > 0) }
            }
        }
    }
}

private struct RFMealPlanView: View {
    @ObservedObject var model: RFAppModel
    @State private var from = Date()
    @State private var planning = false
    private var week: [RFRecord] {
        let end = Calendar.current.date(byAdding: .day, value: 7, to: from) ?? from
        return model.data.record("nutrition").records("plans").filter { $0.string("date") >= RFDay.key(from) && $0.string("date") < RFDay.key(end) }
    }
    var body: some View {
        List { Group {
            Section { DatePicker("Woche ab", selection: $from, displayedComponents: .date); Button("Mahlzeit planen", systemImage: "plus") { planning = true }; NavigationLink("Einkaufsliste") { RFShoppingView(model: model, initialDate: from) } }
            // Seven empty days say nothing: one picture for a week without a plan.
            if RFLook.current != .classic && (week.isEmpty || RFEmptyScene.forced) { RFEmptyScene(title: "Noch nichts geplant", symbol: "calendar", text: "Plane Mahlzeiten für diese Woche. Die Einkaufsliste entsteht daraus von selbst.", pose: .mealplan) }
            else { ForEach(0..<7, id: \.self) { offset in
                let day = Calendar.current.date(byAdding: .day, value: offset, to: from) ?? from
                let plans = model.data.record("nutrition").records("plans").filter { $0.string("date") == RFDay.key(day) }
                Section(day.formatted(.dateTime.weekday(.wide).day().month(.abbreviated))) {
                    if plans.isEmpty { Text("Noch nichts geplant").foregroundStyle(.secondary) }
                    ForEach(plans) { plan in
                        HStack {
                            VStack(alignment: .leading, spacing: 5) { Text(plan.string("foodName")); Text(plan.string("mealType") + " · " + plan.number("grams").formatted() + " g").font(.caption).foregroundStyle(.secondary) }
                            Spacer()
                            if plan.string("status") == "done" { Image(systemName: "checkmark.circle.fill").foregroundStyle(.green).accessibilityLabel("Als gegessen erfasst") }
                            else { Button("Gegessen", systemImage: "checkmark.circle") { model.perform("completePlan", ["planId": plan.id, "entryId": "planned-" + plan.id]) }.labelStyle(.iconOnly).buttonStyle(.borderless).frame(width: 44, height: 44).disabled(model.pending > 0) }
                        }
                    }
                }
            } }
        }.listRowBackground(RFTheme.card) }.rfScreen().navigationTitle("Essensplan").sheet(isPresented: $planning) { RFMealEditor(model: model, date: from, planned: true) }
    }
}

private struct RFShoppingView: View {
    @ObservedObject var model: RFAppModel
    var initialDate = Date()
    @State private var from = Date()
    private var rows: [RFRecord] {
        let end = Calendar.current.date(byAdding: .day, value: 7, to: from) ?? from
        let plans = model.data.record("nutrition").records("plans").filter { $0.string("date") >= RFDay.key(from) && $0.string("date") < RFDay.key(end) && $0.string("status") != "done" }
        var grouped: [String: (String, Double)] = [:]
        for plan in plans { for ingredient in plan.records("ingredients") { let key = ingredient.string("foodName").lowercased(); let current = grouped[key]; grouped[key] = (current?.0 ?? ingredient.string("foodName"), (current?.1 ?? 0) + ingredient.number("grams")) } }
        return grouped.sorted { $0.key < $1.key }.map { RFRecord(["id": $0.key, "name": $0.value.0, "grams": $0.value.1]) }
    }
    var body: some View {
        List { Group {
            Section { DatePicker("Woche ab", selection: $from, displayedComponents: .date) }
            Section("Aus offenen Mahlzeiten") {
                ForEach(rows) { row in
                    let checked = model.data.record("extras").records("shopping").first { $0.id == row.id && $0.string("date") == RFDay.key(from) }?.bool("checked") ?? false
                    Button { model.perform("shopping", ["id": row.id, "date": RFDay.key(from), "checked": !checked]) } label: {
                        HStack { Image(systemName: checked ? "checkmark.circle.fill" : "circle"); Text(row.string("name")).strikethrough(checked).foregroundStyle(.primary); Spacer(); Text(row.number("grams").formatted(.number.precision(.fractionLength(0...1))) + " g").font(.subheadline).foregroundStyle(.secondary) }.frame(minHeight: 44)
                    }.accessibilityValue(checked ? "Eingekauft" : "Offen")
                }
                if rows.isEmpty { RFEmptyScene(title: "Deine Einkaufsliste ist leer", symbol: "basket", text: "Plane Mahlzeiten für diese Woche. Die benötigten Zutaten erscheinen automatisch hier.", pose: .food) }
            }
        }.listRowBackground(RFTheme.card) }.rfScreen().navigationTitle("Einkaufsliste").onAppear { from = initialDate }
    }
}

struct RFGoalsView: View {
    @ObservedObject var model: RFAppModel
    @State private var kcal = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""
    @State private var water = ""
    @State private var message = ""
    var body: some View {
        Form { Group {
            RFSceneHeader(pose: .goal, height: 260)
            Section("Tägliche Ziele ab heute") {
                RFLabeledNumber(label: "Kalorien (kcal)", text: $kcal)
                RFLabeledNumber(label: "Protein (g)", text: $protein)
                RFLabeledNumber(label: "Kohlenhydrate (g)", text: $carbs)
                RFLabeledNumber(label: "Fett (g)", text: $fat)
                RFLabeledNumber(label: "Wasser (ml)", text: $water)
                Button("Ziele speichern") {
                    guard let k = RFNumber(kcal), let p = RFNumber(protein), let c = RFNumber(carbs), let f = RFNumber(fat), let w = RFNumber(water) else { model.error = "Bitte alle Ziele eingeben. 0 bedeutet kein Ziel."; return }
                    model.perform("goals", ["id": UUID().uuidString, "date": model.data.string("date"), "kcal": k, "protein": p, "carbs": c, "fat": f, "water": w]) { message = "Ziele gespeichert." }
                }.disabled(model.pending > 0)
            }
            if !message.isEmpty { Text(message).foregroundStyle(.secondary) }
            Section { Text("Die App gibt keine Werte vor. Trage deine eigenen Ziele ein; bisherige Einträge bleiben unverändert.").font(.footnote).foregroundStyle(.secondary) }
        }.listRowBackground(RFTheme.card) }.rfScreen().navigationTitle("Ernährungsziele").onAppear { let goal = model.data.record("goal"); kcal = String(Int(goal.number("kcal"))); protein = String(Int(goal.number("protein"))); carbs = String(Int(goal.number("carbs"))); fat = String(Int(goal.number("fat"))); water = String(Int(goal.number("water"))) }
    }
}

private func RFNumber(_ text: String) -> Double? {
    guard let number = Double(text.replacingOccurrences(of: ",", with: ".")), number.isFinite else { return nil }
    return number
}
private struct RFLabeledNumber: View {
    let label: String
    @Binding var text: String
    var body: some View { HStack { Text(label); Spacer(); TextField("0", text: $text).multilineTextAlignment(.trailing).keyboardType(.decimalPad).frame(minWidth: 70, maxWidth: 120).accessibilityLabel(label) } }
}
