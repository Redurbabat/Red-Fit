import AVFoundation
import SwiftUI
import VisionKit

/// One food on the plate or beside it.
struct RFPlated: Identifiable, Equatable {
    let id = UUID().uuidString
    var food: RFStageFood
    var grams: Double
    func part(_ per100: Double) -> Double { per100 * grams / 100 }
}

/// Logging a meal by its plate: tap foods, they land on the plate, the ring shows what the meal does to the day.
struct RFFoodStage: View {
    @ObservedObject var model: RFAppModel
    let date: Date
    @State var meal: String
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var type
    @State private var foods: [RFStageFood] = []
    @State private var past: [[FoodCore.Eaten]] = []
    @State private var plate: [RFPlated] = []
    /// The page of earlier meals is behind us; without earlier meals it never shows.
    @State private var started = false
    @State private var single = false
    @State private var finding = false
    @State private var query = ""
    @State private var results: [RFStageFood] = []
    @State private var searched = ""
    @FocusState private var searching: Bool
    @State private var sheet: Page?
    /// What a closed page brought back. A note shown while the page still slides away would be lost.
    @State private var scan: (code: String, photo: UIImage?)?
    @State private var shot: (image: UIImage, name: String)?
    @State private var camera: String?
    @State private var notice: Notice?
    @State private var photos = 0
    private enum Page: Identifiable { case scan, form, create(String), camera(String), item(String)
        var id: String { switch self { case .scan: "scan"; case .form: "form"; case .create: "create"; case .camera: "camera"; case .item(let id): id } }
    }
    private enum Notice { case hint(String), unknown(String) }
    private static let meals = ["Frühstück", "Mittagessen", "Abendessen", "Snack"]
    private static let morning = ["Haferflocken", "Joghurt, nature", "Hühnerei, ganz, festgekocht", "Brot (Durchschnitt)", "Banane, roh", "Apfel, roh", "Kaffee, schwarz, ungezuckert", "Orangensaft", "Vollmilch, pasteurisiert", "Emmentaler, vollfett", "Erdbeere, roh"]
    private static let warm = ["Poulet, Brust, Schnitzel oder Geschnetzeltes, gebraten (ohne Zusatz von Fett und Salz)", "Reis poliert, gekocht in Salzwasser (unjodiert)", "Broccoli, gedämpft (ohne Zugabe von Salz)", "Kartoffel, geschält, gedämpft (ohne Zugabe von Salz)", "Lachs, Zucht, Filet, gedämpft (ohne Zusatz von Fett und Salz)", "Teigwaren ohne Ei, gekocht im Salzwasser (unjodiert)", "Tomate, roh", "Avocado, roh", "Karotte, roh", "Trinkwasser (Mittelwert Schweiz)"]

