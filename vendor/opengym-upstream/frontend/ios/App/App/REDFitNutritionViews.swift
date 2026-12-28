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
                        HStack {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(meal.string("foodName"))
                                Text(meal.bool("portion") ? "1 Portion" : meal.number("grams").formatted(.number.precision(.fractionLength(0...1))) + " g").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer(); Text("\(Int(meal.number("kcal").rounded())) kcal").font(.subheadline).monospacedDigit()
                        }
                        .padding(.leading, 44)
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
                        Label(food.string("name"), systemImage: food.raw["recipe"] is [String: Any] ? "book.closed" : "carrot")
                        Spacer(); Text("\(Int(food.number("kcal100").rounded())) / 100 g").font(.caption).foregroundStyle(.secondary)
                    }
                }
                if model.data.record("nutrition").records("foods").isEmpty { Text("Lege ein Lebensmittel mit den Nährwerten seiner Verpackung an.").foregroundStyle(.secondary) }
            }
        }.listRowBackground(RFTheme.card) }.rfScreen().navigationTitle("Ernährung").accessibilityIdentifier("redfit-native-nutrition")
            .sheet(item: $addMeal) { RFMealEditor(model: model, date: day, planned: false, meal: $0.id) }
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
    @State private var spanDays = HealthDayCore.Span.year.rawValue
    private var span: HealthDayCore.Span { HealthDayCore.Span(rawValue: spanDays) ?? .year }
    private static let kinds: [(title: String, key: String, unit: String, color: Color)] = [
        ("Kalorien", "kcal", "kcal", RFTheme.accent), ("Protein", "protein", "g", .blue), ("Kohlenhydrate", "carbs", "g", .orange), ("Fett", "fat", "g", .purple)]

    private func perDay(_ key: String) -> [Date: Double] {
        var out: [Date: Double] = [:]
        for e in model.data.record("nutrition").records("entries") {
            if let d = RFDates.date(e.string("date")) { out[Calendar.current.startOfDay(for: d), default: 0] += e.number(key) }
        }
        return out
    }
    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                Picker("Zeitraum", selection: $spanDays) { Text("2 Wochen").tag(14); Text("30 Tage").tag(30); Text("90 Tage").tag(90); Text("1 Jahr").tag(365) }.pickerStyle(.segmented)
                ForEach(Self.kinds, id: \.key) { kind in card(kind.title, kind.key, kind.unit, kind.color) }
            }
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 32)
        }
        .scrollIndicators(.hidden).background(RFTheme.background.ignoresSafeArea())
        .navigationTitle("Verlauf").navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("redfit-nutrition-history-page")
    }
    private func card(_ title: String, _ key: String, _ unit: String, _ color: Color) -> some View {
        let cal = Calendar.current, now = Date(), all = perDay(key)
        let first = HealthDayCore.days(span.rawValue, until: now, calendar: cal).first ?? now
        let days = all.filter { $0.key >= first && $0.key <= now }, points = HealthDayCore.averages(all, span: span, until: now, calendar: cal)
        let goal = model.data.record("goal").number(key)
        let start = cal.dateInterval(of: span.unit, for: first)?.start ?? first, end = cal.dateInterval(of: span.unit, for: now)?.end ?? now
        return RFCard(title: title, systemImage: key == "kcal" ? "flame.fill" : "circle.hexagongrid.fill") {
            if days.isEmpty { Text("Keine Einträge in diesem Zeitraum.").font(.subheadline).foregroundStyle(.secondary) }
            else {
                Text("Im Schnitt \(RFHealthText.whole(days.values.reduce(0, +) / Double(days.count))) \(unit) · \(days.count) \(days.count == 1 ? "Tag" : "Tage") erfasst").font(.subheadline).foregroundStyle(.secondary)
                Chart {
                    ForEach(points, id: \.date) { p in
                        BarMark(x: .value("Tag", p.date, unit: span.unit), y: .value(title, p.value), width: .ratio(0.62)).foregroundStyle(color.gradient).cornerRadius(4)
                    }
                    if goal > 0 {
                        RuleMark(y: .value("Ziel", goal)).foregroundStyle(.secondary).lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                            .annotation(position: .top, alignment: .leading) { Text("Ziel").font(.caption2).foregroundStyle(.secondary) }
                    }
                }
                .chartXScale(domain: start...end)
                .chartXAxis {
                    AxisMarks(values: span == .year ? .stride(by: .month, count: 2) : .stride(by: .day, count: [14: 4, 30: 7][span.rawValue] ?? 21)) { _ in
                        AxisValueLabel(format: span == .year ? .dateTime.month(.abbreviated) : .dateTime.day().month(.abbreviated))
                    }
                }
                .frame(height: 160).modifier(RFChartReveal(bars: true)).id(spanDays)
                .accessibilityLabel("\(title) im Verlauf")
            }
        }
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
                    Section { Text("Keine Mahlzeiten in Apple Health gefunden.").foregroundStyle(.secondary) }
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

private struct RFFoodEditor: View {
    @ObservedObject var model: RFAppModel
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
        }
    }
    private func save() {
        guard let k = RFNumber(kcal), let p = RFNumber(protein), let c = RFNumber(carbs), let f = RFNumber(fat) else { model.error = "Bitte alle Nährwerte als Zahlen eingeben."; return }
        model.perform("food", ["food": ["id": UUID().uuidString, "name": name, "kcal100": k, "protein100": p, "carbs100": c, "fat100": f, "barcode": barcode]]) { dismiss() }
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
    var body: some View {
        List { Group {
            Section { DatePicker("Woche ab", selection: $from, displayedComponents: .date); Button("Mahlzeit planen", systemImage: "plus") { planning = true }; NavigationLink("Einkaufsliste") { RFShoppingView(model: model, initialDate: from) } }
            ForEach(0..<7, id: \.self) { offset in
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
            }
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
                if rows.isEmpty { ContentUnavailableView("Deine Einkaufsliste ist leer", systemImage: "basket", description: Text("Plane Mahlzeiten für diese Woche. Die benötigten Zutaten erscheinen automatisch hier.")) }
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
        Form {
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
        }.rfScreen().navigationTitle("Ernährungsziele").onAppear { let goal = model.data.record("goal"); kcal = String(Int(goal.number("kcal"))); protein = String(Int(goal.number("protein"))); carbs = String(Int(goal.number("carbs"))); fat = String(Int(goal.number("fat"))); water = String(Int(goal.number("water"))) }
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
