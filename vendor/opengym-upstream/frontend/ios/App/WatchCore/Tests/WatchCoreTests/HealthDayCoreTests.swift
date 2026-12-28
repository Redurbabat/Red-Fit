import XCTest
@testable import WatchCore

/// The rules of the Apple Health card: one source per night, one entry per session.
final class HealthDayCoreTests: XCTestCase {
    private var cal: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Zurich")!; return c }
    private let garmin = "com.garmin.connect.mobile"
    private func at(_ d: Int, _ h: Int, _ m: Int = 0, month: Int = 12) -> Date {
        cal.date(from: DateComponents(year: 2026, month: month, day: d, hour: h, minute: m))!
    }
    private func seg(_ a: Date, _ b: Date, _ s: HealthDayCore.Stage, _ src: String) -> HealthDayCore.SleepSegment { .init(start: a, end: b, stage: s, source: src) }

    func testNightCountsForTheDayItEndsOn() {
        XCTAssertEqual(HealthDayCore.nightDay(ending: at(10, 6, 30), calendar: cal), at(10, 0))
        XCTAssertEqual(HealthDayCore.nightDay(ending: at(9, 23, 30), calendar: cal), at(10, 0))
        XCTAssertEqual(HealthDayCore.nightDay(ending: at(10, 14), calendar: cal), at(10, 0))
    }

    func testStagesAddUpAndAwakeIsNotSleep() {
        let n = HealthDayCore.nights([
            seg(at(9, 23), at(10, 1), .core, garmin), seg(at(10, 1), at(10, 2), .deep, garmin),
            seg(at(10, 2), at(10, 2, 30), .awake, garmin), seg(at(10, 2, 30), at(10, 4), .rem, garmin),
        ], calendar: cal)
        XCTAssertEqual(n.count, 1)
        XCTAssertEqual(n[at(10, 0)]?.asleep, 4.5 * 3600)
        XCTAssertEqual(n[at(10, 0)]?.stages[.awake], 1800)
    }

    func testTwoSourcesAreNeverAddedAndStagesWin() {
        let n = HealthDayCore.nights([
            seg(at(9, 22), at(10, 8), .asleep, "com.apple.health"),
            seg(at(9, 23), at(10, 5), .core, garmin), seg(at(10, 5), at(10, 6), .deep, garmin),
        ], calendar: cal)
        XCTAssertEqual(n[at(10, 0)]?.asleep, 7 * 3600)
        XCTAssertEqual(n[at(10, 0)]?.source, garmin)
    }

    func testRepeatedAndOverlappingStretchesCountOnce() {
        let n = HealthDayCore.nights([
            seg(at(9, 23), at(10, 6), .asleep, garmin), seg(at(9, 23), at(10, 6), .asleep, garmin),
            seg(at(10, 1), at(10, 2), .deep, garmin),
        ], calendar: cal)
        XCTAssertEqual(n[at(10, 0)]?.asleep, 7 * 3600)
        XCTAssertEqual(n[at(10, 0)]?.stages[.deep], 3600)
        XCTAssertEqual(n[at(10, 0)]?.stages[.asleep], 6 * 3600)
    }

    func testOnlyAwakeIsNoNight() {
        XCTAssertTrue(HealthDayCore.nights([seg(at(10, 1), at(10, 2), .awake, garmin), seg(at(10, 3), at(10, 3), .deep, garmin)], calendar: cal).isEmpty)
    }

    func testDaysAcrossTheClockChange() {
        let d = HealthDayCore.days(3, until: at(26, 9, month: 10), calendar: cal)
        XCTAssertEqual(d, [at(24, 0, month: 10), at(25, 0, month: 10), at(26, 0, month: 10)])
    }

    func testSameSessionFromTwoAppsIsKeptOnceAsGarmins() {
        let out = HealthDayCore.workouts([
            .init(id: "s", start: at(10, 17, 59), end: at(10, 19, 5), source: "com.strava.stravaride"),
            .init(id: "g", start: at(10, 18), end: at(10, 19), source: garmin),
            .init(id: "g2", start: at(11, 18), end: at(11, 19), source: garmin),
        ])
        XCTAssertEqual(out.map(\.id), ["g2", "g"])
    }

    func testTheSameSessionSavedTwiceByOneAppCountsOnce() {
        let out = HealthDayCore.workouts([
            .init(id: "a", start: at(10, 18), end: at(10, 19), source: garmin),
            .init(id: "b", start: at(10, 18), end: at(10, 19), source: garmin),
            .init(id: "c", start: at(10, 18, 10), end: at(10, 18, 50), source: garmin),
        ])
        XCTAssertEqual(out.map(\.id), ["c", "a"])
    }