    private var own: [RFRecord] { model.data.record("nutrition").records("foods") }
    private var goal: RFRecord { model.data.record("goal") }
    private func sum(_ key: KeyPath<RFStageFood, Double>) -> Double { plate.reduce(0) { $0 + $1.part($1.food[keyPath: key]) } }
    /// Eaten on this day before the meal on the plate.
    private func before(_ key: String) -> Double {
        let day = RFDay.key(date)
        return model.data.record("nutrition").records("entries").filter { $0.string("date") == day }.reduce(0) { $0 + $1.number(key) }
    }
    private var motion: Animation { reduceMotion ? .easeOut(duration: 0.2) : RFMotion.spring }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                ScrollView {
                    VStack(spacing: 14) {
                        if finding { finder; list }
                        else if started { switcher; if single { items } else { table(geo.size) } }
                        else { earlier(geo.size.width) }
                    }
                    .padding(.top, 6).padding(.bottom, 16)
                }
                .scrollBounceBehavior(.basedOnSize).scrollDismissesKeyboard(.interactively)
            }
            .background(RFTheme.background.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) { if started && !finding && !plate.isEmpty { logBar } }
            .navigationTitle(meal).navigationBarTitleDisplayMode(.inline)
            .toolbarTitleMenu { Picker("Mahlzeit", selection: $meal) { ForEach(Self.meals, id: \.self) { Text($0) } } }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Schliessen", systemImage: "xmark") { dismiss() }.accessibilityIdentifier("redfit-stage-close") }
                ToolbarItem(placement: .primaryAction) { Menu("Mehr", systemImage: "ellipsis") {
                    if !plate.isEmpty { Button("Teller leeren", systemImage: "circle.dashed") { withAnimation(motion) { plate = [] } } }
                    Button("Selbst eintragen", systemImage: "square.and.pencil") { sheet = .create("") }
                    Button("Als Formular", systemImage: "list.bullet.rectangle") { sheet = .form }.accessibilityIdentifier("redfit-stage-form")
                } }
            }
        }
        .tint(RFTheme.accent)
        .interactiveDismissDisabled(!plate.isEmpty)
        .task(id: meal) { await fill() }
        .task(id: query) {
            guard !FoodCore.words(query).isEmpty else { results = []; searched = ""; return }
            try? await Task.sleep(for: .milliseconds(120)); if Task.isCancelled { return }
            let words = FoodCore.words(RFFoodPhoto.fold(query))
            let mine = own.map(RFStageFood.own).filter { f in let name = FoodCore.words(RFFoodPhoto.fold(f.name)); return words.allSatisfy { w in name.contains { $0.hasPrefix(w) } } }
            let found = await RFFoodLibrary.shared.search(query); if Task.isCancelled { return }
            var seen = Set<String>(); results = (mine + found).filter { seen.insert($0.id).inserted }; searched = query
        }
        .sheet(item: $sheet, onDismiss: returned) { page in
            switch page {
            case .scan: RFFoodScanner { code, photo in scan = (code, photo); sheet = nil }
            case .form: RFMealEditor(model: model, date: date, planned: false, meal: meal)
            case .create(let code): RFFoodEditor(model: model, code: code) { choose($0) }
            case .camera(let name): RFCamera { image in if let image { shot = (image, name) }; sheet = nil }.ignoresSafeArea()
            case .item(let id): if let at = plate.firstIndex(where: { $0.id == id }) {
                RFPlatedDetail(item: plate[at], version: photos) { grams in
                    if let now = plate.firstIndex(where: { $0.id == id }) { withAnimation(motion) { if let grams { plate[now].grams = grams } else { plate.remove(at: now) } } }
                } photo: { take in
                    if take { camera = plate.first { $0.id == id }?.food.name; sheet = nil } else { photos += 1 }
                }
            }
            }
        }
        // One alert for both: of two on the same view only the last one ever shows.
        .alert(title, isPresented: .init(get: { notice != nil }, set: { if !$0 { notice = nil } }), presenting: notice) { notice in
            switch notice {
            case .hint: Button("OK") {}
            case .unknown(let code):
                Button("Selbst eintragen") { sheet = .create(code) }
                Button("Abbrechen", role: .cancel) {}
            }
        } message: { notice in
            switch notice {
            case .hint(let text): Text(text)
            case .unknown: Text("Trage die Nährwerte von der Packung einmal ein. Beim nächsten Scannen ist es da.")
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: plate.reduce(0) { $0 + $1.grams })
        .sensoryFeedback(.selection, trigger: single)
    }
    private var title: String { if case .unknown = notice { "Dieses Produkt kenne ich noch nicht" } else { "Hinweis" } }

    // MARK: Earlier meals
    private func earlier(_ width: CGFloat) -> some View {
        VStack(spacing: 12) {
            Text("Schon einmal gegessen?").font(.title2.weight(.bold)).frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 2)
            ForEach(Array(past.enumerated()), id: \.offset) { index, eaten in
                let served = eaten.map { RFPlated(food: .eaten($0), grams: $0.grams) }
                Button { withAnimation(motion) { plate = Self.merged(served); started = true } } label: {
                    let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(spacing: 14))
                    layout {
                        RFPlateView(items: Self.merged(served), width: min(170, width * 0.42), version: photos)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(when(eaten.first?.date ?? "")).font(.headline)
                            Text(Self.merged(served).map(\.food.short).joined(separator: ", ")).font(.subheadline).foregroundStyle(.secondary).lineLimit(type.isAccessibilitySize ? nil : 2)
                            Text("\(Int(eaten.reduce(0) { $0 + $1.kcal }.rounded())) kcal").font(.title3.weight(.bold)).monospacedDigit().foregroundStyle(RFTheme.accent)
                        }.multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .padding(12).frame(maxWidth: .infinity, alignment: .leading).background(RFTheme.card, in: .rect(cornerRadius: RFTheme.radius)).contentShape(.rect)
                }
                .buttonStyle(RFPressStyle()).accessibilityElement(children: .combine).accessibilityHint("Auf den Teller legen").accessibilityIdentifier("redfit-stage-past-\(index)")
            }
            Button { withAnimation(motion) { started = true } } label: { Label("Neuer Teller", systemImage: "plus") }
                .buttonStyle(RFMainButtonStyle()).padding(.top, 6).accessibilityIdentifier("redfit-stage-empty")
            HStack(spacing: 12) { searchButton; scanButton }
        }.padding(.horizontal, 20)
    }
    private func when(_ key: String) -> String {
        guard let day = RFDates.date(key) else { return "Wie zuletzt" }
        let ago = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: day), to: Calendar.current.startOfDay(for: .now)).day ?? 0
        if ago <= 1 { return ago == 1 ? "Wie gestern" : "Wie heute" }
        return ago < 7 ? "Wie am " + day.formatted(.dateTime.weekday(.wide).locale(Locale(identifier: "de_CH"))) : "Wie am " + day.formatted(.dateTime.day().month(.wide).locale(Locale(identifier: "de_CH")))
    }
    /// The same food twice in one meal is one bigger portion.
    private static func merged(_ items: [RFPlated]) -> [RFPlated] {
        items.reduce(into: []) { out, item in
            if let at = out.firstIndex(where: { $0.food.id == item.food.id }) { out[at].grams += item.grams } else { out.append(item) }
        }
    }

    // MARK: Search and scan
    private var searchButton: some View {
        Button { withAnimation(motion) { finding = true }; Task { try? await Task.sleep(for: .milliseconds(80)); searching = true } } label: {
            HStack(spacing: 8) { Image(systemName: "magnifyingglass"); Text("Lebensmittel suchen").lineLimit(1).minimumScaleFactor(0.8); Spacer(minLength: 0) }
                .foregroundStyle(.secondary).padding(.horizontal, 16).frame(minHeight: 50).contentShape(.capsule)
        }.buttonStyle(.plain).glassEffect(.regular.interactive(), in: .capsule).accessibilityIdentifier("redfit-stage-find")
    }
    private var scanButton: some View {
        Button { searching = false; sheet = .scan } label: { Image(systemName: "barcode.viewfinder").font(.title2).frame(width: 50, height: 50).contentShape(.circle) }
            .buttonStyle(.plain).foregroundStyle(RFTheme.accent).glassEffect(.regular.interactive(), in: .circle)
            .accessibilityLabel("Barcode oder QR-Code scannen").accessibilityIdentifier("redfit-stage-scan")
    }
    private var finder: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Lebensmittel suchen", text: $query).focused($searching).submitLabel(.search).autocorrectionDisabled().accessibilityIdentifier("redfit-stage-search")
                Button { stopFinding() } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary).frame(width: 44, height: 44).contentShape(.rect) }.accessibilityLabel("Suche schliessen").accessibilityIdentifier("redfit-stage-find-close")
            }
            .padding(.leading, 16).frame(minHeight: 50).glassEffect(.regular.interactive(), in: .capsule)
            scanButton
        }.padding(.horizontal, 20)
    }
    private func stopFinding() { searching = false; query = ""; withAnimation(motion) { finding = false } }
    private var list: some View {
        let empty = FoodCore.words(query).isEmpty
        return LazyVStack(spacing: 0) {
            ForEach(empty ? foods : results) { f in
                Button { choose(f) } label: {
                    HStack(spacing: 14) {
                        RFFoodPicture(name: f.name, version: photos).frame(width: 54, height: 54)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(f.name).foregroundStyle(.primary).lineLimit(3)
                            Text((f.detail.isEmpty ? "" : f.detail + " · ") + "\(Int(f.kcal.rounded())) kcal pro 100 g").font(.footnote).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .multilineTextAlignment(.leading).padding(.vertical, 8).frame(minHeight: 60).contentShape(.rect)
                }
                .buttonStyle(RFPressStyle()).accessibilityIdentifier("redfit-stage-result")
                Divider().padding(.leading, 68)
            }
            if !empty && results.isEmpty && searched == query {
                VStack(spacing: 12) {
                    if RFLook.current != .classic { RFGorillaPicture(pose: .search, height: 250) }
                    Text("Nichts gefunden").font(.headline)
                    Text("Scanne die Packung oder trage es selbst ein.").font(.subheadline).foregroundStyle(.secondary)
                    Button("Selbst eintragen") { sheet = .create("") }.buttonStyle(.glass)
                }.padding(.top, 20)
            }
        }.padding(.horizontal, 20)
    }

    // MARK: Plate
    @Namespace private var pill
    private var switcher: some View {
        HStack(spacing: 4) {
            ForEach([false, true], id: \.self) { one in
                Button { withAnimation(reduceMotion ? nil : RFMotion.snappy) { single = one } } label: {
                    Text(one ? "Einzeln" : "Mahlzeit").font(.subheadline.weight(.semibold)).foregroundStyle(single == one ? RFTheme.onAccent : .primary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background { if single == one { Capsule().fill(RFTheme.accent).matchedGeometryEffect(id: "pill", in: pill) } }.contentShape(.capsule)
                }.buttonStyle(.plain).accessibilityAddTraits(single == one ? .isSelected : []).accessibilityIdentifier(one ? "redfit-stage-items" : "redfit-stage-meal")
            }
        }.padding(3).background(RFTheme.card, in: .capsule).padding(.horizontal, 20)
    }
    private func table(_ size: CGSize) -> some View {
        let kcal = sum(\.kcal), had = before("kcal"), top = goal.number("kcal")
        return VStack(spacing: 14) {
            RFPlateView(items: plate, width: min(size.width - 28, 430), version: photos, ring: top > 0 ? (had / top, kcal / top) : nil) { sheet = .item($0.id) }
            if plate.isEmpty {
                VStack(spacing: 4) {
                    Text("Dein Teller ist leer").font(.title2.weight(.bold))
                    Text("Tippe unten an, was du isst oder trinkst.").font(.subheadline).foregroundStyle(.secondary)
                }.multilineTextAlignment(.center).padding(.horizontal, 20)
            } else {
                VStack(spacing: 2) {
                    Text("\(Int(kcal.rounded())) kcal").font(.system(.largeTitle, design: .rounded).weight(.bold)).foregroundStyle(RFTheme.accent).contentTransition(.numericText()).accessibilityIdentifier("redfit-stage-kcal")
                    if top > 0 {
                        let left = Int((top - had - kcal).rounded())
                        Text(left >= 0 ? "Danach noch \(left) kcal für diesen Tag" : "\(-left) kcal über dem Tagesziel").font(.subheadline).foregroundStyle(.secondary).contentTransition(.numericText())
                    }
                }.monospacedDigit().multilineTextAlignment(.center).animation(reduceMotion ? nil : .snappy, value: kcal)
                RFPlateMacros(values: [sum(\.protein), sum(\.carbs), sum(\.fat)], before: [before("protein"), before("carbs"), before("fat")], goals: [goal.number("protein"), goal.number("carbs"), goal.number("fat")]).padding(.horizontal, 20)
            }
            HStack(spacing: 12) { searchButton; scanButton }.padding(.horizontal, 20)
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: 6) { ForEach(foods) { tile($0) } }.padding(.horizontal, 16)
            }.scrollIndicators(.hidden)
        }
    }
    private func tile(_ f: RFStageFood) -> some View {
        let on = plate.first { $0.food.id == f.id }
        return Button { add(f) } label: {
            VStack(spacing: 4) {
                RFFoodPicture(name: f.name, version: photos).frame(width: 66, height: 58)
                Text(f.short).font(.footnote).foregroundStyle(.primary).lineLimit(2).multilineTextAlignment(.center)
            }
            .frame(width: type.isAccessibilitySize ? 150 : 90).padding(.top, 8).contentShape(.rect)
            .overlay(alignment: .topTrailing) {
                if let on {
                    let count = RFFoodPhoto.info(f.name)?.single == true ? Int((on.grams / max(1, RFFoodPhoto.info(f.name)?.each ?? 1)).rounded()) : 0
                    Group { if count > 0 { Text("\(count)") } else { Image(systemName: "checkmark") } }
                        .font(.footnote.weight(.bold)).foregroundStyle(RFTheme.onAccent).frame(minWidth: 24, minHeight: 24).background(RFTheme.accent, in: .capsule).transition(.scale.combined(with: .opacity))
                }
            }
        }
        .buttonStyle(RFPressStyle()).accessibilityLabel(f.name).accessibilityValue(on.map { RFFoodPhoto.amount(f.name, $0.grams) } ?? "").accessibilityHint("Auf den Teller legen").accessibilityIdentifier("redfit-stage-tile")
    }
    private var items: some View {
        VStack(spacing: 0) {
            ForEach(plate) { item in
                Button { sheet = .item(item.id) } label: { row(item) }.buttonStyle(RFPressStyle()).accessibilityElement(children: .combine).accessibilityHint("Menge ändern").accessibilityIdentifier("redfit-stage-item")
                Divider().padding(.leading, 78)
            }
            if plate.isEmpty { Text("Noch nichts auf dem Teller").font(.headline).padding(.top, 60) }
            else {
                HStack { Text("Zusammen"); Spacer(); Text("\(Int(sum(\.kcal).rounded())) kcal").foregroundStyle(RFTheme.accent).monospacedDigit() }.font(.title3.weight(.bold)).padding(.vertical, 18)
                RFPlateMacros(values: [sum(\.protein), sum(\.carbs), sum(\.fat)], before: [before("protein"), before("carbs"), before("fat")], goals: [goal.number("protein"), goal.number("carbs"), goal.number("fat")])
            }
            HStack(spacing: 12) { searchButton; scanButton }.padding(.top, 20)
        }.padding(.horizontal, 20)
    }
    private func row(_ item: RFPlated) -> some View {
        let f = item.food
        return HStack(spacing: 14) {
            RFFoodPicture(name: f.name, version: photos).frame(width: 64, height: 58)
            VStack(alignment: .leading, spacing: 4) {
                let head = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 10))
                head {
                    Text(f.name).font(.headline).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
                    Text("\(Int(item.part(f.kcal).rounded())) kcal").font(.headline).monospacedDigit().foregroundStyle(RFTheme.accent).layoutPriority(1)
                }
                Text(RFFoodPhoto.amount(f.name, item.grams)).font(.subheadline).foregroundStyle(.secondary)
                let parts = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(spacing: 12))
                parts {
                    dot("Protein", item.part(f.protein), .blue); dot("KH", item.part(f.carbs), .orange); dot("Fett", item.part(f.fat), .purple)
                }
            }.multilineTextAlignment(.leading)
        }.padding(.vertical, 12).contentShape(.rect)
    }
    private func dot(_ name: String, _ grams: Double, _ color: Color) -> some View {
        HStack(spacing: 5) { Circle().fill(color).frame(width: 7, height: 7); Text("\(name) \(Int(grams.rounded())) g").font(.footnote).foregroundStyle(.secondary).monospacedDigit() }
            .accessibilityElement(children: .ignore).accessibilityLabel("\(name == "KH" ? "Kohlenhydrate" : name) \(Int(grams.rounded())) Gramm")
    }
    private var logBar: some View {
        Button(action: log) { Text("\(meal) eintragen") }
            .buttonStyle(RFMainButtonStyle()).disabled(model.pending > 0).accessibilityIdentifier("redfit-stage-log")
            .padding(.horizontal, 20).padding(.bottom, 6).padding(.top, 10)
            .background(LinearGradient(colors: [RFTheme.background.opacity(0), RFTheme.background], startPoint: .top, endPoint: .center).ignoresSafeArea())
            .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
    }

    // MARK: Actions
    private func add(_ f: RFStageFood) {
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.5, dampingFraction: 0.68)) {
            if let at = plate.firstIndex(where: { $0.food.id == f.id }) {
                // Once more: another piece, another ladle.
                plate[at].grams = min(5000, plate[at].grams + (RFFoodPhoto.info(f.name)?.each ?? f.grams))
            } else { plate.append(RFPlated(food: f, grams: f.grams)) }
        }
    }
    private func choose(_ f: RFStageFood) {
        stopFinding(); started = true; single = false
        if !foods.contains(where: { $0.id == f.id }) { foods.insert(f, at: 0) }
        // The plate comes back first, then the food lands on it.
        Task { try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 260)); add(f) }
    }
    private func log() {
        let known = Set(own.compactMap { FoodCore.productNumber($0.string("barcode")) })
        var fresh: [Int64: RFStageFood] = [:]
        for f in plate.map(\.food) { if let code = f.code, !known.contains(code) { fresh[code] = f } }
        let entries: [[String: Any]] = plate.map { p in
            ["id": p.id, "date": RFDay.key(date), "mealType": meal, "foodName": p.food.name, "grams": p.grams, "kcal": p.part(p.food.kcal), "protein": p.part(p.food.protein), "carbs": p.part(p.food.carbs), "fat": p.part(p.food.fat)]
        }
        // A logged product joins the own foods, so it also serves recipes and the meal plan.
        let products: [[String: Any]] = fresh.map { code, f in
            ["id": "code-\(code)", "name": f.name, "kcal100": f.kcal, "protein100": f.protein, "carbs100": f.carbs, "fat100": f.fat, "barcode": String(code)]
        }
        model.perform("addMeals", ["entries": entries]) {
            for product in products { model.perform("food", ["food": product]) }
            dismiss()
        }
    }
    private func fill() async {
        let eaten = model.data.record("nutrition").records("entries").filter { !$0.bool("portion") }.map {
            FoodCore.Eaten(name: $0.string("foodName"), meal: $0.string("mealType"), date: $0.string("date"), grams: $0.number("grams"), kcal: $0.number("kcal"), protein: $0.number("protein"), carbs: $0.number("carbs"), fat: $0.number("fat"))
        }
        let basics = await RFFoodLibrary.shared.named(meal == "Frühstück" ? Self.morning + Self.warm : meal == "Snack" ? Self.morning.reversed() + Self.warm : Self.warm + Self.morning)
        if Task.isCancelled { return }
        var seen = Set<String>()
        foods = (plate.map(\.food) + FoodCore.usual(eaten, meal: meal).map(RFStageFood.eaten) + own.map(RFStageFood.own) + basics).filter { seen.insert($0.name.lowercased()).inserted }
        past = FoodCore.plates(eaten, meal: meal, before: RFDay.key(date))
        if past.isEmpty { started = true }
    }
    private func returned() {
        if let camera { self.camera = nil; sheet = .camera(camera) }
        if let scan { self.scan = nil; Task { await scanned(scan.code, scan.photo) } }
        if let shot { self.shot = nil; Task {
            if await RFFoodPhoto.keep(shot.image, for: shot.name) { photos += 1 } else { notice = .hint("Auf dem Foto war kein Essen klar zu erkennen. Versuche es mit ruhigem Hintergrund.") }
        } }
    }
    private func scanned(_ text: String, _ photo: UIImage?) async {
        guard let code = FoodCore.productNumber(text) else {
            notice = .hint("Das ist kein gültiger Lebensmittel-Code. Prüfe die Nummer oder nimm den Strichcode auf der Packung."); return
        }
        let found: RFStageFood?
        if let mine = own.first(where: { FoodCore.productNumber($0.string("barcode")) == code }) { found = .own(mine) } else { found = await RFFoodLibrary.shared.product(code) }
        guard let found else { notice = .unknown(String(code)); return }
        choose(found)
        if let photo, RFFoodPhoto.image(found.name) == nil, await RFFoodPhoto.keep(photo, for: found.name) { photos += 1 }
    }
}

