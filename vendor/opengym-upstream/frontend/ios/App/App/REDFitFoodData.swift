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
    /// Per 100 g; nil when the source does not say.
    var sugar: Double?, fibre: Double?, saturated: Double?, salt: Double?
    var id: String { "\(name.lowercased())|\(detail.lowercased())" }
    /// "Hühnerei" for "Hühnerei, ganz, festgekocht".
    var short: String { String(name.prefix { $0 != "," && $0 != "(" }).trimmingCharacters(in: .whitespaces) }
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
        guard sqlite3_prepare_v2(db, "SELECT f.name,f.extra,f.kcal,f.protein,f.carbs,f.fat,f.code,f.rank,f.sugar,f.fibre,f.saturated,f.salt " + sql, -1, &statement, nil) == SQLITE_OK else { return [] }
        defer { sqlite3_finalize(statement) }
        bind(statement)
        var out: [(RFStageFood, Int64, String)] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            let name = String(cString: sqlite3_column_text(statement, 0))
            let extra = sqlite3_column_text(statement, 1).map { String(cString: $0) } ?? ""
            let code = sqlite3_column_type(statement, 6) == SQLITE_NULL ? nil : sqlite3_column_int64(statement, 6)
            func n(_ i: Int32) -> Double { sqlite3_column_double(statement, i) }
            func maybe(_ i: Int32) -> Double? { sqlite3_column_type(statement, i) == SQLITE_NULL ? nil : n(i) }
            out.append((RFStageFood(name: name, detail: code == nil ? "" : extra, kcal: n(2), protein: n(3), carbs: n(4), fat: n(5), code: code, grams: RFFoodPhoto.portion(name), sugar: maybe(8), fibre: maybe(9), saturated: maybe(10), salt: maybe(11)), sqlite3_column_int64(statement, 7), extra))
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
    enum Place { case plate, bowl, drink }
    /// The usual portion and the kitchen measure of a food. `single`: the picture shows one piece, so two pieces show twice.
    struct Row { let file: String, grams: Double, each: Double, one: String, many: String, place: Place, single: Bool, words: [String], not: [String] }
    private static func r(_ file: String, _ grams: Double, _ each: Double, _ one: String, _ many: String, _ words: [String], _ place: Place = .plate, single: Bool = false, not: [String] = []) -> Row {
        Row(file: file, grams: grams, each: each, one: one, many: many, place: place, single: single, words: words, not: not)
    }
    /// Words: `x` the word itself, `x*` its beginning, `*x` its end.
    private static let table: [Row] = [
        r("oats", 60, 10, "Esslöffel", "Esslöffel", ["haferfl*", "hafer", "*haferflocken"], .bowl),
        r("oats", 300, 300, "Schale", "Schalen", ["haferbrei", "porridge", "oatmeal"], .bowl),
        r("yogurt-berry", 180, 180, "Becher", "Becher", ["erdbeerjoghurt", "beerenjoghurt", "fruchtjoghurt"], .bowl, single: true),
        r("yogurt", 180, 180, "Becher", "Becher", ["*joghurt", "*jogurt", "*yogurt", "*yoghurt", "yogourt", "yaourt", "skyr"], .bowl, single: true),
        r("cottage", 150, 30, "Esslöffel", "Esslöffel", ["*quark", "sere", "huttenkase", "cottage", "frischkase"], .bowl),
        r("soup", 300, 300, "Teller", "Teller", ["kurbissuppe", "karottensuppe", "gemusesuppe"], .bowl),
        r("icecream", 120, 60, "Kugel", "Kugeln", ["glace", "eis", "rahmglace", "vanilleglace"], .bowl),
        r("fruitsalad", 200, 200, "Schale", "Schalen", ["fruchtsalat"], .bowl),
        r("water", 250, 250, "Glas", "Gläser", ["wasser", "trinkwasser", "mineralwasser"], .drink, single: true),
        r("milk", 200, 200, "Glas", "Gläser", ["milch", "vollmilch", "magermilch", "drinkmilch", "lait"], .drink, single: true),
        r("juice", 250, 250, "Glas", "Gläser", ["orangensaft", "*orangensaft", "multivitaminsaft"], .drink, single: true),
        r("applejuice", 250, 250, "Glas", "Gläser", ["apfelsaft", "*apfelsaft", "apfelschorle", "apfelwein"], .drink, single: true),
        r("cola", 330, 330, "Glas", "Gläser", ["cola", "colagetrank", "coca", "pepsi"], .drink, single: true),
        r("icedtea", 330, 330, "Glas", "Gläser", ["eistee", "*eistee"], .drink, single: true),
        r("beer", 330, 330, "Glas", "Gläser", ["bier", "lagerbier", "weissbier", "weizenbier", "*kornbier"], .drink, single: true),
        r("wine", 100, 100, "Glas", "Gläser", ["rotwein"], .drink, single: true),
        r("tea", 200, 200, "Tasse", "Tassen", ["tee", "schwarztee", "fruchtetee", "krautertee"], .drink, single: true),
        r("espresso", 40, 40, "Tasse", "Tassen", ["espresso", "ristretto"], .drink, single: true),
        r("coffee", 200, 200, "Tasse", "Tassen", ["kaffee", "cappuccino", "latte", "milchkaffee"], .drink, single: true),
        r("smoothie", 250, 250, "Glas", "Gläser", ["smoothie"], .drink, single: true),
        r("shake", 300, 300, "Glas", "Gläser", ["proteinshake", "schokodrink", "schokoladenmilch", "schokomilch"], .drink, single: true),
        r("salmon", 150, 150, "Filet", "Filets", ["lachs", "lachsfilet", "saumon", "salmon", "*lachs"], single: true),
        r("tuna", 120, 120, "Portion", "Portionen", ["thunfisch", "thon", "tuna"]),
        r("prawns", 100, 100, "Portion", "Portionen", ["crevetten", "crevette", "garnele", "garnelen", "shrimps"]),
        r("rice", 200, 60, "Kelle", "Kellen", ["reis", "riz", "rice", "basmatireis", "*reis"]),
        r("omelette", 120, 120, "Omelette", "Omeletten", ["omelett*", "ruhrei", "ruhreier"], single: true),
        r("egg-pan", 60, 60, "Spiegelei", "Spiegeleier", ["spiegelei", "spiegeleier"], single: true),
        r("eggs", 60, 60, "Ei", "Eier", ["ei", "eier", "huhnerei", "huhnereier", "oeuf", "oeufs", "eggs"], single: true),
        r("steak", 180, 180, "Stück", "Stücke", ["steak", "*steak", "entrecote", "rindsfilet", "rindfleisch", "rind"], single: true),
        r("meatballs", 120, 30, "Stück", "Stücke", ["hackballchen", "fleischballchen", "kottbullar", "hacktatschli"]),
        r("sausage", 130, 130, "Wurst", "Würste", ["bratwurst", "*bratwurst", "cervelat", "wurst", "wienerli"]),
        r("spaghetti", 200, 70, "Kelle", "Kellen", ["spaghetti", "bolognese"]),
        r("pasta", 200, 70, "Kelle", "Kellen", ["pasta", "teigwaren", "nudeln", "penne", "tagliatelle", "*nudeln"]),
        r("lasagna", 300, 300, "Stück", "Stücke", ["lasagne", "lasagna"], single: true),
        r("chicken", 150, 150, "Stück", "Stücke", ["poulet", "pouletbrust*", "huhn", "hahnchen*", "pouletschnitzel", "chicken", "pouletgeschnetzeltes", "truthahn", "trutenbrust"], single: true),
        r("burger", 220, 220, "Burger", "Burger", ["*burger"], single: true), r("hotdog", 150, 150, "Hotdog", "Hotdogs", ["hotdog"], single: true),
        r("taco", 150, 150, "Taco", "Tacos", ["taco", "tacos"], single: true), r("pizza", 350, 350, "Pizza", "Pizzen", ["pizza"], single: true),
        r("sandwich", 180, 180, "Sandwich", "Sandwiches", ["sandwich", "*sandwich"], single: true), r("wrap", 200, 200, "Wrap", "Wraps", ["wrap", "wraps"], single: true),
        r("pancakes", 120, 40, "Stück", "Stücke", ["pancake", "pancakes", "pfannkuchen"]),
        r("fries", 150, 150, "Portion", "Portionen", ["pommes", "frites"]),
        r("mash", 200, 70, "Kelle", "Kellen", ["kartoffelstock", "kartoffelpuree"]),
        r("potatoes", 200, 70, "Kartoffel", "Kartoffeln", ["kartoffel", "kartoffeln", "pellkartoffeln", "geschwellti"]),
        r("ham", 60, 20, "Scheibe", "Scheiben", ["schinken", "*schinken", "jambon"]),
        r("mozzarella", 60, 20, "Scheibe", "Scheiben", ["mozzarella"]),
        r("cheese", 40, 40, "Stück", "Stücke", ["kase", "emmentaler", "gruyere", "appenzeller", "tilsiter", "fromage", "hartkase", "halbhartkase"], single: true),
        r("tofu", 120, 120, "Portion", "Portionen", ["tofu"]), r("lentils", 150, 60, "Kelle", "Kellen", ["linse", "linsen", "lentilles"]),
        r("broccoli", 150, 150, "Portion", "Portionen", ["broccoli", "brokkoli", "brocoli"]), r("cauliflower", 150, 150, "Portion", "Portionen", ["blumenkohl"]),
        r("spinach", 150, 150, "Portion", "Portionen", ["spinat"]), r("peas", 100, 20, "Esslöffel", "Esslöffel", ["erbse", "erbsen"]), r("corn", 100, 20, "Esslöffel", "Esslöffel", ["mais", "zuckermais"]),
        r("beans", 150, 150, "Portion", "Portionen", ["bohnen", "gartenbohne", "buschbohne"]), r("mushrooms", 100, 100, "Portion", "Portionen", ["champignon", "champignons", "pilze", "zuchtchampignon"]),
        r("cucumber", 100, 100, "Portion", "Portionen", ["gurke", "gurken", "salatgurke"]),
        r("carrot", 100, 70, "Karotte", "Karotten", ["karotte", "karotten", "ruebli", "rubli", "mohre", "mohren", "carottes"]),
        r("pepper", 120, 120, "Peperoni", "Peperoni", ["peperoni", "paprika"]), r("zucchini", 150, 150, "Portion", "Portionen", ["zucchini", "zucchetti", "courgette"]),
        r("tomatoes", 120, 100, "Tomate", "Tomaten", ["tomate", "tomaten", "tomates", "cherrytomaten"]), r("salad", 100, 50, "Handvoll", "Handvoll", ["salat", "blattsalat", "kopfsalat", "*salat"]),
        r("avocado", 80, 80, "Hälfte", "Hälften", ["avocado", "avocados"], single: true), r("banana", 120, 120, "Banane", "Bananen", ["banane", "bananen", "banana", "bananes"], single: true),
        r("apple", 150, 150, "Apfel", "Äpfel", ["apfel", "pomme"], single: true), r("pear", 160, 160, "Birne", "Birnen", ["birne", "birnen"], single: true), r("mango", 150, 150, "Hälfte", "Hälften", ["mango"], single: true),
        r("kiwi", 75, 75, "Kiwi", "Kiwis", ["kiwi", "kiwis"], single: true), r("pineapple", 120, 40, "Stück", "Stücke", ["ananas"]), r("watermelon", 200, 200, "Schnitz", "Schnitze", ["wassermelone"], single: true),
        r("orange", 150, 150, "Orange", "Orangen", ["orange", "orangen", "mandarine", "clementine"], single: true), r("grapes", 120, 80, "Handvoll", "Handvoll", ["traube", "trauben", "weintrauben", "tafeltraube"]),
        r("strawberry", 125, 125, "Handvoll", "Handvoll", ["erdbeere", "erdbeeren", "fraises"]), r("raspberries", 125, 125, "Handvoll", "Handvoll", ["himbeere", "himbeeren"]),
        r("blueberries", 125, 125, "Handvoll", "Handvoll", ["heidelbeere", "heidelbeeren", "blaubeeren", "myrtilles"]),
        r("bread", 40, 40, "Scheibe", "Scheiben", ["brot", "*brot", "pain", "toast"], single: true), r("croissant", 60, 60, "Gipfeli", "Gipfeli", ["croissant", "gipfeli", "buttergipfel"], single: true),
        r("nuts", 30, 30, "Handvoll", "Handvoll", ["nusse", "mandel", "mandeln", "baumnuss", "baumnusse", "walnuss", "walnusse", "amandes"]), r("chocolate", 30, 10, "Stück", "Stücke", ["schokolade", "*schokolade", "chocolat"]),
        r("cookie", 30, 30, "Cookie", "Cookies", ["cookie", "cookies"], single: true), r("donut", 60, 60, "Donut", "Donuts", ["donut", "donuts"], single: true),
        r("cake", 90, 90, "Stück", "Stücke", ["schokoladenkuchen", "brownie"], single: true),
    ]
    /// Dishes and products with a picture of their own, looked up before the plain foods. `x` must be the first word and stand
    /// alone (in "Joghurt Honig" the honey is only the flavour), `!x` counts anywhere ("Paprika Chips"), `x+y` needs all its words.
    private static let dishes: [Row] = [
        r("chips", 30, 30, "Handvoll", "Handvoll", ["!*chips"]),
        r("bar", 35, 35, "Riegel", "Riegel", ["!*riegel"], single: true, not: ["kinder", "duplo", "glaceriegel", "schoko*", "chocolat*", "caramel*"]),
        r("ricecakes", 16, 8, "Waffel", "Waffeln", ["!*reiswaffel", "!*reiswaffeln", "!maiswaffel", "!maiswaffeln"]),
        r("cornflakes", 40, 40, "Schale", "Schalen", ["!cornflakes"], .bowl),
        r("bircher", 250, 250, "Schale", "Schalen", ["!birchermuesli", "!birchermusli", "bircher"], .bowl),
        r("muesli", 60, 10, "Esslöffel", "Esslöffel", ["!*muesli", "!*musli", "!granola"], .bowl),
        r("peanutbutter", 20, 20, "Esslöffel", "Esslöffel", ["!erdnussbutter", "!erdnussmus", "peanut+butter"], .bowl),
        r("honey", 20, 20, "Esslöffel", "Esslöffel", ["honig", "blutenhonig", "waldhonig", "bienenhonig"], .bowl),
        r("jam", 20, 20, "Esslöffel", "Esslöffel", ["!*konfiture", "!*marmelade", "confiture"], .bowl),
        r("hummus", 60, 20, "Esslöffel", "Esslöffel", ["!hummus", "!houmous"], .bowl),
        r("ketchup", 20, 20, "Esslöffel", "Esslöffel", ["!*ketchup"], .bowl), r("mayo", 15, 15, "Esslöffel", "Esslöffel", ["mayonnaise", "mayo"], .bowl),
        r("oil", 10, 10, "Esslöffel", "Esslöffel", ["ol", "olivenol", "rapsol", "sonnenblumenol", "erdnussol", "sesamol", "leinol", "distelol", "walnussol"], .bowl),
        r("pesto", 40, 15, "Esslöffel", "Esslöffel", ["pestosauce", "!pesto"], .bowl, not: ["rot", "rosso", "calabrese", "arrabbiata"]), r("guacamole", 60, 20, "Esslöffel", "Esslöffel", ["!guacamole"], .bowl),
        r("cream", 30, 15, "Esslöffel", "Esslöffel", ["rahm", "vollrahm", "halbrahm", "schlagrahm", "sahne", "schlagsahne"], .bowl),
        r("berries", 125, 125, "Handvoll", "Handvoll", ["beeren", "beerenmischung", "waldbeeren", "brombeere", "brombeeren"], .bowl),
        r("pudding", 125, 125, "Becher", "Becher", ["pudding+schokolade", "!schokoladenpudding", "!schokopudding", "schokoladencreme"], .bowl),
        r("tiramisu", 120, 120, "Portion", "Portionen", ["!tiramisu"], .bowl), r("pannacotta", 120, 120, "Portion", "Portionen", ["panna+cotta"], .bowl),
        r("sundae", 150, 150, "Portion", "Portionen", ["eisbecher", "coupe", "sundae"], .bowl),
        r("tomatosoup", 300, 300, "Teller", "Teller", ["!tomatensuppe", "!tomatencremesuppe"], .bowl),
        r("noodlesoup", 300, 300, "Teller", "Teller", ["!*nudelsuppe", "!huhnersuppe", "!pouletsuppe"], .bowl), r("ramen", 450, 450, "Schale", "Schalen", ["!ramen"], .bowl),
        r("chili", 300, 300, "Schale", "Schalen", ["chili+con", "chili+sin"], .bowl), r("curry", 350, 350, "Schale", "Schalen", ["!curry"], .bowl),
        r("risotto", 300, 300, "Teller", "Teller", ["!*risotto"], .bowl),
        r("maccheese", 300, 300, "Teller", "Teller", ["!alplermagronen", "mac+cheese", "macaroni+cheese"], .bowl),
        r("greeksalad", 250, 250, "Schale", "Schalen", ["griechischer+salat", "bauernsalat"], .bowl), r("friedrice", 300, 300, "Schale", "Schalen", ["nasi+goreng", "!bratreis"], .bowl),
        r("rivella", 330, 330, "Glas", "Gläser", ["!rivella"], .drink, single: true),
        r("orangesoda", 330, 330, "Glas", "Gläser", ["!fanta", "!orangina", "!orangenlimonade"], .drink, single: true),
        r("lemonsoda", 330, 330, "Glas", "Gläser", ["!sprite", "!citro", "limonade", "!zitronenlimonade"], .drink, single: true),
        r("whitewine", 100, 100, "Glas", "Gläser", ["wein+weiss", "weisswein", "prosecco", "champagner", "sekt"], .drink, single: true),
        r("hotchocolate", 200, 200, "Tasse", "Tassen", ["heisse+schokolade", "trinkschokolade"], .drink, single: true),
        r("greentea", 200, 200, "Tasse", "Tassen", ["gruntee", "gruner+tee", "tee+grun"], .drink, single: true),
        r("tomatojuice", 250, 250, "Glas", "Gläser", ["tomatensaft"], .drink, single: true),
        r("milkshake", 300, 300, "Glas", "Gläser", ["milchshake", "milkshake", "erdbeershake", "erdbeermilch"], .drink, single: true),
        r("sparkling", 250, 250, "Glas", "Gläser", ["mineralwasser+mit+kohlensaure", "sprudel"], .drink, single: true),
        r("cheese", 40, 40, "Stück", "Stücke", ["limburger", "freiburger"], single: true),
        r("popcorn", 20, 10, "Handvoll", "Handvoll", ["!popcorn"]),
        r("pretzel", 85, 85, "Brezel", "Brezeln", ["!*brezel", "!*brezeln", "bretzel"], single: true), r("crispbread", 20, 10, "Scheibe", "Scheiben", ["!knackebrot"]),
        r("gummies", 30, 30, "Handvoll", "Handvoll", ["!gummibonbon*", "!gummibar*", "!goldbaren"]),
        r("waffle", 75, 75, "Waffel", "Waffeln", ["waffel", "waffeln"], single: true), r("tart", 120, 120, "Stück", "Stücke", ["!apfelwahe", "!apfelkuchen", "!apfeltarte"], single: true),
        r("roesti", 200, 200, "Portion", "Portionen", ["!rosti"], single: true), r("schnitzel", 150, 150, "Stück", "Stücke", ["schnitzel", "wiener+schnitzel", "platzli+paniert"], single: true),
        r("whitefish", 150, 150, "Filet", "Filets", ["dorsch", "kabeljau", "seelachs", "pangasius", "zander", "zanderfilet", "eglifilet", "fischfilet", "scholle", "heilbutt", "seehecht"], single: true),
        r("gnocchi", 200, 200, "Portion", "Portionen", ["!gnocchi"]), r("ravioli", 200, 200, "Portion", "Portionen", ["!ravioli"]), r("falafel", 100, 25, "Stück", "Stücke", ["!falafel"]),
        r("sushi", 90, 30, "Stück", "Stücke", ["!sushi"]), r("kebab", 350, 350, "Kebab", "Kebabs", ["!kebab", "!kebap", "doner"], single: true), r("springrolls", 100, 50, "Rolle", "Rollen", ["!fruhlingsrolle", "!fruhlingsrollen"]),
        r("bacon", 30, 10, "Scheibe", "Scheiben", ["speck", "bratspeck", "bacon"]), r("salami", 30, 5, "Scheibe", "Scheiben", ["salami"]), r("butter", 10, 10, "Portion", "Portionen", ["butter", "kochbutter", "vorzugsbutter"]),
        r("feta", 50, 50, "Portion", "Portionen", ["feta", "fetakase", "schafkase", "kase+in+salzlake"]), r("olives", 30, 4, "Olive", "Oliven", ["olive", "oliven"]),
        r("asparagus", 150, 150, "Portion", "Portionen", ["spargel", "spargeln"]), r("onion", 80, 80, "Zwiebel", "Zwiebeln", ["zwiebel", "zwiebeln"]),
        r("eggplant", 150, 150, "Portion", "Portionen", ["aubergine", "auberginen"]), r("sweetpotato", 200, 200, "Süsskartoffel", "Süsskartoffeln", ["susskartoffel", "susskartoffeln"]),
        r("peach", 150, 150, "Pfirsich", "Pfirsiche", ["pfirsich", "pfirsiche", "nektarine", "nektarinen"], single: true), r("plums", 80, 40, "Zwetschge", "Zwetschgen", ["zwetschge", "zwetschgen", "pflaume", "pflaumen"]),
        r("cherries", 125, 125, "Handvoll", "Handvoll", ["kirsche", "kirschen"]), r("lemon", 100, 100, "Zitrone", "Zitronen", ["zitrone", "zitronen"]),
        r("melon", 200, 200, "Schnitz", "Schnitze", ["melone", "zuckermelone", "honigmelone"], single: true), r("fig", 100, 50, "Feige", "Feigen", ["feige", "feigen"]),
        r("dates", 30, 8, "Dattel", "Datteln", ["dattel", "datteln"]), r("raisins", 30, 10, "Esslöffel", "Esslöffel", ["rosine", "rosinen", "sultaninen"]),
        r("peanuts", 30, 30, "Handvoll", "Handvoll", ["erdnuss", "erdnusse", "peanuts"]),
    ]
    /// Everything after these words is an ingredient, not the food.
    private static let joins: Set = ["mit", "an", "auf", "aus", "in", "im", "und", "ohne", "fur", "nach", "avec", "with"]
    private static let notDishes = ["mais", "tortilla", "linsen", "banane", "bananen", "apfel", "kokos", "gemuse", "wurst", "pulver", "sauce", "teig", "paste", "gewurz", "aroma", "essig", "schale", "dip", "flips", "pizza", "burger", "wrap", "powder", "oil", "cups", "cookies", "peanuts", "pudding", "milch"]
    private static func matches(_ p: some StringProtocol, _ word: String) -> Bool {
        p.hasPrefix("*") ? word.hasSuffix(p.dropFirst()) : p.hasSuffix("*") ? word.hasPrefix(p.dropLast()) : word == p
    }
    private static func dish(_ all: [String]) -> Row? {
        let head = Array(all.prefix(1) + all.dropFirst().prefix { !joins.contains($0) })
        guard let first = head.first, !bases.contains(table.first { $0.words.contains { matches($0, first) } }?.file ?? "") else { return nil }
        func plain(_ word: String) -> Bool { !notDishes.contains { word.hasSuffix($0) } }
        return dishes.first { row in !(row.not.contains { p in all.contains { matches(p, $0) } }) && row.words.contains { p in
            if p.contains("+") {
                let parts = p.split(separator: "+")
                return parts[0] == first && parts.dropFirst().allSatisfy { part in all.prefix(8).contains { $0 == part } }
            }
            if p.hasPrefix("!") { return head.contains { matches(p.dropFirst(), $0) } && head.allSatisfy { plain($0) || matches(p.dropFirst(), $0) } }
            return matches(p, first) && head.dropFirst().allSatisfy { word in plain(word) && !others.contains { $0.count < 4 ? word == $0 : word.hasSuffix($0) } && !table.contains { $0.words.contains { matches($0, word) } } }
        } }
    }
    private static let others = ["waffel", "getrank", "drink", "kuchen", "torte", "sauce", "chips", "pulver", "riegel", "ol", "essig", "mehl", "suppe", "aroma", "mix", "cracker", "konfiture", "starke", "schale", "wein", "nektar", "zucker", "sirup", "dressing", "gratin", "paniermehl", "aufstrich", "cocktail", "hefe", "auflauf"]
    /// In "Banane Joghurt" the banana is only the flavour.
    private static let bases: Set = ["yogurt", "cottage", "icecream", "smoothie"]

    static func fold(_ text: String) -> String { text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "de_CH")).lowercased() }
    private static func row(_ name: String) -> Row? {
        let all = FoodCore.words(fold(name))
        if let row = dish(all) { return row }
        // The full name first: "Schokoladenkuchen" is a cake with its own picture, other cakes are not.
        if let first = all.first, let row = table.first(where: { $0.words.contains(first) }), all.count == 1 || first == "colagetrank" { return row }
        if all.prefix(2) == ["wein", "rot"] { return table.first { $0.file == "wine" } }
        guard !all.contains(where: { word in others.contains { $0.count < 4 ? word == $0 : word.hasSuffix($0) } }) else { return nil }
        let hits = all.prefix(2).compactMap { word in
            table.first { $0.words.contains { matches($0, word) } }
        }
        return hits.first { bases.contains($0.file) } ?? hits.first
    }
    /// Drinks without a picture stand beside the plate all the same.
    private static let glass = r("", 250, 250, "Glas", "Gläser", [], .drink)
    private static func drink(_ name: String) -> Bool {
        let all = FoodCore.words(fold(name)), drinks = ["rivella", "fanta", "sprite", "pepsi", "limonade", "getrank", "schorle", "nektar", "eistee", "bier", "wein", "saft", "bull"]
        return !dry(name) && !all.contains { $0.hasSuffix("pulver") || $0.hasSuffix("sauce") } && all.contains { word in drinks.contains { $0.count > 4 ? word.hasSuffix($0) : word == $0 } }
    }
    private static func dry(_ name: String) -> Bool { FoodCore.words(fold(name)).contains { ["trocken", "getrocknet", "gedorrt"].contains($0) } }
    /// Dry rice triples in the pot and dried fruit is light: their own measures, not those of the picture.
    static func info(_ name: String) -> Row? {
        guard let row = row(name) else { return drink(name) ? glass : nil }
        guard row.place != .bowl, dry(name) else { return row }
        let cooks = ["rice", "pasta", "spaghetti", "lentils"].contains(row.file)
        return Row(file: row.file, grams: cooks ? 75 : 30, each: cooks ? 75 : 30, one: cooks ? "Portion" : "Handvoll", many: cooks ? "Portionen" : "Handvoll", place: row.place, single: false, words: [], not: [])
    }
    static func portion(_ name: String) -> Double { info(name)?.grams ?? 100 }
    static func place(_ name: String) -> Place { info(name)?.place ?? .plate }
    /// How often the picture is shown: two eggs are two eggs, more rice is a bigger heap.
    static func copies(_ name: String, _ grams: Double) -> Int {
        guard let row = info(name), row.single else { return 1 }
        return min(4, max(1, Int((grams / row.each).rounded())))
    }
    static func amount(_ name: String, _ grams: Double) -> String {
        let row = info(name)
        return FoodCore.amount(grams, each: row?.each ?? 0, one: row?.one ?? "", many: row?.many ?? "", liquid: row?.place == .drink)
    }

    // Pictures the user took: cut out on the phone, kept on the phone.
    private static let folder = URL.applicationSupportDirectory.appending(path: "food-photos")
    private static func file(_ name: String) -> URL {
        folder.appending(path: SHA256.hash(data: Data(fold(name).utf8)).prefix(12).map { String(format: "%02x", $0) }.joined() + ".png")
    }
    @MainActor private static let cache: NSCache<NSString, UIImage> = { let c = NSCache<NSString, UIImage>(); c.countLimit = 60; return c }()
    static func hasOwn(_ name: String) -> Bool { FileManager.default.fileExists(atPath: file(name).path) }
    /// The plate itself, empty.
    @MainActor static var plate: UIImage? { picture("plate") }
    @MainActor private static func picture(_ file: String) -> UIImage? { Bundle.main.url(forResource: file, withExtension: "heic", subdirectory: "food").flatMap(load) }
    /// `copy`: the second egg lies there cut open.
    @MainActor static func image(_ name: String, copy: Int = 0) -> UIImage? {
        if hasOwn(name) { return load(file(name)) }
        guard let row = row(name) else { return nil }
        return copy % 2 == 1 && row.file == "eggs" ? picture("eggs-2") : picture(row.file)
    }
    @MainActor private static func load(_ url: URL) -> UIImage? {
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
