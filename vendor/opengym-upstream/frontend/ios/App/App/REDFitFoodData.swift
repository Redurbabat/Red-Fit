import CryptoKit
import SQLite3
import SwiftUI
import Vision

/// One food as the stage shows it, whatever list it came from. Values are per 100 g.
struct RFStageFood: Identifiable, Equatable, Sendable {
    var name: String
    var detail = ""
    var kcal: Double, protein: Double, carbs: Double, fat: Double
    var code: Int64?
    var grams: Double
    var id: String { "\(name.lowercased())|\(detail.lowercased())" }
    static func own(_ r: RFRecord) -> RFStageFood {
        let name = r.string("name")
        return .init(name: name, kcal: r.number("kcal100"), protein: r.number("protein100"), carbs: r.number("carbs100"), fat: r.number("fat100"),
                     code: FoodCore.productNumber(r.string("barcode")), grams: RFFoodPhoto.portion(name))
    }
    static func eaten(_ e: FoodCore.Eaten) -> RFStageFood {
        let k = 100 / e.grams
        return .init(name: e.name, kcal: e.kcal * k, protein: e.protein * k, carbs: e.carbs * k, fat: e.fat * k, grams: e.grams)
    }
}

/// The food list inside the app (food/food.sqlite). It is only read, on the phone: no search and no
/// scanned code ever leaves it. Built by tools/food, sources in docs/FOOD-DATA.md.
actor RFFoodLibrary {
    static let shared = RFFoodLibrary()
    private var db: OpaquePointer?
    private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    private func open() -> OpaquePointer? {
        if db == nil, let url = Bundle.main.url(forResource: "food", withExtension: "sqlite", subdirectory: "food") {
            if sqlite3_open_v2("file:\(url.path(percentEncoded: true))?immutable=1", &db, SQLITE_OPEN_READONLY | SQLITE_OPEN_URI, nil) != SQLITE_OK { sqlite3_close(db); db = nil }
        }
        return db
    }
    private func rows(_ sql: String, _ bind: (OpaquePointer?) -> Void) -> [(food: RFStageFood, rank: Int64, extra: String)] {
        guard let db = open() else { return [] }
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT f.name,f.extra,f.kcal,f.protein,f.carbs,f.fat,f.code,f.rank " + sql, -1, &statement, nil) == SQLITE_OK else { return [] }
        defer { sqlite3_finalize(statement) }
        bind(statement)
        var out: [(RFStageFood, Int64, String)] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            let name = String(cString: sqlite3_column_text(statement, 0))
            let extra = sqlite3_column_text(statement, 1).map { String(cString: $0) } ?? ""
            let code = sqlite3_column_type(statement, 6) == SQLITE_NULL ? nil : sqlite3_column_int64(statement, 6)
            func n(_ i: Int32) -> Double { sqlite3_column_double(statement, i) }
            out.append((RFStageFood(name: name, detail: code == nil ? "" : extra, kcal: n(2), protein: n(3), carbs: n(4), fat: n(5), code: code, grams: RFFoodPhoto.portion(name)), sqlite3_column_int64(statement, 7), extra))
        }
        return out
    }
    func product(_ code: Int64) -> RFStageFood? {
        rows("FROM food f WHERE f.code=?1") { sqlite3_bind_int64($0, 1, code) }.first?.food
    }
    func named(_ names: [String]) -> [RFStageFood] {
        names.compactMap { name in rows("FROM words JOIN food f ON f.id=words.rowid WHERE words MATCH ?1 AND f.name=?2 AND f.code IS NULL") {
            sqlite3_bind_text($0, 1, Self.match(FoodCore.words(name)), -1, Self.transient)
            sqlite3_bind_text($0, 2, name, -1, Self.transient)
        }.first?.food }
    }
    /// Best first: the word itself before longer words, basic foods before products, then the best known.
    func search(_ text: String) -> [RFStageFood] {
        let words = FoodCore.words(text).map(RFFoodPhoto.fold)
        guard !words.isEmpty else { return [] }
        let found = rows("FROM words JOIN food f ON f.id=words.rowid WHERE words MATCH ?1 ORDER BY f.rank DESC LIMIT 300") { sqlite3_bind_text($0, 1, Self.match(words), -1, Self.transient) }
        func score(_ row: (food: RFStageFood, rank: Int64, extra: String)) -> Int {
            let name = FoodCore.words(RFFoodPhoto.fold(row.food.name)), extra = FoodCore.words(RFFoodPhoto.fold(row.extra))
let whole = words.allSatisfy { name.contains($0) || extra.contains($0) }
            var points = whole ? 4 : 0
            if let first = name.first { points += first == words[0] ? 2 : first.hasPrefix(words[0]) ? 1 : 0 }
            return row.food.code == nil ? points + 2 : points
        }
        var seen = Set<String>()
let ranked = found.map { (row: $0, points: score($0)) }.sorted { a, b in a.points != b.points ? a.points > b.points : a.row.rank > b.row.rank }
        return Array(ranked.map(\.row.food).filter { seen.insert($0.id).inserted }.prefix(50))
    }
    private static func match(_ words: [String]) -> String { words.map { "\"\($0)\"*" }.joined(separator: " ") }
}