/// Protein, carbs and fat of the meal; the bar shows the day with this meal against its goal.
private struct RFPlateMacros: View {
    let values: [Double], before: [Double], goals: [Double]
    @Environment(\.dynamicTypeSize) private var type
    private static let names: [(String, Color)] = [("Protein", .blue), ("Kohlenhydrate", .orange), ("Fett", .purple)]
    var body: some View {
        let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 14))
        layout {
            ForEach(0..<3, id: \.self) { i in
                VStack(spacing: 5) {
                    Text("\(Int(values[i].rounded())) g").font(.title3.weight(.bold)).monospacedDigit().contentTransition(.numericText())
                    if goals[i] > 0 {
                        GeometryReader { geo in
                            let had = min(1, before[i] / goals[i]), all = min(1, (before[i] + values[i]) / goals[i])
                            ZStack(alignment: .leading) {
                                Capsule().fill(.primary.opacity(0.12))
                                Capsule().fill(Self.names[i].1).frame(width: geo.size.width * all)
                                Capsule().fill(.black.opacity(0.35)).frame(width: geo.size.width * had)
                            }
                        }.frame(height: 5).accessibilityHidden(true)
                    }
                    Text(Self.names[i].0).font(.footnote).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.85)
                }.frame(maxWidth: .infinity).accessibilityElement(children: .combine)
            }
        }.animation(.snappy, value: values)
    }
}

