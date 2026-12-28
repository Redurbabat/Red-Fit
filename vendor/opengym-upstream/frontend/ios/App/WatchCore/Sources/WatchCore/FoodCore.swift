import Foundation

/// Pure rules of the food stage: which number a scanned code holds, and which foods come first.
public enum FoodCore {
    /// The product number in a barcode or in a QR code printed on food (GS1 Digital Link or element
    /// string). Nil for any other code: a menu link or a Wi-Fi code is no product.
    public static func productNumber(_ text: String) -> Int64? {
        let raw = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.allSatisfy(\.isASCIIDigit), [8, 12, 13, 14].contains(raw.count) { return checked(raw) }
        if let url = URLComponents(string: raw), url.scheme?.lowercased().hasPrefix("http") == true {
            let parts = url.path.split(separator: "/")
            guard let at = parts.firstIndex(where: { $0 == "01" || $0.lowercased() == "gtin" }), at + 1 < parts.count else { return nil }
            return checked(String(parts[at + 1]))
        }
        for lead in ["(01)", "]Q301", "]d201", "01"] where raw.hasPrefix(lead) {
            let digits = raw.dropFirst(lead.count).prefix(14)
            if digits.count == 14 { return checked(String(digits)) }
        }
        return nil
    }
    private static func checked(_ digits: String) -> Int64? {
        guard digits.allSatisfy(\.isASCIIDigit), (8...14).contains(digits.count) else { return nil }
        let d = (String(repeating: "0", count: 14 - digits.count) + digits).compactMap(\.wholeNumberValue)
        let sum = d.dropLast().enumerated().reduce(0) { $0 + $1.element * ($1.offset % 2 == 0 ? 3 : 1) }
        guard (10 - sum % 10) % 10 == d[13], let number = Int64(digits), number > 0 else { return nil }
        return number
    }

    public struct Eaten: Equatable, Sendable {
        public var name: String, meal: String, date: String
        public var grams: Double, kcal: Double, protein: Double, carbs: Double, fat: Double
        public init(name: String, meal: String, date: String, grams: Double, kcal: Double, protein: Double, carbs: Double, fat: Double) {
            self.name = name; self.meal = meal; self.date = date; self.grams = grams
            self.kcal = kcal; self.protein = protein; self.carbs = carbs; self.fat = fat
        }
    }
    /// What was eaten before, the most usual for this meal first; each food once, as it was logged last.
    public static func usual(_ eaten: [Eaten], meal: String, limit: Int = 20) -> [Eaten] {
        var last: [String: Eaten] = [:], score: [String: Int] = [:]
        for e in eaten where e.grams > 0 {
            let key = e.name.lowercased()
            score[key, default: 0] += e.meal == meal ? 3 : 1
            if last[key].map({ $0.date <= e.date }) ?? true { last[key] = e }
        }
        return last.sorted { a, b in
            let x = score[a.key] ?? 0, y = score[b.key] ?? 0
            return x != y ? x > y : a.value.date != b.value.date ? a.value.date > b.value.date : a.key < b.key
        }.prefix(limit).map(\.value)
    }
    /// Whole meals from earlier days, the latest first; the same foods again count once.
    public static func plates(_ eaten: [Eaten], meal: String, before day: String, limit: Int = 3) -> [[Eaten]] {
        var days: [String: [Eaten]] = [:]
        for e in eaten where e.meal == meal && e.date < day && e.grams > 0 { days[e.date, default: []].append(e) }
        var seen = Set<Set<String>>()
        return days.sorted { $0.key > $1.key }.map(\.value).filter { seen.insert(Set($0.map { $0.name.lowercased() })).inserted }.prefix(limit).map { $0 }
    }
    /// Where the foods lie on the plate, from its centre in shares of its width and height, and how wide each may be.
    public static func spots(_ count: Int) -> (at: [(x: Double, y: Double)], size: Double) {
        switch count {
        case ...0: return ([], 0)
        case 1: return ([(0, 0)], 0.5)
        case 2: return ([(-0.19, -0.03), (0.19, 0.03)], 0.38)
        case 3: return ([(-0.19, -0.15), (0.2, -0.12), (0, 0.17)], 0.35)
        case 4: return ([(-0.2, -0.17), (0.18, -0.2), (-0.16, 0.18), (0.21, 0.15)], 0.32)
        default:
            let ring = (0..<count - 1).map { i -> (x: Double, y: Double) in
                let turn = 2 * Double.pi * Double(i) / Double(count - 1) - .pi * 0.75
                return (0.27 * cos(turn), 0.27 * sin(turn))
            }
            return ([(0, 0)] + ring, count < 7 ? 0.27 : 0.22)
        }
    }
    /// "2 Eier · 120 g", "ca. 1½ Scheiben · 65 g", "1 Glas · 250 ml"; grams alone when no measure fits or nobody would count that far.
    public static func amount(_ grams: Double, each: Double, one: String, many: String, liquid: Bool = false) -> String {
        let weight = grams.formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "de_CH"))) + (liquid ? " ml" : " g")
        let halves = each > 0 ? (grams / each * 2).rounded() : 0
        guard halves >= 1, halves <= 24, !one.isEmpty else { return weight }
        let whole = Int(halves) / 2, half = Int(halves) % 2 == 1
        let count = (whole > 0 ? String(whole) : "") + (half ? "½" : "")
        return (abs(halves / 2 * each - grams) > 0.5 ? "ca. " : "") + count + " " + (halves <= 2 ? one : many) + " · " + weight
    }
    /// The words of a search, safe to hand to the database.
    public static func words(_ text: String) -> [String] {
        text.lowercased().split { !$0.isLetter && !$0.isNumber }.prefix(6).map(String.init)
    }
}
private extension Character { var isASCIIDigit: Bool { ("0"..."9").contains(self) } }