    func testOwnWorkoutsAreLeftOutWithTheTeamSuffixToo() {
        let out = HealthDayCore.workouts([
            .init(id: "a", start: at(10, 18), end: at(10, 19), source: "ch.redurbabat.redfit"),
            .init(id: "b", start: at(10, 18), end: at(10, 19), source: "ch.redurbabat.redfit.TEAM"),
        ])
        XCTAssertTrue(out.isEmpty)
    }

    func testSameNeedsMoreThanHalfOfTheShorter() {
        let a = DateInterval(start: at(10, 18), end: at(10, 19))
        XCTAssertTrue(HealthDayCore.same(a, DateInterval(start: at(10, 18, 20), end: at(10, 19, 30))))
        XCTAssertFalse(HealthDayCore.same(a, DateInterval(start: at(10, 18, 45), end: at(10, 20))))
        XCTAssertFalse(HealthDayCore.same(a, DateInterval(start: at(10, 20), end: at(10, 21))))
    }

    func testAveragesCountOnlyDaysWithAValue() {
        let now = at(20, 12), day = { (d: Int) in self.cal.startOfDay(for: self.at(d, 12)) }
        let daily = HealthDayCore.averages([day(19): 8000, day(20): 4000, day(1): 1], span: .twoWeeks, until: now, calendar: cal)
        XCTAssertEqual(daily.map(\.value), [8000, 4000])
        let monthly = HealthDayCore.averages([day(2): 100, day(19): 200], span: .year, until: now, calendar: cal)
        XCTAssertEqual(monthly.map(\.value), [150])
    }

    func testLooseNutrientsBecomeOneMeal() {
        let out = HealthDayCore.meals([
            .init(id: "k", source: "MCI", start: at(10, 12), name: "Reis", nutrient: .kcal, value: 350),
            .init(id: "p", source: "MCI", start: at(10, 12), name: "Reis", nutrient: .protein, value: 7),
            .init(id: "k2", source: "MCI", start: at(10, 12), name: "Poulet", nutrient: .kcal, value: 200),
            .init(id: "x", source: "Andere", start: at(10, 12), name: "Reis", nutrient: .kcal, value: 1),
            .init(id: "0", source: "MCI", start: at(10, 13), name: nil, nutrient: .fat, value: 0),
        ])
        XCTAssertEqual(out.count, 3)
        XCTAssertEqual(out.first { $0.id == "health:k" }?.values, [.kcal: 350, .protein: 7])
    }

    func testMealTypeComesFromTheHour() {
        XCTAssertEqual([7, 12, 16, 19, 23].map { HealthDayCore.mealType(at: at(10, $0), calendar: cal) },
                       ["Frühstück", "Mittagessen", "Snack", "Abendessen", "Snack"])
    }

    func testAveragesOfAnEarlierStretchAndTheCalmLine() {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "Europe/Zurich")!
        func d(_ m: Int, _ day: Int) -> Date { cal.date(from: DateComponents(year: 2025, month: m, day: day))! }
        let values = [d(9, 30): 999.0, d(10, 1): 100, d(10, 3): 300, d(11, 2): 500, d(12, 1): 999]
        let months = HealthDayCore.averages(values, from: d(10, 1), to: d(11, 30), unit: .month, calendar: cal)
        XCTAssertEqual(months.map(\.date), [d(10, 1), d(11, 1)]); XCTAssertEqual(months.map(\.value), [200, 500])
        let calm = HealthDayCore.smoothed([(d(10, 1), 1), (d(10, 2), 3), (d(10, 3), 5), (d(10, 4), 10)], window: 3)
        XCTAssertEqual(calm.map(\.value), [1, 2, 3, 6]); XCTAssertTrue(HealthDayCore.smoothed([], window: 7).isEmpty)
    }

    func testAnalyzerSaysOnlyWhatTheDaysShow() {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "Europe/Zurich")!
        // 1 December 2025 is a Monday.
        func d(_ day: Int) -> Date { cal.date(from: DateComponents(year: 2025, month: 12, day: day))! }
        var kcal: [Date: Double] = [:]
        for i in 1...14 { kcal[d(i)] = [1, 3, 5].contains(i) ? 3000 : 2000 }
        let out = AnalyzerCore.findings(kcal: kcal, protein: [d(1): 150, d(2): 100], proteinGoal: 147, training: [d(1), d(3), d(5)], days: 30, calendar: cal)
        XCTAssertEqual(out, [.trainingDays(1000), .weekend(-300), .protein(reached: 1, of: 14), .logged(14, of: 30)])
        XCTAssertEqual(AnalyzerCore.findings(kcal: [d(1): 2000], protein: [:], proteinGoal: 0, training: [d(1)], days: 7, calendar: cal), [.logged(1, of: 7)])
        XCTAssertEqual(AnalyzerCore.findings(kcal: [:], protein: [:], proteinGoal: 1, training: [], days: 7, calendar: cal), [])
    }
}
