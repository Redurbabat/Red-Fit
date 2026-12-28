import AVFoundation
import SwiftUI
import VisionKit

/// Logging a meal by its picture: swipe to a food, size the portion, lay it on the tray, log it all at once.
struct RFFoodStage: View {
    @ObservedObject var model: RFAppModel
    let date: Date
    @State var meal: String
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var type
    @State private var foods: [RFStageFood] = []
    @State private var current: String?
    @State private var grams: [String: Double] = [:]
    @State private var tray: [Plated] = []
    @State private var query = ""
    @State private var results: [RFStageFood] = []
    @State private var searched = ""
    @FocusState private var searching: Bool
    @State private var sheet: Page?
    /// What a closed page brought back. A note shown while the page still slides away would be lost.
    @State private var scan: (code: String, photo: UIImage?)?
    @State private var shot: (image: UIImage, name: String)?
    @State private var note: String?
    @State private var unknown: String?
    @State private var photos = 0
    @State private var typing = false
    @State private var typed = ""
    private struct Plated: Identifiable, Equatable { let id = UUID().uuidString; let food: RFStageFood; let grams: Double; var kcal: Double { food.kcal * grams / 100 } }
    private enum Page: Identifiable { case scan, form, create(String), camera(String)
        var id: String { switch self { case .scan: "scan"; case .form: "form"; case .create: "create"; case .camera: "camera" } }
    }
    private static let meals = ["Frühstück", "Mittagessen", "Abendessen", "Snack"]
    private static let basics = ["Haferflocken", "Joghurt, nature", "Poulet, Brust, ohne Haut, roh", "Reis poliert, trocken", "Lachs, Zucht, roh", "Broccoli, roh", "Apfel, roh", "Kartoffel, geschält, roh", "Avocado, roh", "Hühnerei, ganz, festgekocht", "Banane, roh", "Vollmilch, pasteurisiert", "Brot (Durchschnitt)", "Karotte, roh", "Orange, roh", "Tomate, roh", "Erdbeere, roh"]