/// Which picture belongs to a food. A wrong picture is worse than none, so only clear names match.
enum RFFoodPhoto {
    /// File, usual portion in grams, words: `x` the word itself, `x*` its beginning, `*x` its end.
    private static let table: [(file: String, grams: Double, words: [String])] = [
        ("oats", 60, ["haferfl*", "hafer", "haferbrei", "porridge", "oatmeal", "*haferflocken", "*muesli", "musli", "*musli", "granola"]),
        ("yogurt-berry", 180, ["erdbeerjoghurt", "beerenjoghurt", "fruchtjoghurt"]),
        ("yogurt", 180, ["*joghurt", "*jogurt", "*yogurt", "*yoghurt", "yogourt", "yaourt", "skyr"]),
        ("cottage", 150, ["*quark", "sere", "huttenkase", "cottage", "frischkase"]),
        ("milk", 200, ["milch", "vollmilch", "magermilch", "drinkmilch", "lait"]),
        ("salmon", 150, ["lachs", "lachsfilet", "saumon", "salmon", "*lachs"]),
        ("tuna", 120, ["thunfisch", "thon", "tuna"]),
        ("rice", 200, ["reis", "riz", "rice", "basmatireis", "*reis", "risotto"]),
        ("broccoli", 150, ["broccoli", "brokkoli", "brocoli"]),
        ("omelette", 120, ["omelett*", "ruhrei", "ruhreier"]),
        ("egg-pan", 60, ["spiegelei", "spiegeleier"]),
        ("eggs", 60, ["ei", "eier", "huhnerei", "huhnereier", "oeuf", "oeufs", "eggs"]),
        ("steak", 180, ["steak", "*steak", "entrecote", "rindsfilet", "rindfleisch", "rind"]),
        ("spaghetti", 200, ["spaghetti", "bolognese"]),
        ("pasta", 200, ["pasta", "teigwaren", "nudeln", "penne", "tagliatelle", "*nudeln"]),
        ("chicken", 150, ["poulet", "pouletbrust*", "huhn", "hahnchen*", "pouletschnitzel", "chicken", "pouletgeschnetzeltes", "truthahn", "trutenbrust"]),
        ("burger", 220, ["*burger"]), ("hotdog", 150, ["hotdog"]), ("taco", 150, ["taco", "tacos"]), ("pizza", 350, ["pizza"]),
        ("mash", 200, ["kartoffelstock", "kartoffelpuree"]),
        ("potatoes", 200, ["kartoffel", "kartoffeln", "pellkartoffeln", "geschwellti"]),
        ("ham", 60, ["schinken", "*schinken", "jambon"]),
        ("cheese", 40, ["kase", "emmentaler", "gruyere", "appenzeller", "tilsiter", "fromage", "hartkase", "halbhartkase"]),
        ("tofu", 120, ["tofu"]), ("lentils", 150, ["linse", "linsen", "lentilles"]), ("soup", 300, ["kurbissuppe", "karottensuppe", "gemusesuppe"]),
        ("carrot", 100, ["karotte", "karotten", "ruebli", "rubli", "mohre", "mohren", "carottes"]),
        ("pepper", 120, ["peperoni", "paprika"]), ("zucchini", 150, ["zucchini", "zucchetti", "courgette"]),
        ("tomatoes", 120, ["tomate", "tomaten", "tomates", "cherrytomaten"]), ("salad", 100, ["salat", "blattsalat", "kopfsalat", "*salat"]),
        ("avocado", 80, ["avocado", "avocados"]), ("banana", 120, ["banane", "bananen", "banana", "bananes"]), ("apple", 150, ["apfel", "pomme"]), ("mango", 150, ["mango"]),
        ("orange", 150, ["orange", "orangen", "mandarine", "clementine"]), ("grapes", 120, ["traube", "trauben", "weintrauben"]),
        ("strawberry", 125, ["erdbeere", "erdbeeren", "fraises"]), ("blueberries", 125, ["heidelbeere", "heidelbeeren", "blaubeeren", "myrtilles"]), ("fruitsalad", 200, ["fruchtsalat"]),
        ("bread", 80, ["brot", "*brot", "pain", "toast"]), ("croissant", 60, ["croissant", "gipfeli", "buttergipfel"]),
        ("nuts", 30, ["nusse", "mandel", "mandeln", "baumnuss", "baumnusse", "walnuss", "walnusse", "amandes"]), ("chocolate", 30, ["schokolade", "*schokolade", "chocolat"]),
        ("juice", 250, ["orangensaft"]), ("coffee", 200, ["kaffee", "cappuccino", "latte", "milchkaffee"]),
        ("shake", 300, ["proteinshake", "schokodrink", "schokoladenmilch", "schokomilch"]), ("cookie", 30, ["cookie", "cookies"]), ("donut", 60, ["donut", "donuts"]),
        ("cake", 90, ["schokoladenkuchen", "brownie"]), ("icecream", 120, ["glace", "eis", "rahmglace", "vanilleglace"]),
    ]
    private static let others = ["waffel", "getrank", "drink", "kuchen", "torte", "sauce", "chips", "pulver", "riegel", "ol", "essig", "mehl", "suppe", "aroma", "mix", "cracker", "konfiture", "starke", "schale", "wein", "nektar", "zucker", "sirup", "dressing", "gratin", "paniermehl", "aufstrich"]