/// Everything about one food on the plate; the amount can be changed here, by piece, by slider or typed.
private struct RFPlatedDetail: View {
    let item: RFPlated
    let version: Int
    /// The new amount; nil takes the food off the plate.
    let change: (Double?) -> Void
    /// True takes a photo, false says a photo was removed.
    let photo: (Bool) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var grams: Double
    @State private var facts: RFStageFood?
    @State private var typing = false
    @State private var typed = ""
    @State private var redraw = 0
    @State private var looked = false
    init(item: RFPlated, version: Int, change: @escaping (Double?) -> Void, photo: @escaping (Bool) -> Void) {
        self.item = item; self.version = version; self.change = change; self.photo = photo; _grams = State(initialValue: item.grams)
    }
    private var food: RFStageFood { item.food }
    private var row: RFFoodPhoto.Row? { RFFoodPhoto.info(food.name) }
    private var step: Double { row?.single == true ? row?.each ?? 5 : 5 }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    RFPlateView(items: [RFPlated(food: food, grams: grams)], width: 236, version: version + redraw).padding(.top, 4)
                    VStack(spacing: 3) {
                        Text(food.name).font(.title2.weight(.bold)).multilineTextAlignment(.center)
                        if !food.detail.isEmpty { Text(food.detail).font(.subheadline).foregroundStyle(.secondary) }
                        Text("\(Int((food.kcal * grams / 100).rounded())) kcal").font(.system(.largeTitle, design: .rounded).weight(.bold)).foregroundStyle(RFTheme.accent).monospacedDigit().contentTransition(.numericText()).accessibilityIdentifier("redfit-item-kcal")
                    }.animation(reduceMotion ? nil : .snappy, value: grams)
                    Button { typed = ""; typing = true } label: { Text(RFFoodPhoto.amount(food.name, grams)).font(.headline).monospacedDigit().padding(.horizontal, 20).frame(minHeight: 44).contentShape(.capsule) }
                        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: .capsule).accessibilityHint("Menge eintippen")
                    HStack(spacing: 8) {
                        stepper("minus", "Weniger") { set(grams - step) }
                        Slider(value: .init(get: { grams }, set: { set(($0 / 5).rounded() * 5) }), in: 0...min(5000, max(item.food.grams * 3, item.grams, 100)))
                            .accessibilityLabel("Menge").accessibilityValue(RFFoodPhoto.amount(food.name, grams)).accessibilityIdentifier("redfit-item-amount")
                        stepper("plus", "Mehr") { set(grams + step) }
                    }
                    RFPlateMacros(values: [food.protein, food.carbs, food.fat].map { $0 * grams / 100 }, before: [0, 0, 0], goals: [0, 0, 0])
                    if let facts, facts.sugar == nil, facts.fibre == nil, facts.saturated == nil, facts.salt == nil { unknown } else if facts == nil && looked { unknown }
                    else { VStack(spacing: 0) {
                        fact("Zucker", facts?.sugar); Divider(); fact("Ballaststoffe", facts?.fibre); Divider(); fact("Gesättigtes Fett", facts?.saturated); Divider(); fact("Salz", facts?.salt)
                    }.padding(.horizontal, 18).background(RFTheme.card, in: .rect(cornerRadius: 22)) }
                    Button("Vom Teller nehmen", systemImage: "minus.circle", role: .destructive) { change(nil); dismiss() }.frame(minHeight: 44).accessibilityIdentifier("redfit-item-remove")
                }.padding(.horizontal, 20).padding(.bottom, 16)
            }
            .background(RFTheme.background.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) { Button("Fertig") { dismiss() }.buttonStyle(RFMainButtonStyle()).padding(.horizontal, 20).padding(.bottom, 6).padding(.top, 10).accessibilityIdentifier("redfit-item-done")
                .background(LinearGradient(colors: [RFTheme.background.opacity(0), RFTheme.background], startPoint: .top, endPoint: .center).ignoresSafeArea()) }
            .navigationTitle("Menge").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .primaryAction) { Menu("Foto", systemImage: "camera") {
                if UIImagePickerController.isSourceTypeAvailable(.camera) { Button("Eigenes Foto machen", systemImage: "camera") { photo(true) } }
                if RFFoodPhoto.hasOwn(food.name) { Button("Eigenes Foto entfernen", systemImage: "trash", role: .destructive) { RFFoodPhoto.remove(food.name); redraw += 1; photo(false) } }
            } } }
        }
        .tint(RFTheme.accent)
        .task {
            if food.sugar != nil || food.fibre != nil || food.salt != nil { facts = food; return }
            facts = if let code = food.code { await RFFoodLibrary.shared.product(code) } else { await RFFoodLibrary.shared.named([food.name]).first }
            looked = true
        }
        .alert(row?.place == .drink ? "Menge in Milliliter" : "Menge in Gramm", isPresented: $typing) {
            TextField(row?.place == .drink ? "Milliliter" : "Gramm", text: $typed).keyboardType(.decimalPad)
            Button("Übernehmen") { if let g = Double(typed.replacingOccurrences(of: ",", with: ".")), g > 0 { set(g) } }
            Button("Abbrechen", role: .cancel) {}
        }
        .sensoryFeedback(.selection, trigger: grams)
    }
    private var unknown: some View {
        Text("Zucker, Ballaststoffe, gesättigtes Fett und Salz: keine Angabe").font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            .frame(maxWidth: .infinity).padding(16).background(RFTheme.card, in: .rect(cornerRadius: 22))
    }
    private func set(_ g: Double) { grams = min(5000, max(5, g)); change(grams) }
    private func stepper(_ icon: String, _ label: String, _ run: @escaping () -> Void) -> some View {
        Button(action: run) { Image(systemName: icon).font(.headline).frame(width: 44, height: 44).contentShape(.circle) }.buttonStyle(.plain).buttonRepeatBehavior(.enabled).accessibilityLabel(label)
    }
    private func fact(_ name: String, _ per100: Double?) -> some View {
        HStack { Text(name).foregroundStyle(.secondary); Spacer(); Text(per100.map { ($0 * grams / 100).formatted(.number.precision(.fractionLength(0...1))) + " g" } ?? "keine Angabe").monospacedDigit() }
            .font(.subheadline).frame(minHeight: 44).accessibilityElement(children: .combine)
    }
}

