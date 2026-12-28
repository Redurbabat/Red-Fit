import XCTest
@testable import WatchCore

final class FoodCoreTests: XCTestCase {
    func testProductNumbers() {
        XCTAssertEqual(FoodCore.productNumber("7610097111072"), 7610097111072)
        XCTAssertEqual(FoodCore.productNumber(" 07610097111072 "), 7610097111072)
        XCTAssertEqual(FoodCore.productNumber("https://id.gs1.org/01/07610097111072/10/ABC?17=270101"), 7610097111072)
        XCTAssertEqual(FoodCore.productNumber("(01)07610097111072(17)270101"), 7610097111072)
        XCTAssertEqual(FoodCore.productNumber("012345678905"), 12345678905)
        XCTAssertEqual(FoodCore.productNumber("20000196"), FoodCore.productNumber("0000020000196"))
    }
    func testOtherCodesAreNoProducts() {
        for text in ["", "7610097111073", "https://example.com/menu", "WIFI:S:home;T:WPA;P:x;;", "https://id.gs1.org/01/abc", "0000000000000", "٧٦١٠٠٩٧١١١٠٧٢"] {
            XCTAssertNil(FoodCore.productNumber(text), text)
        }
    }
    func testUsualFoodsComeFirst() {
        func e(_ n: String, _ m: String, _ d: String, _ g: Double) -> FoodCore.Eaten { .init(name: n, meal: m, date: d, grams: g, kcal: g, protein: 0, carbs: 0, fat: 0) }
        let all = [e("Reis", "Mittagessen", "2026-12-01", 200), e("reis", "Mittagessen", "2026-12-03", 250), e("Skyr", "Frühstück", "2026-12-04", 300), e("Apfel", "Snack", "2026-12-05", 0)]
        XCTAssertEqual(FoodCore.usual(all, meal: "Mittagessen").map(\.grams), [250, 300])
        XCTAssertEqual(FoodCore.usual(all, meal: "Frühstück").map(\.name), ["Skyr", "reis"])
        XCTAssertEqual(FoodCore.usual(all, meal: "Snack", limit: 1).count, 1)
    }
    func testEarlierMealsBecomePlates() {
        func e(_ n: String, _ m: String, _ d: String, _ g: Double = 100) -> FoodCore.Eaten { .init(name: n, meal: m, date: d, grams: g, kcal: g, protein: 0, carbs: 0, fat: 0) }
        let all = [e("Reis", "Mittagessen", "2026-12-01"), e("Lachs", "Mittagessen", "2026-12-01"), e("lachs", "Mittagessen", "2026-12-03"), e("reis", "Mittagessen", "2026-12-03", 250),
                   e("Ei", "Mittagessen", "2026-12-02"), e("Skyr", "Frühstück", "2026-12-04"), e("Heute", "Mittagessen", "2026-12-05"), e("Total", "Mittagessen", "2026-12-04", 0)]
        let plates = FoodCore.plates(all, meal: "Mittagessen", before: "2026-12-05")
        XCTAssertEqual(plates.map { $0.map(\.name) }, [["lachs", "reis"], ["Ei"]])
        XCTAssertEqual(FoodCore.plates(all, meal: "Snack", before: "2026-12-05").count, 0)
    }
    func testFoodsStayOnThePlate() {
        for n in 0...9 {
            let s = FoodCore.spots(n)
            XCTAssertEqual(s.at.count, n)
            for p in s.at { XCTAssertLessThanOrEqual(hypot(p.x, p.y) + s.size / 2, 0.52, "\(n)") }
        }
    }
    func testAmountsReadLikeInTheKitchen() {
        XCTAssertEqual(FoodCore.amount(120, each: 60, one: "Ei", many: "Eier"), "2 Eier · 120 g")
        XCTAssertEqual(FoodCore.amount(65, each: 40, one: "Scheibe", many: "Scheiben"), "ca. 1½ Scheiben · 65 g")
        XCTAssertEqual(FoodCore.amount(30, each: 60, one: "Ei", many: "Eier"), "½ Ei · 30 g")
        XCTAssertEqual(FoodCore.amount(250, each: 250, one: "Glas", many: "Gläser", liquid: true), "1 Glas · 250 ml")
        XCTAssertEqual(FoodCore.amount(5, each: 60, one: "Ei", many: "Eier"), "5 g")
        XCTAssertEqual(FoodCore.amount(735, each: 10, one: "Esslöffel", many: "Esslöffel"), "735 g")
        XCTAssertEqual(FoodCore.amount(80, each: 0, one: "", many: ""), "80 g")
    }
    func testWordsAreSafe() {
        XCTAssertEqual(FoodCore.words("Jogh\"urt* 0% OR (Rüebli)"), ["jogh", "urt", "0", "or", "rüebli"])
        XCTAssertEqual(FoodCore.words("  -- "), [])
    }
}