    static func fold(_ text: String) -> String { text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "de_CH")).lowercased() }
    private static func row(_ name: String) -> (file: String, grams: Double, words: [String])? {
        let all = FoodCore.words(fold(name))
        // The full name first: "Schokoladenkuchen" is a cake with its own picture, other cakes are not.
        if let first = all.first, let row = table.first(where: { $0.words.contains(first) }), all.count == 1 { return row }
        guard !all.contains(where: { word in others.contains { $0.count < 4 ? word == $0 : word.hasSuffix($0) } }) else { return nil }
        for word in all.prefix(2) {
            for row in table where row.words.contains(where: { p in
                p.hasPrefix("*") ? word.hasSuffix(p.dropFirst()) : p.hasSuffix("*") ? word.hasPrefix(p.dropLast()) : word == p
            }) { return row }
        }
        return nil
    }
    static func portion(_ name: String) -> Double { row(name)?.grams ?? 100 }

    // Pictures the user took: cut out on the phone, kept on the phone.
    private static let folder = URL.applicationSupportDirectory.appending(path: "food-photos")
    private static func file(_ name: String) -> URL {
        folder.appending(path: SHA256.hash(data: Data(fold(name).utf8)).prefix(12).map { String(format: "%02x", $0) }.joined() + ".png")
    }
    @MainActor private static let cache: NSCache<NSString, UIImage> = { let c = NSCache<NSString, UIImage>(); c.countLimit = 40; return c }()
    static func hasOwn(_ name: String) -> Bool { FileManager.default.fileExists(atPath: file(name).path) }
    @MainActor static func image(_ name: String) -> UIImage? {
        let own = hasOwn(name)
        guard let url = own ? file(name) : row(name).flatMap({ Bundle.main.url(forResource: $0.file, withExtension: "heic", subdirectory: "food") }) else { return nil }
        if let hit = cache.object(forKey: url.path as NSString) { return hit }
        guard let image = UIImage(contentsOfFile: url.path) else { return nil }
        cache.setObject(image, forKey: url.path as NSString); return image
    }
    @MainActor static func remove(_ name: String) { try? FileManager.default.removeItem(at: file(name)); cache.removeAllObjects() }
    /// Lifts the food off its background and keeps it. False when the photo shows no clear subject.
    @MainActor static func keep(_ photo: UIImage, for name: String) async -> Bool {
        guard let small = photo.preparingThumbnail(of: fit(photo.size, 1400))?.cgImage else { return false }
        let turn = CGImagePropertyOrientation(photo.imageOrientation), url = file(name)
        let done = await Task.detached(priority: .userInitiated) { () -> Bool in
            let request = VNGenerateForegroundInstanceMaskRequest(), handler = VNImageRequestHandler(cgImage: small, orientation: turn)
            guard (try? handler.perform([request])) != nil, let mask = request.results?.first, !mask.allInstances.isEmpty,
                  let buffer = try? mask.generateMaskedImage(ofInstances: mask.allInstances, from: handler, croppedToInstancesExtent: true) else { return false }
            let image = CIImage(cvPixelBuffer: buffer), k = min(1, 700 / max(image.extent.width, image.extent.height))
            let scaled = image.transformed(by: .init(scaleX: k, y: k))
            guard let cg = CIContext().createCGImage(scaled, from: scaled.extent), let png = UIImage(cgImage: cg).pngData() else { return false }
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            return (try? png.write(to: url, options: [.atomic, .completeFileProtection])) != nil
        }.value
        if done { cache.removeAllObjects() }
        return done
    }
    private static func fit(_ s: CGSize, _ side: CGFloat) -> CGSize { let k = min(1, side / max(s.width, s.height, 1)); return CGSize(width: s.width * k, height: s.height * k) }
}
private extension CGImagePropertyOrientation {
    init(_ o: UIImage.Orientation) {
        self = switch o { case .up: .up; case .down: .down; case .left: .left; case .right: .right; case .upMirrored: .upMirrored; case .downMirrored: .downMirrored; case .leftMirrored: .leftMirrored; case .rightMirrored: .rightMirrored; @unknown default: .up }
    }
}