/// The smoked-glass plate with the foods on it; drinks and bowls stand beside it, the ring around it is the day.
struct RFPlateView: View {
    let items: [RFPlated]
    let width: CGFloat
    /// Changes when the user takes or removes a photo.
    let version: Int
    /// Shares of the day's calories: eaten before, and this meal.
    var ring: (before: Double, meal: Double)?
    var tap: ((RFPlated) -> Void)?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        let on = items.filter { RFFoodPhoto.place($0.food.name) == .plate }, beside = items.filter { RFFoodPhoto.place($0.food.name) != .plate }
        let shared = !on.isEmpty && !beside.isEmpty, whole = ring == nil ? width : width * (shared ? 0.8 : 0.94)
        let plate = ring == nil ? width * (shared ? 0.78 : 0.96) : whole * 0.88, high = plate * 0.671
        let height = ring == nil ? width * 0.66 : width * 0.7
        let centre = shared ? -(width - (ring == nil ? plate : whole)) / 2 : 0
        ZStack {
            Group {
                if let ring {
                    RFRingArc(from: 0, to: 1).stroke(.primary.opacity(0.13), lineWidth: 9).frame(width: whole - 10, height: whole * 0.74)
                    // Over the goal the full ring turns orange and shows how much of the day is this meal.
                    let day = ring.before + ring.meal, over = day > 1.005, had = over ? ring.before / day : ring.before, all = min(1, day), tone = over ? Color.orange : RFTheme.accent
                    RFRingArc(from: 0, to: had).stroke(tone.opacity(0.45), style: .init(lineWidth: 9, lineCap: .round)).frame(width: whole - 10, height: whole * 0.74).opacity(had > 0 ? 1 : 0)
                    RFRingArc(from: had, to: all).stroke(tone, style: .init(lineWidth: 11, lineCap: .round)).frame(width: whole - 10, height: whole * 0.74).opacity(ring.meal > 0 && all > had ? 1 : 0)
                }
                if on.isEmpty && !beside.isEmpty { Color.clear.frame(width: plate, height: high) }
                else if let image = RFFoodPhoto.plate { Image(uiImage: image).resizable().scaledToFit().frame(width: plate).shadow(color: .black.opacity(0.45), radius: plate * 0.04, y: plate * 0.03) }
                else { RFGlassPlate().frame(width: plate, height: high) }
            }.offset(x: centre).accessibilityHidden(true)
            let spots = FoodCore.spots(min(9, on.count))
            ForEach(Array(on.prefix(9).enumerated()), id: \.element.id) { i, item in
                let side = plate * spots.size * swell(item)
                piece(item, side).offset(x: centre + spots.at[i].x * plate, y: spots.at[i].y * high - plate * 0.015).zIndex(1 + spots.at[i].y)
            }
            // Bowls and drinks: a column of up to four beside the plate, or up to two rows of three without one.
            let alone = on.isEmpty, shown = Array(beside.prefix(alone ? 6 : 4)), count = shown.count, rows = alone && count > 3 ? 2 : 1
            ForEach(Array(shown.enumerated()), id: \.element.id) { i, item in
                let side = width * (alone ? (count == 1 ? 0.52 : rows == 1 ? 0.3 : 0.27) : (count == 1 ? 0.27 : count == 4 ? 0.165 : 0.21))
                let inRow = alone ? (i < 3 ? min(3, count) : count - 3) : count, slot = CGFloat(alone ? i % 3 : i) - CGFloat(inRow - 1) / 2
                piece(item, side)
                    .offset(x: alone ? slot * width * 0.29 : width / 2 - side * (count == 4 ? 0.52 : 0.46),
                            y: alone ? (rows == 1 ? 0 : (i < 3 ? -0.135 : 0.135) * width) : count == 1 ? -height * 0.24 : slot * side * 1.05)
                    .zIndex(2 + Double(i))
            }
            if beside.count > count {
                Text("+\(beside.count - count)").font(.footnote.weight(.bold)).foregroundStyle(.white).padding(.horizontal, 8).padding(.vertical, 3)
                    .background(.black.opacity(0.72), in: .capsule).offset(x: width / 2 - 20, y: height / 2 - 8).zIndex(9)
                    .accessibilityLabel("\(beside.count - count) weitere daneben")
            }
        }
        .frame(width: width, height: height)
        .accessibilityElement(children: tap == nil ? .ignore : .contain)
    }
    /// More grams, more food: heaps grow, pieces are counted.
    private func swell(_ item: RFPlated) -> CGFloat {
        guard RFFoodPhoto.info(item.food.name)?.single != true else { return 1 }
        return min(1.18, max(0.72, CGFloat(pow(item.grams / max(1, item.food.grams), 0.3))))
    }
    @ViewBuilder private func piece(_ item: RFPlated, _ side: CGFloat) -> some View {
        let count = RFFoodPhoto.copies(item.food.name, item.grams), known = RFFoodPhoto.image(item.food.name) != nil
        let each = count == 1 ? side : side * (count == 2 ? 0.68 : 0.58)
        let face = ZStack {
            ForEach(0..<count, id: \.self) { n in
                let turn = Double(n) / Double(count) * 2 * .pi + (count == 2 ? 0 : .pi / 4)
                RFFoodPicture(name: item.food.name, version: version, copy: n).frame(width: each, height: each)
                    .shadow(color: .black.opacity(0.45), radius: side * 0.04, y: side * 0.04)
                    .rotationEffect(.degrees(count > 1 && RFFoodPhoto.place(item.food.name) == .plate ? [-10, 9, -5, 12][n] : 0))
                    .offset(x: count == 1 ? 0 : -cos(turn) * side * 0.27, y: count == 1 ? 0 : -sin(turn) * side * 0.2)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.3).combined(with: .opacity))
            }
            if !known && tap != nil { Text(item.food.short).font(.footnote.weight(.semibold)).foregroundStyle(.white).lineLimit(1).padding(.horizontal, 8).padding(.vertical, 3).background(.black.opacity(0.72), in: .capsule).frame(maxWidth: side * 1.1).offset(y: side * 0.38) }
        }.frame(width: side, height: side).contentShape(.rect)
        let falling: AnyTransition = reduceMotion ? .opacity : .asymmetric(insertion: .offset(y: -width * 0.55).combined(with: .scale(scale: 1.35)).combined(with: .opacity), removal: .scale(scale: 0.4).combined(with: .opacity))
        if let tap {
            Button { tap(item) } label: { face }.buttonStyle(RFPressStyle())
                .accessibilityLabel(item.food.name).accessibilityValue(RFFoodPhoto.amount(item.food.name, item.grams)).accessibilityHint("Menge ändern").accessibilityIdentifier("redfit-stage-piece").transition(falling)
        } else { face.transition(falling) }
    }
}
/// Part of an ellipse, clockwise from the top.
private struct RFRingArc: Shape {
    var from: Double, to: Double
    var animatableData: AnimatablePair<Double, Double> { get { .init(from, to) } set { from = newValue.first; to = newValue.second } }
    func path(in rect: CGRect) -> Path {
        var unit = Path(); unit.addArc(center: .zero, radius: 1, startAngle: .degrees(-90 + from * 360), endAngle: .degrees(-90 + to * 360), clockwise: false)
        return unit.applying(CGAffineTransform(translationX: rect.midX, y: rect.midY).scaledBy(x: rect.width / 2, y: rect.height / 2))
    }
}

