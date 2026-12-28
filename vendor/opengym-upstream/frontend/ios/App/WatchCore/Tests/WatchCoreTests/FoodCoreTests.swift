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
    func testWordsAreSafe() {
        XCTAssertEqual(FoodCore.words("Jogh\"urt* 0% OR (Rüebli)"), ["jogh", "urt", "0", "or", "rüebli"])
        XCTAssertEqual(FoodCore.words("  -- "), [])
    }
}
