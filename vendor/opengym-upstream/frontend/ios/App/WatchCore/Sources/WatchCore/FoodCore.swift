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
    /// The words of a search, safe to hand to the database.
    public static func words(_ text: String) -> [String] {
        text.lowercased().split { !$0.isLetter && !$0.isNumber }.prefix(6).map(String.init)
    }
}
private extension Character { var isASCIIDigit: Bool { ("0"..."9").contains(self) } }