/// The picture of a food without its plate; without a picture a small gold-rimmed dish.
struct RFFoodPicture: View {
    let name: String
    let version: Int
    var copy = 0
    var body: some View {
        if let image = RFFoodPhoto.image(name, copy: copy) {
            Image(uiImage: image).resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: .infinity).accessibilityHidden(true)
        } else {
            GeometryReader { geo in
                let side = min(geo.size.width, geo.size.height)
                ZStack {
                    RFGlassPlate(rim: side < 80 ? 1 : 1.5).frame(width: side, height: side * 0.7)
                    Image(systemName: RFFoodPhoto.place(name) == .drink ? "cup.and.saucer" : "fork.knife").font(.system(size: side * 0.26, weight: .light)).foregroundStyle(RFGlassPlate.gold)
                }.frame(width: geo.size.width, height: geo.size.height)
            }.accessibilityHidden(true)
        }
    }
}
/// Dark smoked glass with a fine champagne gold edge, seen from the angle of the photos.
struct RFGlassPlate: View {
    var rim: CGFloat = 2
    static let gold = LinearGradient(colors: [Color(red: 0.98, green: 0.88, blue: 0.68), Color(red: 0.74, green: 0.56, blue: 0.33), Color(red: 1, green: 0.93, blue: 0.78), Color(red: 0.62, green: 0.45, blue: 0.25)], startPoint: .topLeading, endPoint: .bottomTrailing)
    var body: some View {
        ZStack {
            Ellipse().fill(Color(white: 0.02)).offset(y: rim * 2)
            Ellipse().stroke(Self.gold, lineWidth: rim * 0.75).opacity(0.45).offset(y: rim * 2)
            Ellipse().fill(LinearGradient(colors: [Color(red: 0.17, green: 0.17, blue: 0.18), Color(red: 0.05, green: 0.05, blue: 0.055), Color(red: 0.1, green: 0.095, blue: 0.09)], startPoint: .topLeading, endPoint: .bottomTrailing))
            // The light of a window lies across the glass.
            Ellipse().fill(LinearGradient(stops: [.init(color: .clear, location: 0.16), .init(color: .white.opacity(0.13), location: 0.24), .init(color: .white.opacity(0.03), location: 0.4), .init(color: .clear, location: 0.41)], startPoint: .topLeading, endPoint: .bottomTrailing))
            Ellipse().strokeBorder(Self.gold, lineWidth: rim)
        }
        .shadow(color: Color(red: 0.9, green: 0.7, blue: 0.4).opacity(0.16), radius: 18)
    }
}