    private var food: RFStageFood? { foods.first { $0.id == current } ?? foods.first }
    private func amount(_ f: RFStageFood) -> Double { grams[f.id] ?? f.grams }
    private var own: [RFRecord] { model.data.record("nutrition").records("foods") }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                ScrollView {
                    VStack(spacing: 14) {
                        finder
                        if showsResults { list } else { stage(min(geo.size.width * 0.82, max(150, geo.size.height * 0.42))) }
                    }
                    .padding(.bottom, 12)
                }
                .scrollBounceBehavior(.basedOnSize).scrollDismissesKeyboard(.interactively)
            }
            .background(RFTheme.background.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) { if !searching && !tray.isEmpty { trayBar } }
            .navigationTitle(meal).navigationBarTitleDisplayMode(.inline)
            .toolbarTitleMenu { Picker("Mahlzeit", selection: $meal) { ForEach(Self.meals, id: \.self) { Text($0) } } }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Schliessen", systemImage: "xmark") { dismiss() }.accessibilityIdentifier("redfit-stage-close") }
                ToolbarItem(placement: .primaryAction) { Menu("Mehr", systemImage: "ellipsis") {
                    if let food {
                        if UIImagePickerController.isSourceTypeAvailable(.camera) { Button("Eigenes Foto machen", systemImage: "camera") { sheet = .camera(food.name) } }
                        if RFFoodPhoto.hasOwn(food.name) { Button("Eigenes Foto entfernen", systemImage: "trash", role: .destructive) { RFFoodPhoto.remove(food.name); photos += 1 } }
                    }
                    Button("Selbst eintragen", systemImage: "square.and.pencil") { sheet = .create("") }
                    Button("Als Formular", systemImage: "list.bullet.rectangle") { sheet = .form }.accessibilityIdentifier("redfit-stage-form")
                } }
            }
        }
        .tint(RFTheme.accent)
        .interactiveDismissDisabled(!tray.isEmpty)
        .task { await fill() }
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
            }
        }
        .alert("Hinweis", isPresented: .init(get: { note != nil }, set: { if !$0 { note = nil } })) { Button("OK") {} } message: { Text(note ?? "") }
        .alert("Dieses Produkt kenne ich noch nicht", isPresented: .init(get: { unknown != nil }, set: { if !$0 { unknown = nil } }), presenting: unknown) { code in
            Button("Selbst eintragen") { sheet = .create(code) }
            Button("Abbrechen", role: .cancel) {}
        } message: { _ in Text("Trage die Nährwerte von der Packung einmal ein. Beim nächsten Scannen ist es da.") }
        .alert("Menge in Gramm", isPresented: $typing) {
            TextField("Gramm", text: $typed).keyboardType(.decimalPad)
            Button("Übernehmen") { if let food, let g = Double(typed.replacingOccurrences(of: ",", with: ".")), g > 0, g <= 5000 { grams[food.id] = g } }
            Button("Abbrechen", role: .cancel) {}
        }
        .sensoryFeedback(.selection, trigger: current) { old, _ in old != nil }
        .sensoryFeedback(.impact(weight: .medium), trigger: tray.count)
    }

    // MARK: Search and scan
    private var showsResults: Bool { !FoodCore.words(query).isEmpty }
    private var finder: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Lebensmittel suchen", text: $query).focused($searching).submitLabel(.search).autocorrectionDisabled().accessibilityIdentifier("redfit-stage-search")
                if !query.isEmpty { Button { query = ""; searching = false } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary).frame(width: 44, height: 44).contentShape(.rect) }.accessibilityLabel("Suche leeren") }
            }
            .padding(.leading, 16).padding(.trailing, query.isEmpty ? 16 : 0).frame(minHeight: 50)
            .glassEffect(.regular.interactive(), in: .capsule)
            Button { searching = false; sheet = .scan } label: { Image(systemName: "barcode.viewfinder").font(.title2).frame(width: 50, height: 50).contentShape(.circle) }
                .buttonStyle(.plain).foregroundStyle(RFTheme.accent).glassEffect(.regular.interactive(), in: .circle)
                .accessibilityLabel("Barcode oder QR-Code scannen").accessibilityIdentifier("redfit-stage-scan")
        }
        .padding(.horizontal, 20).padding(.top, 6)
    }
    private var list: some View {
        LazyVStack(spacing: 0) {
            ForEach(results) { f in
                Button { choose(f) } label: {
                    HStack(spacing: 14) {
                        RFFoodPicture(name: f.name, version: photos, small: true).frame(width: 54, height: 54)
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
            if results.isEmpty && searched == query {
                VStack(spacing: 12) {
                    Text("Nichts gefunden").font(.headline)
                    Text("Scanne die Packung oder trage es selbst ein.").font(.subheadline).foregroundStyle(.secondary)
                    Button("Selbst eintragen") { sheet = .create("") }.buttonStyle(.glass)
                }.padding(.top, 50)
            }
        }.padding(.horizontal, 20)
    }

    // MARK: Stage
    private func stage(_ size: CGFloat) -> some View {
        VStack(spacing: 12) {
            GeometryReader { geo in
                ScrollView(.horizontal) {
                    HStack(spacing: 6) {
                        ForEach(foods) { f in
                            Button { if f.id == food?.id { plate(f) } else { withAnimation(reduceMotion ? nil : RFMotion.spring) { current = f.id } } } label: {
                                RFFoodPicture(name: f.name, version: photos, swell: swell(f))
                                    .animation(reduceMotion ? nil : RFMotion.spring, value: amount(f))
                                    .frame(width: size, height: size).contentShape(.rect)
                            }
                            .buttonStyle(RFPressStyle())
                            .scrollTransition(.interactive, axis: .horizontal) { c, phase in
                                c.scaleEffect(reduceMotion ? 1 : 1 - abs(phase.value) * 0.42).opacity(1 - abs(phase.value) * 0.55)
                            }
                            .accessibilityLabel(f.name).accessibilityHint("Aufs Tablett legen")
                            .id(f.id)
                        }
                    }.scrollTargetLayout()
                }
                .scrollTargetBehavior(.viewAligned).scrollPosition(id: $current, anchor: .center)
                .contentMargins(.horizontal, (geo.size.width - size) / 2, for: .scrollContent)
                .scrollIndicators(.hidden).scrollClipDisabled()
            }
            .frame(height: size)
            if let food { caption(food) }
        }.padding(.top, 8)
    }
    /// The portion shows in the picture: more grams, more food.
    private func swell(_ f: RFStageFood) -> CGFloat { min(1.12, max(0.55, 0.9 * CGFloat(pow(amount(f) / max(1, f.grams), 0.3)))) }
    private func caption(_ f: RFStageFood) -> some View {
        let g = amount(f), top = max(f.grams * 3, g)
        return VStack(spacing: 10) {
            VStack(spacing: 2) {
                Text(f.name).font(.title2.weight(.bold)).multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.8)
                if !f.detail.isEmpty { Text(f.detail).font(.subheadline).foregroundStyle(.secondary) }
            }
            let row = type.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 4)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 14))
            row {
                Text("\(Int((f.kcal * g / 100).rounded())) kcal").font(.title.weight(.bold)).foregroundStyle(RFTheme.accent).contentTransition(.numericText()).accessibilityIdentifier("redfit-stage-kcal")
                Text("P \(part(f.protein, g))  K \(part(f.carbs, g))  F \(part(f.fat, g))").font(.subheadline).foregroundStyle(.secondary)
                    .accessibilityLabel("Protein \(part(f.protein, g)), Kohlenhydrate \(part(f.carbs, g)), Fett \(part(f.fat, g))")
            }.monospacedDigit().animation(reduceMotion ? nil : .snappy, value: g)
            HStack(spacing: 8) {
                step(f, -5, "minus", "5 Gramm weniger")
                Slider(value: .init(get: { g }, set: { grams[f.id] = max(5, ($0 / 5).rounded() * 5) }), in: 0...top)
                    .accessibilityLabel("Menge").accessibilityValue("\(Int(g)) Gramm").accessibilityIdentifier("redfit-stage-amount")
                step(f, 5, "plus", "5 Gramm mehr")
            }
            Button { typed = ""; typing = true } label: { Text(g.formatted(.number.precision(.fractionLength(0...1))) + " g").font(.headline).monospacedDigit().padding(.horizontal, 18).frame(minWidth: 88, minHeight: 44).contentShape(.capsule) }
                .buttonStyle(.plain).glassEffect(.regular.interactive(), in: .capsule).accessibilityHint("Menge eintippen")
            Button { plate(f) } label: { Label("Aufs Tablett", systemImage: "plus") }
                .buttonStyle(RFMainButtonStyle(fill: tray.isEmpty ? RFTheme.accent : RFTheme.card, text: tray.isEmpty ? RFTheme.onAccent : .primary)).accessibilityIdentifier("redfit-stage-plate")
        }.padding(.horizontal, 20)
    }
    private func part(_ per100: Double, _ g: Double) -> String { (per100 * g / 100).formatted(.number.precision(.fractionLength(0...1))) + " g" }
    private func step(_ f: RFStageFood, _ by: Double, _ icon: String, _ label: String) -> some View {
        Button { grams[f.id] = max(5, amount(f) + by) } label: { Image(systemName: icon).font(.headline).frame(width: 44, height: 44).contentShape(.circle) }
            .buttonStyle(.plain).buttonRepeatBehavior(.enabled).accessibilityLabel(label)
    }

    // MARK: Tray
    private var trayBar: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal) {
                HStack(spacing: 10) {
                    ForEach(tray) { item in
                        Button { withAnimation(reduceMotion ? .easeOut(duration: 0.2) : RFMotion.spring) { tray.removeAll { $0.id == item.id } } } label: {
                            RFFoodPicture(name: item.food.name, version: photos, small: true).frame(width: 58, height: 58)
                                .overlay(alignment: .topTrailing) { Image(systemName: "xmark.circle.fill").font(.body).symbolRenderingMode(.palette).foregroundStyle(.white, .black.opacity(0.7)) }
                        }
                        .buttonStyle(RFPressStyle()).accessibilityLabel("\(item.food.name), \(Int(item.grams)) Gramm, vom Tablett nehmen")
                        // The food comes down from the stage and settles on the tray.
                        .transition(reduceMotion ? AnyTransition.opacity : .asymmetric(insertion: .offset(y: -300).combined(with: .scale(scale: 3.4)), removal: .scale(scale: 0.3).combined(with: .opacity)))
                    }
                }.padding(.horizontal, 6)
            }.scrollIndicators(.hidden).scrollClipDisabled().frame(height: 60)
            Button(action: log) { Text("\(Int(tray.reduce(0) { $0 + $1.kcal }.rounded())) kcal eintragen").monospacedDigit().contentTransition(.numericText()) }
                .buttonStyle(RFMainButtonStyle()).disabled(model.pending > 0).accessibilityIdentifier("redfit-stage-log")
        }
        .padding(14).glassEffect(.regular, in: .rect(cornerRadius: 32)).padding(.horizontal, 12).padding(.bottom, 4)
        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
    }
    private func plate(_ f: RFStageFood) {
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : RFMotion.spring) { tray.append(Plated(food: f, grams: amount(f))) }
    }
    private func log() {
        let known = Set(own.compactMap { FoodCore.productNumber($0.string("barcode")) })
        var fresh: [Int64: RFStageFood] = [:]
        for f in tray.map(\.food) { if let code = f.code, !known.contains(code) { fresh[code] = f } }
        let entries: [[String: Any]] = tray.map { p in
            let k = p.grams / 100
            return ["id": p.id, "date": RFDay.key(date), "mealType": meal, "foodName": p.food.name, "grams": p.grams, "kcal": p.food.kcal * k, "protein": p.food.protein * k, "carbs": p.food.carbs * k, "fat": p.food.fat * k]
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

    // MARK: Foods
    private func fill() async {
        guard foods.isEmpty else { return }
        let eaten = model.data.record("nutrition").records("entries").filter { !$0.bool("portion") }.map {
            FoodCore.Eaten(name: $0.string("foodName"), meal: $0.string("mealType"), date: $0.string("date"), grams: $0.number("grams"), kcal: $0.number("kcal"), protein: $0.number("protein"), carbs: $0.number("carbs"), fat: $0.number("fat"))
        }
        let basics = await RFFoodLibrary.shared.named(Self.basics)
        var seen = Set<String>()
        foods = (FoodCore.usual(eaten, meal: meal).map(RFStageFood.eaten) + own.map(RFStageFood.own) + basics).filter { seen.insert($0.name.lowercased()).inserted }
        // A position given before the row has its size is ignored, so it is set right after.
        try? await Task.sleep(for: .milliseconds(60)); if current == nil { current = foods.first?.id }
    }
    private func choose(_ f: RFStageFood) {
        query = ""; searching = false
        foods.removeAll { $0.id == f.id }; foods.insert(f, at: 0); current = nil
        Task { try? await Task.sleep(for: .milliseconds(60)); current = f.id }
    }
    private func returned() {
        if let scan { self.scan = nil; Task { await scanned(scan.code, scan.photo) } }
        if let shot { self.shot = nil; Task {
            if await RFFoodPhoto.keep(shot.image, for: shot.name) { photos += 1 } else { note = "Auf dem Foto war kein Essen klar zu erkennen. Versuche es mit ruhigem Hintergrund." }
        } }
    }
    private func scanned(_ text: String, _ photo: UIImage?) async {
        guard let code = FoodCore.productNumber(text) else {
            note = "Das ist kein gültiger Lebensmittel-Code. Prüfe die Nummer oder nimm den Strichcode auf der Packung."; return
        }
        let found: RFStageFood?
        if let mine = own.first(where: { FoodCore.productNumber($0.string("barcode")) == code }) { found = .own(mine) } else { found = await RFFoodLibrary.shared.product(code) }
        guard let found else {
            unknown = String(code); return
        }
        choose(found)
        if let photo, RFFoodPhoto.image(found.name) == nil, await RFFoodPhoto.keep(photo, for: found.name) { photos += 1 }
    }
}

/// The food on smoked glass. The pictures of the app carry their own plate; a photo of one's own, or no photo, gets it drawn.
struct RFFoodPicture: View {
    let name: String
    /// Changes when the user takes or removes a photo.
    let version: Int
    var small = false
    /// Grows with the portion.
    var swell: CGFloat = 1
    var body: some View {
        if let image = RFFoodPhoto.image(name), small || !RFFoodPhoto.hasOwn(name) {
            Image(uiImage: image).resizable().scaledToFit().scaleEffect(swell)
                .shadow(color: .black.opacity(small ? 0 : 0.5), radius: 18, y: 14)
                .frame(maxWidth: .infinity, maxHeight: .infinity).accessibilityHidden(true)
        } else {
            GeometryReader { geo in
                let side = min(geo.size.width, geo.size.height)
                ZStack {
                    RFGlassPlate(rim: small ? 1 : 2).frame(width: side, height: side * 0.7)
                    if let image = RFFoodPhoto.image(name) {
                        Image(uiImage: image).resizable().scaledToFit().shadow(color: .black.opacity(0.55), radius: 14, y: 10).frame(width: side * 0.76, height: side * 0.72).offset(y: -side * 0.08)
                    } else {
                        Image(systemName: "fork.knife").font(.system(size: side * 0.24, weight: .light)).foregroundStyle(RFGlassPlate.gold)
                    }
                }.scaleEffect(swell).frame(width: geo.size.width, height: geo.size.height)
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