/// Reads a barcode or QR code on the phone. The number can also be typed, for a torn label.
private struct RFFoodScanner: View {
    let done: (String, UIImage?) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var number = ""
    @State private var asked = false
    @FocusState private var typing: Bool
    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                if DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
                    RFScannerView(done: done).ignoresSafeArea()
                } else if asked {
                    VStack(spacing: 14) {
                        Image(systemName: "camera.fill").font(.largeTitle)
                        Text("Die Kamera ist nicht verfügbar").font(.headline)
                        Text("Erlaube RED Fit die Kamera in den Einstellungen, oder tippe die Nummer unter dem Strichcode ein.").font(.subheadline).foregroundStyle(.white.opacity(0.75))
                        Button("Einstellungen öffnen") { if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) } }.buttonStyle(.glass)
                    }.multilineTextAlignment(.center).foregroundStyle(.white).padding(30)
                }
            }
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 10) {
                    TextField("Nummer eintippen", text: $number).keyboardType(.numberPad).focused($typing).accessibilityIdentifier("redfit-scan-number")
                    Button("Suchen") { done(number, nil) }.fontWeight(.semibold).frame(minHeight: 44).disabled(number.count < 8).accessibilityIdentifier("redfit-scan-search")
                }.padding(.horizontal, 20).frame(minHeight: 54).glassEffect(.regular, in: .capsule).padding(.horizontal, 16).padding(.bottom, 8)
            }
            .navigationTitle("Code scannen").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Schliessen", systemImage: "xmark") { dismiss() } } }
        }
        .environment(\.colorScheme, .dark).tint(RFTheme.accent)
        .task { _ = await AVCaptureDevice.requestAccess(for: .video); asked = true }
    }
}
private struct RFScannerView: UIViewControllerRepresentable {
    let done: (String, UIImage?) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(done) }
    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.ean8, .ean13, .upce, .qr, .dataMatrix, .code128, .gs1DataBar, .gs1DataBarExpanded])], qualityLevel: .balanced, isGuidanceEnabled: false, isHighlightingEnabled: true)
        scanner.delegate = context.coordinator
        return scanner
    }
    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) { if !scanner.isScanning { try? scanner.startScanning() } }
    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) { scanner.stopScanning() }
    @MainActor final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let done: (String, UIImage?) -> Void
        private var finished = false
        init(_ done: @escaping (String, UIImage?) -> Void) { self.done = done }
        func dataScanner(_ scanner: DataScannerViewController, didAdd added: [RecognizedItem], allItems: [RecognizedItem]) {
            guard !finished else { return }
            let texts = allItems.compactMap { item -> String? in if case .barcode(let b) = item { b.payloadStringValue } else { nil } }
            // Many packs carry an advertising QR code beside the barcode: the product number wins.
            guard let text = texts.first(where: { FoodCore.productNumber($0) != nil }) ?? (texts.count == allItems.count ? texts.first : nil) else { return }
            finished = true
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            Task {
                if FoodCore.productNumber(text) == nil { try? await Task.sleep(for: .milliseconds(700)) }
                let photo = try? await scanner.capturePhoto()
                done(text, photo)
            }
        }
    }
}
private struct RFCamera: UIViewControllerRepresentable {
    let done: (UIImage?) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(done) }
    func makeUIViewController(context: Context) -> UIImagePickerController { let c = UIImagePickerController(); c.sourceType = .camera; c.delegate = context.coordinator; return c }
    func updateUIViewController(_: UIImagePickerController, context: Context) {}
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let done: (UIImage?) -> Void
        init(_ done: @escaping (UIImage?) -> Void) { self.done = done }
        func imagePickerController(_: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) { done(info[.originalImage] as? UIImage) }
        func imagePickerControllerDidCancel(_: UIImagePickerController) { done(nil) }
    }
}
