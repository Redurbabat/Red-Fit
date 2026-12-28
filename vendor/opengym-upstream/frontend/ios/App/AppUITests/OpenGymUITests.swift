import XCTest
import UIKit

/**
 * Walks the iPhone app the way someone new does and checks what only a real phone shows: that the
 * end of a rest still arrives as a notification once the app has left the screen (RestAlertPlugin),
 * that a sheet with a text field stays above the keyboard, and that the training reminder and the
 * missed-day nudge are really pending with iOS once switched on. Run by .github/workflows/ios.yml,
 * which adds this target to the project for the run only (ios/ci/add-ui-tests.rb). The run's
 * build carries no exercise media, so the screenshots it keeps show placeholders.
 */
final class OpenGymUITests: XCTestCase {
    let app = XCUIApplication()
    let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() {
        continueAfterFailure = false
    }

    override func record(_ issue: XCTIssue) {
        // This CI target uses only synthetic local data. Keep a useful native
        // hierarchy in its log when UIKit/bridge integration fails.
        print("REDFIT_NATIVE_FAILURE " + app.debugDescription)
        super.record(issue)
    }

    private func dockShot(_ dock: XCUIElement, _ name: String) {
        let image = XCUIScreen.main.screenshot().image
        let bounds = app.frame
        let rect = dock.frame.intersection(bounds)
        guard !rect.isEmpty, bounds.width > 0, bounds.height > 0, let source = image.cgImage else { return }
        // XCTest element frames are points; screenshot metadata does not always
        // carry the device's 2x/3x scale. Map the actual pixel dimensions explicitly.
        let scaleX = CGFloat(source.width) / bounds.width
        let scaleY = CGFloat(source.height) / bounds.height
        guard let crop = source.cropping(to: CGRect(
            x: (rect.minX - bounds.minX) * scaleX, y: (rect.minY - bounds.minY) * scaleY,
            width: rect.width * scaleX, height: rect.height * scaleY
        )) else { return }
        let attachment = XCTAttachment(image: UIImage(cgImage: crop))
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func tap(_ e: XCUIElement, _ what: String, timeout: TimeInterval = 15) {
        XCTAssertTrue(e.waitForExistence(timeout: timeout), "\(what) did not show up")
        e.tap()
    }

    private func button(startingWith prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    /**
     * Full Body A from the start chooser (views/Workout.jsx StartChooser). On a day the starter plan
     * schedules it (a Monday) it is today's plan, a card whose name is only a title and whose
     * button is "Start Full Body A"; on any other day it is a row under Other routines, tapped by
     * its name. Tapping the title on a Monday did nothing (CI 2026-10-26).
     */
    private func startFullBodyA() {
        let today = app.buttons["Start Full Body A"]
        let row = app.staticTexts["Full Body A"]
        XCTAssertTrue(row.waitForExistence(timeout: 15), "Full Body A did not show up")
        if today.exists { today.tap() } else { row.tap() }
    }

    /**
     * "Use on this device", until home shows. On a slow simulator the first tap can land while the
     * page is still starting and go nowhere. The first-start steps come right after the choice
     * (views/PermissionSteps.jsx): notifications (allowed here, and so is the system's question)
     * and, on an iPhone with Apple Health, the Health step (Continue, then Don't Allow in the iOS
     * sheet). Nothing is tapped twice and
     * nothing in the app is tapped while a system alert is up: a late alert used to swallow one
     * tap and pass the next one through to home underneath (CI 10-13, the gym card opened).
     */
    private func chooseLocal() {
        // RED Fit's enforced local-only boot can open Home directly. Older
        // installations may still show "Use on this device"; a fresh local
        // onboarding screen instead offers "RED Fit öffnen". All three paths
        // must be accepted without changing or clearing stored workout data.
        func dismissTour() {
            if app.staticTexts["Want a 1-minute tour?"].exists, app.buttons["Skip"].exists {
                app.buttons["Skip"].tap()
            }
        }
        let homeToday = app.webViews.firstMatch.buttons.matching(
            NSPredicate(format: "label BEGINSWITH[c] %@ OR label BEGINSWITH[c] %@", "Today", "Heute")
        ).firstMatch
        let legacyChoice = app.buttons["Use on this device"]
        let localOnlyChoice = app.buttons["RED Fit öffnen"]
        let deadline = Date().addingTimeInterval(100)
        while Date() < deadline {
            if systemAlertUp() { allowSystemAlert(within: 3) }
            dismissTour()
            if homeToday.exists { return }

            if localOnlyChoice.exists && localOnlyChoice.isHittable {
                localOnlyChoice.tap()
                passPermissionSteps()
            } else if legacyChoice.exists && legacyChoice.isHittable {
                legacyChoice.tap()
                passPermissionSteps()
            } else if app.staticTexts["Never miss the end of a rest"].exists
                        || app.staticTexts["Your workouts in Apple Health"].exists {
                passPermissionSteps()
            }
            dismissTour()
            if homeToday.waitForExistence(timeout: 2) { return }
        }
        shot("redfit-onboarding-failure")
        let snapshot = XCTAttachment(string: app.debugDescription)
        snapshot.name = "redfit-onboarding-accessibility"
        snapshot.lifetime = .keepAlways
        add(snapshot)
        XCTFail("Neither the local Home dashboard nor a usable first-run choice appeared")
    }

    private func systemAlertUp() -> Bool { springboard.alerts.firstMatch.exists }

    /**
     * Both first-start steps, whichever show, each with its one Continue (App Review 5.1.1(iv)):
     * notifications, then the system's own Allow (waited for up to 20 s, the simulator can be slow
     * to ask); Apple Health, then Don't Allow in the iOS sheet, which leaves it off. Done when neither step is on screen any more.
     */
    private func passPermissionSteps() {
        let notifications = app.staticTexts["Never miss the end of a rest"]
        let health = app.staticTexts["Your workouts in Apple Health"]
        var allowedNotifications = false, declinedHealth = false
        let until = Date().addingTimeInterval(60)
        guard notifications.waitForExistence(timeout: 8) || health.exists else { return }
        while Date() < until {
            if systemAlertUp() { allowSystemAlert(within: 20); sleep(1); continue }
            if notifications.exists {
                if !allowedNotifications {
                    shot("0-permission-step")
                    let next = app.buttons["Continue"]
                    if next.exists { next.tap(); allowedNotifications = true }
                    // The system asks next; give it time before looking at the page again.
                    _ = springboard.alerts.firstMatch.waitForExistence(timeout: 20)
                }
                sleep(1)
                continue
            }
            if health.exists {
                if !declinedHealth {
                    shot("0b-apple-health-step")
                    let next = app.buttons["Continue"]
                    if next.exists { next.tap(); declinedHealth = true }
                }
                // The Health sheet is the app's own window, not a springboard alert.
                let dont = app.buttons["Don't Allow"]
                if dont.waitForExistence(timeout: 10) { dont.tap() }
                sleep(1)
                continue
            }
            // Neither shows: the next step may still be coming (the page checks each one first).
            if !health.waitForExistence(timeout: 3) && !notifications.exists { return }
        }
    }

    private func allowSystemAlert(within seconds: Int) {
        let allow = springboard.alerts.buttons["Allow"]
        for _ in 0..<seconds {
            if allow.exists { allow.tap(); return }
            sleep(1)
        }
    }

    /** A switch on, for sure: tapped until it reads on, a system question answered in between. */
    private func switchOn(_ sw: XCUIElement, _ what: String) {
        XCTAssertTrue(sw.waitForExistence(timeout: 15), "no \(what) switch")
        for _ in 0..<6 {
            if systemAlertUp() { allowSystemAlert(within: 5) }
            if (sw.value as? String) == "1" { return }
            sw.tap()
            allowSystemAlert(within: 5)
            sleep(1)
        }
        XCTAssertEqual(sw.value as? String, "1", "the \(what) switch did not stay on")
    }

    /**
     * Smoke test for the REAL iOS 26 UIKit tab bar installed above the original
     * Capacitor WKWebView. A source-level check cannot detect an invisible or
     * untappable dock, a lost JavaScript route, or accidentally duplicated web views.
     * Run independently via AppUITests scheme / -only-testing (no real account).
     */
    func test0REDFitNativeTabBarKeepsOriginalNavigation() {
        guard #available(iOS 26.0, *) else { return }
        // This test verifies native navigation, not the optional HealthKit
        // authorization sheet. The app's narrowly scoped test launch argument
        // marks only the onboarding explanations as seen; OS permissions are
        // never granted or bypassed.
        app.launchArguments = ["-REDFitUITestSkipOnboardingPermissions", "-REDFitLegacyUITest"]
        app.launch()
        chooseLocal()
        // The first-run tour is a real modal, so finish its invitation before
        // interacting with the native peer navigation behind it.
        if app.staticTexts["Want a 1-minute tour?"].waitForExistence(timeout: 5) {
            tap(app.buttons["Skip"], "skip the optional introduction")
        }

        let dock = app.tabBars.matching(identifier: "redfit-system-tabbar").firstMatch
        XCTAssertTrue(dock.waitForExistence(timeout: 30), "native iPhone system tab bar is missing")
        let web = app.webViews.matching(identifier: "redfit-workout-webview").firstMatch
        XCTAssertTrue(web.waitForExistence(timeout: 20), "original workout web view is missing")
        let structure = app.staticTexts["redfit-native-structure"]
        XCTAssertTrue(structure.waitForExistence(timeout: 10), "native view structure probe is missing")
        XCTAssertEqual(structure.label, "webviews:1; native-tabs:5", "navigation must preserve one actual WKWebView")
        XCTAssertEqual(app.tabBars.count, 1, "exactly one real UIKit tab bar must own the dock")
        XCTAssertEqual(dock.buttons.count, 5, "all five native destinations must be accessible")
        // Crop only our native dock on an empty synthetic Home screen. The CI
        // may expose this crop, never an IPA, exercise media or personal records.
        dockShot(dock, "redfit-glass-home")

        // Every tab must navigate through the existing React Router, not just
        // change the native selected item. Headers are scoped to WKWebView
        // because the system tab bar also displays these tab titles.
        for (tab, header) in [("Plan", "Plan"), ("Stats", "Stats"), ("Exercises", "Exercises")] {
            tap(dock.buttons[tab], "native " + tab)
            XCTAssertTrue(web.staticTexts[header].waitForExistence(timeout: 20),
                "native " + tab + " did not open the original " + header + " page")
            XCTAssertEqual(structure.label, "webviews:1; native-tabs:5", "switching to " + tab + " replaced the web view")
        }
        tap(dock.buttons["Home"], "native Home")
        XCTAssertTrue(web.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Today")).firstMatch.waitForExistence(timeout: 20),
            "native Home did not restore the original dashboard")

        tap(dock.buttons["Start"], "native Start workout")
        XCTAssertTrue(web.staticTexts["Start workout"].waitForExistence(timeout: 20),
            "native Start did not open the original workout picker")
        XCTAssertEqual(structure.label, "webviews:1; native-tabs:5", "starting a workout must preserve WKWebView")
        shot("redfit-native-system-tabbar")
    }

    // XCTest runs a class's tests in name order: the keyboard check wants a plain home screen, and
    // this one leaves a workout running.
    func test2RestEndsWithANotificationInTheBackground() {
        app.launch()
        chooseLocal()
        shot("1-home")
        tap(app.buttons["Load starter plan"], "Load starter plan")
        tap(button(startingWith: "Full Body"), "the Full Body plan")
        tap(app.buttons["Choose a different workout"], "Choose a different workout")
        startFullBodyA()
        shot("2-workout")
        let tick = app.switches["Set 1 done"]
        tap(tick, "Set 1 done")
        // The first rest asks for notifications; on a slow simulator the question can take a while.
        let countdown = button(startingWith: "1:")
        let allow = springboard.alerts.buttons["Allow"]
        var counting = false
        for i in 0..<40 {
            if allow.exists { allow.tap() }
            if countdown.exists { counting = true; break }
            // A tap that did not tick (something moved under it): once more, never on a ticked set.
            if i == 4, (tick.value as? String) == "0" { tick.tap() }
            sleep(1)
        }
        if allow.waitForExistence(timeout: 2) { allow.tap() }
        if !counting {
            shot("3-no-countdown")
            let tree = XCTAttachment(string: app.debugDescription)
            tree.name = "app tree without a countdown"
            tree.lifetime = .keepAlways
            add(tree)
        }
        XCTAssertTrue(counting, "no rest countdown after a set")
        shot("3-rest")

        XCUIDevice.shared.press(.home)
        // The rest is 90 s; its end has to arrive on its own, with the app in the background.
        let banner = springboard.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS[c] %@", "Next set")).firstMatch
        let arrived = banner.waitForExistence(timeout: 120)
        shot("4-notification")
        XCTAssertTrue(arrived, "the end of the rest never arrived as a notification")
    }

    /**
     * The training reminder and the missed-day nudge reach iOS as pending local notifications:
     * a workout logged today (finished here, or the one test2 left running), the reminder and
     * the nudge switched on, and then iOS itself is asked what it holds for the app. The app
     * shows that only when launched with -OpenGymUITestPending (MainViewController.swift).
     * Reminder ids are 1000-1059 (one per planned day in 60), nudge ids 2000-2006
     * (lib/mobile.js); with a three-day plan and a workout today the week ahead always has both.
     */
    func test3ReminderAndNudgeArePendingNotifications() {
        app.launchArguments = ["-OpenGymUITestPending"]
        app.launch()
        let finish = app.buttons["Finish"]
        let resume = app.buttons["Resume"]
        let home = app.buttons["Log"]
        let local = app.buttons["Use on this device"]
        // One query for any of the four, waited on, rather than four polled every second: on a busy
        // simulator each poll is a whole snapshot of the app, and they ran past XCTest's limit (CI 10-13).
        let anyScreen = app.buttons.matching(NSPredicate(format: "label IN %@", ["Finish", "Resume", "Log", "Use on this device"])).firstMatch
        XCTAssertTrue(anyScreen.waitForExistence(timeout: 120), "the app never showed a screen")
        if local.exists { chooseLocal() }
        if !finish.exists && resume.exists { resume.tap() }
        if !finish.waitForExistence(timeout: 5) {
            // Nothing running (test2 failed early or ran alone): start one the way test2 does.
            XCTAssertTrue(home.waitForExistence(timeout: 30), "home did not show")
            if app.buttons["Load starter plan"].waitForExistence(timeout: 5) {
                tap(app.buttons["Load starter plan"], "Load starter plan")
                tap(button(startingWith: "Full Body"), "the Full Body plan")
            }
            tap(app.buttons["Choose a different workout"], "Choose a different workout")
            startFullBodyA()
            tap(app.switches["Set 1 done"], "Set 1 done")
            allowSystemAlert(within: 5)
        }
        tap(finish, "Finish")
        tap(button(startingWith: "Finish and save"), "Finish and save")
        // The summary is a centred card taller than the screen: its button is at the foot of the
        // card's own scroll, below what shows (CI 10-13: the tap landed under the card).
        let nice = app.buttons["Nice!"]
        XCTAssertTrue(nice.waitForExistence(timeout: 20), "Nice! (the summary) did not show up")
        let window = app.windows.firstMatch
        let bottom = window.frame.maxY - 80
        for _ in 0..<6 where nice.frame.maxY > bottom {
            // A drag in the middle of the card, upwards: scrolls the card, never dismisses it.
            window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65))
                .press(forDuration: 0.05, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)))
            sleep(1)
        }
        shot("6-summary")
        nice.tap()
        for _ in 0..<5 where nice.exists { sleep(1) }
        if nice.exists { nice.tap() }
        shot("6-finished")

        tap(button(startingWith: "Settings"), "Settings")
        tap(button(startingWith: "Reminders"), "Reminders")
        switchOn(app.switches["Workout day reminder"], "reminder")
        switchOn(app.switches["Nudge me when I skip a planned workout"], "nudge")
        shot("7-reminders-on")

        // The store reschedules on its next save; poll what iOS holds until both kinds are there.
        let probe = app.staticTexts["og-pending-notifications"]
        XCTAssertTrue(probe.waitForExistence(timeout: 20), "the pending-notifications probe is missing")
        var ids: [Int] = []
        for _ in 0..<45 {
            ids = probe.label.replacingOccurrences(of: "pending:", with: "").split(separator: ",").compactMap { Int($0) }
            if ids.contains(where: { (1000...1059).contains($0) }) && ids.contains(where: { (2000...2006).contains($0) }) { break }
            sleep(1)
        }
        let pending = XCTAttachment(string: probe.label)
        pending.name = "pending notifications"
        pending.lifetime = .keepAlways
        add(pending)
        XCTAssertTrue(ids.contains(where: { (1000...1059).contains($0) }), "no training reminder pending: \(probe.label)")
        XCTAssertTrue(ids.contains(where: { (2000...2006).contains($0) }), "no missed-day nudge pending: \(probe.label)")
    }

    func test1WeighInSheetStaysAboveTheKeyboard() {
        app.launch()
        chooseLocal()
        tap(app.buttons["Log"], "Log (body weight)")
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 15), "no weight field")
        // The sheet slides in; wait until the field is where a finger can reach it.
        for _ in 0..<20 where !field.isHittable { usleep(500_000) }
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10), "no keyboard")
        shot("5-keyboard")
        let save = app.buttons["Save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5), "no Save button")
        let keyboardTop = app.keyboards.firstMatch.frame.minY
        XCTAssertLessThanOrEqual(save.frame.maxY, keyboardTop + 1, "Save sits under the keyboard")
    }
}

// Runs against the real SwiftUI surface and its original local JavaScript core.
// Use a dedicated synthetic Simulator; never seed or clear an owner's installation.
final class REDFitSwiftUIUITests: XCTestCase {
    let app = XCUIApplication()
    override func setUp() { continueAfterFailure = false; app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_CH", "-REDFitUITestSkipOnboardingPermissions"] }
    // The failing screen goes into the result bundle: CI runs xcodebuild -quiet, which drops prints.
    // Synthetic Simulator data only.
    override func record(_ issue: XCTIssue) {
        let tree = XCTAttachment(string: app.debugDescription); tree.name = "redfit-failure-tree"; tree.lifetime = .keepAlways; add(tree)
        shot("redfit-failure")
        super.record(issue)
    }
    private func shot(_ name: String) { let item = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); item.name = name; item.lifetime = .keepAlways; add(item) }
    private func waitForLabel(_ element: XCUIElement, _ label: String, timeout: TimeInterval = 10) -> Bool {
        XCTWaiter.wait(for: [expectation(for: NSPredicate(format: "label == %@", label), evaluatedWith: element)], timeout: timeout) == .completed
    }
    private func start() {
        app.launch()
        XCTAssertTrue(app.navigationBars["RED Fit"].waitForExistence(timeout: 45), "native Home never became ready")
        XCTAssertEqual(app.tabBars.count, 1)
    }
    /// Home is a stack of full-screen scenes: swipe one scene at a time until the element is on screen.
    private func swipeHome(to element: XCUIElement) {
        for _ in 0..<4 where !(element.exists && element.isHittable) {
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: 0.7))
            from.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: 0.2)))
            _ = element.waitForExistence(timeout: 1.5)
        }
    }
    func testNativeNavigationWaterAndColdRestart() {
        start()
        shot("redfit-swiftui-home")
        for (tab, title) in [("Training", "Training"), ("Ernährung", "Ernährung"), ("Analyzer", "Analyzer"), ("Mehr", "Mehr")] {
            app.tabBars.buttons[tab].tap()
            XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 10))
            shot("redfit-swiftui-" + title)
        }
        app.tabBars.buttons["Heute"].tap()
        // Home starts from a cached copy: count from the core's own value.
        XCTAssertTrue(app.staticTexts["Daten werden aktualisiert"].waitForNonExistence(timeout: 45), "core never became live")
        let water = app.buttons["redfit-add-water"]
        swipeHome(to: water)
        let total = app.staticTexts["redfit-water-total"]
        XCTAssertTrue(total.waitForExistence(timeout: 10))
        let expected = String((Int(total.value as? String ?? "0") ?? 0) + 250)
        XCTAssertTrue(water.waitForExistence(timeout: 10)); water.tap()
        XCTAssertTrue(NSPredicate(format: "value == %@", expected).evaluate(with: total) || XCTWaiter.wait(for: [expectation(for: NSPredicate(format: "value == %@", expected), evaluatedWith: total)], timeout: 10) == .completed)
        app.terminate(); start()
        swipeHome(to: total)
        XCTAssertTrue(total.waitForExistence(timeout: 10), "water total missing after cold restart")
        // The cached copy may be up to two seconds old; the core's durable value must follow.
        let durable = XCTWaiter.wait(for: [expectation(for: NSPredicate(format: "value == %@", expected), evaluatedWith: total)], timeout: 45)
        XCTAssertEqual(durable, .completed, "durable water entry lost after cold restart: \(String(describing: total.value))")
    }
    func testHomeDashboardShowsStreakGoalMealsAndWater() {
        start()
        XCTAssertTrue(app.otherElements["redfit-native-home"].firstMatch.waitForExistence(timeout: 10) || app.scrollViews.firstMatch.exists)
        XCTAssertTrue(app.staticTexts["redfit-home-greeting"].waitForExistence(timeout: 10), "greeting missing")
        XCTAssertTrue(app.buttons["redfit-streak"].waitForExistence(timeout: 10), "streak control missing")
        XCTAssertTrue(app.buttons["redfit-history"].exists, "calendar/history control missing")
        XCTAssertTrue(app.buttons["redfit-progress-photo"].exists, "progress photo card missing")
        XCTAssertTrue(app.descendants(matching: .any)["redfit-weekly-goal"].exists, "weekly goal missing")
        XCTAssertTrue(app.buttons["redfit-start-workout"].waitForExistence(timeout: 10), "start workout missing")
        swipeHome(to: app.buttons["redfit-meals-card"])
        XCTAssertTrue(app.buttons["redfit-meals-card"].waitForExistence(timeout: 10), "meals card missing")
        shot("redfit-swiftui-home-dashboard")
        app.buttons["redfit-history"].tap()
        XCTAssertTrue(app.navigationBars["Verlauf"].waitForExistence(timeout: 10))
        app.buttons["Fertig"].tap()
        app.buttons["redfit-meals-card"].tap()
        XCTAssertTrue(app.navigationBars["Ernährung"].waitForExistence(timeout: 10))
    }
    /// Apple Health on the Körper page, with the made-up numbers of a Debug build: connect, card, page, off, on again.
    func testAppleHealthCardAndPage() {
        app.launchArguments += ["-REDFitHealthDemo", "-redfit.health.connected", "NO"]
        start()
        openBody()
        let connect = app.buttons["redfit-health-connect"]
        XCTAssertTrue(connect.waitForExistence(timeout: 10), "connect button missing")
        scroll(to: connect); shot("redfit-health-1-connect")
        connect.tap()
        let open = app.buttons["redfit-health-open"]
        XCTAssertTrue(open.waitForExistence(timeout: 10), "card shows no data after connecting")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Ruhepuls: '")).firstMatch.exists)
        scroll(to: open); shot("redfit-health-2-card")
        open.tap()
        XCTAssertTrue(app.navigationBars["Erholung und Alltag"].waitForExistence(timeout: 10))
        sleep(2); shot("redfit-health-3-page")
        app.swipeUp(); sleep(2); shot("redfit-health-4-page")
        let off = app.buttons["redfit-health-disconnect"]
        scroll(to: off); shot("redfit-health-5-end")
        off.tap()
        XCTAssertTrue(connect.waitForExistence(timeout: 5), "switching off did not go back to the start")
        connect.tap()
        XCTAssertTrue(off.waitForExistence(timeout: 5), "connecting again failed")
    }
    func testMealsComeOverFromAppleHealth() {
        app.launchArguments += ["-REDFitHealthDemo"]
        start()
        app.tabBars.buttons["Ernährung"].tap()
        let add = app.buttons["redfit-add-Frühstück"]
        _ = add.waitForExistence(timeout: 5); shot("redfit-food-1-page")
        scroll(to: add); XCTAssertTrue(add.exists)
        let open = app.descendants(matching: .any)["redfit-meal-import"].firstMatch
        scroll(to: open); shot("redfit-food-2-meals"); open.tap()
        let search = app.buttons["redfit-meal-search"]
        XCTAssertTrue(search.waitForExistence(timeout: 5)); search.tap()
        let take = app.buttons["redfit-meal-take"]
        _ = take.waitForExistence(timeout: 10); scroll(to: take)
        XCTAssertTrue(take.exists); take.tap()
        XCTAssertTrue(app.staticTexts["redfit-meal-result"].waitForExistence(timeout: 15)); shot("redfit-food-3-import")
        app.navigationBars.buttons.firstMatch.tap()
        let history = app.descendants(matching: .any)["redfit-nutrition-history"].firstMatch
        XCTAssertTrue(history.waitForExistence(timeout: 5)); history.tap(); sleep(6); shot("redfit-food-4-history")
        for (key, look) in [("kcal", "Linie"), ("protein", "Kalender")] {
            let button = app.segmentedControls["redfit-history-\(key)-look"].buttons[look]
            scroll(to: button); button.tap()
            XCTAssertTrue(button.isSelected)
        }
        sleep(2); shot("redfit-food-5-looks")
        app.buttons["30 Tage"].firstMatch.tap(); sleep(2)
        let line = app.segmentedControls["redfit-history-kcal-look"]
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: app.frame.width * 0.8, dy: line.frame.maxY + 130)).tap()
        sleep(1); shot("redfit-food-6-month")
        let earlier = app.buttons["redfit-history-earlier"], range = app.staticTexts["redfit-history-range"].label
        if earlier.isEnabled { earlier.tap(); sleep(2); XCTAssertNotEqual(app.staticTexts["redfit-history-range"].label, range); shot("redfit-food-7-earlier") }
    }
    func testMealIsLoggedFromTheFoodStage() {
        start()
        app.tabBars.buttons["Ernährung"].tap()
        let add = app.buttons["redfit-add-Snack"]
        _ = add.waitForExistence(timeout: 5); scroll(to: add); add.tap()
        // Nothing was eaten before: the empty plate comes first. Every tap puts a food on it.
        let kcal = app.staticTexts["redfit-stage-kcal"], tiles = app.buttons.matching(identifier: "redfit-stage-tile"), log = app.buttons["redfit-stage-log"]
        XCTAssertTrue(tiles.firstMatch.waitForExistence(timeout: 10)); sleep(1); shot("redfit-stage-1-empty")
        XCTAssertFalse(log.exists)
        for n in 0..<3 { tiles.element(boundBy: n).tap() }
        XCTAssertTrue(kcal.waitForExistence(timeout: 5)); let before = kcal.label
        // Not the first one: its amount below is remembered and reaches the limit of 5 kg after many runs.
        tiles.element(boundBy: 1).tap(); sleep(1)
        XCTAssertNotEqual(kcal.label, before, "a second piece did not count"); shot("redfit-stage-2-plate")
        // The amount changes on the food itself, with all its values.
        app.buttons["redfit-stage-items"].tap(); let item = app.buttons.matching(identifier: "redfit-stage-item").firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5)); shot("redfit-stage-3-items"); item.tap()
        let detail = app.staticTexts["redfit-item-kcal"]
        XCTAssertTrue(detail.waitForExistence(timeout: 5)); sleep(1); let small = detail.label
        app.sliders["redfit-item-amount"].adjust(toNormalizedSliderPosition: 0.45)
        XCTAssertNotEqual(detail.label, small, "the amount did not change the calories"); shot("redfit-stage-4-detail")
        app.buttons["redfit-item-done"].tap(); XCTAssertTrue(detail.waitForNonExistence(timeout: 5)); app.buttons["redfit-stage-meal"].tap()
        // The search finds basic foods first and works without a network.
        let find = app.buttons["redfit-stage-find"], search = app.textFields["redfit-stage-search"]
        scroll(up: find); find.tap(); XCTAssertTrue(search.waitForExistence(timeout: 5)); search.tap(); search.typeText("orangensaft")
        let hit = app.buttons.matching(NSPredicate(format: "identifier == %@ AND label BEGINSWITH %@", "redfit-stage-result", "Orangensaft")).firstMatch
        XCTAssertTrue(hit.waitForExistence(timeout: 5)); sleep(1); shot("redfit-stage-5-search"); hit.tap()
        XCTAssertTrue(piece("Orangensaft").waitForExistence(timeout: 8)); sleep(1); shot("redfit-stage-6-drink")
        // A product by the number under its barcode, then one that is none, then one nobody knows.
        scan("7610097111072"); XCTAssertTrue(piece("Rivella").waitForExistence(timeout: 8)); sleep(1); shot("redfit-stage-7-scanned")
        scan("12345678"); let hint = app.alerts["Hinweis"]
        XCTAssertTrue(hint.waitForExistence(timeout: 8)); hint.buttons["OK"].tap(); sleep(1)
        scan("9999999999994"); let own = app.alerts.buttons["Selbst eintragen"]
        XCTAssertTrue(own.waitForExistence(timeout: 8)); shot("redfit-stage-8-unknown"); own.tap()
        XCTAssertTrue(app.textFields["redfit-food-name"].waitForExistence(timeout: 5)); app.buttons["Abbrechen"].firstMatch.tap()
        XCTAssertTrue(app.textFields["redfit-food-name"].waitForNonExistence(timeout: 8)); XCTAssertTrue(log.waitForExistence(timeout: 5)); sleep(1)
        XCTAssertTrue(log.isHittable); log.tap()
        XCTAssertTrue(log.waitForNonExistence(timeout: 10), "logging did not close the stage"); sleep(1); shot("redfit-stage-9-logged")
        XCTAssertFalse(app.alerts.firstMatch.exists)
        XCTAssertTrue(app.buttons["redfit-add-Snack"].isHittable, "the food page is not back")
        // On a later day the same meal lies ready and one tap serves it again.
        let later = app.buttons["Woche vor"]; scroll(up: later); later.tap(); scroll(to: add); add.tap()
        let past = app.buttons["redfit-stage-past-0"]
        XCTAssertTrue(past.waitForExistence(timeout: 10)); sleep(1); shot("redfit-stage-10-earlier"); past.tap()
        XCTAssertTrue(piece("Orangensaft").waitForExistence(timeout: 8)); sleep(1); shot("redfit-stage-11-again")
        app.buttons["redfit-stage-close"].tap(); XCTAssertTrue(kcal.waitForNonExistence(timeout: 5))
    }
    /// One product each from Migros, Coop and Aldi, found by the number under its barcode.
    func testScannedShopProducts() {
        start()
        app.tabBars.buttons["Ernährung"].tap()
        let add = app.buttons["redfit-add-Snack"]
        _ = add.waitForExistence(timeout: 5); scroll(to: add); add.tap()
        XCTAssertTrue(app.buttons["redfit-stage-scan"].waitForExistence(timeout: 10))
        for (code, name) in [("7613269872290", "Yogos"), ("7624841842280", "Skyr"), ("4061458278928", "Grießpudding")] {
            scan(code); XCTAssertTrue(piece(name).waitForExistence(timeout: 8), "\(code) is not \(name)"); sleep(1)
        }
        shot("redfit-shops")
    }
    private func piece(_ name: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "identifier == %@ AND label BEGINSWITH %@", "redfit-stage-piece", name)).firstMatch }
    private func scan(_ number: String) {
        app.buttons["redfit-stage-scan"].tap()
        let field = app.textFields["redfit-scan-number"]
        XCTAssertTrue(field.waitForExistence(timeout: 8))
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        if system.waitForExistence(timeout: 2) { system.buttons.element(boundBy: 0).tap() }
        field.tap(); field.typeText(number)
        // A busy simulator can swallow a key.
        if field.value as? String != number { field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: number.count)); field.typeText(number) }
        app.buttons["redfit-scan-search"].tap()
    }
    private func scroll(up element: XCUIElement) { for _ in 0..<5 where !element.isHittable { app.swipeDown() } }
    /// The body page lives behind the Analyzer tab.
    private func openBody() {
        app.tabBars.buttons["Analyzer"].tap()
        let year = app.buttons["1 Jahr"].firstMatch
        if year.waitForExistence(timeout: 10) { year.tap(); sleep(2); shot("redfit-analyzer-year") }
        let body = app.buttons["redfit-analyzer-body"]
        XCTAssertTrue(body.waitForExistence(timeout: 10))
        scroll(to: body); shot("redfit-analyzer-end"); body.tap()
        XCTAssertTrue(app.navigationBars["Körper"].waitForExistence(timeout: 10))
    }
    private func scroll(to element: XCUIElement) {
        for n in 0..<24 where !(element.exists && element.isHittable && element.frame.maxY < app.frame.height - 110) {
            // Far away: go fast. Close by: small steps, so it is not passed.
            // Lists drop rows that are off screen: after a while look on the way back up.
            if !element.exists { if n < 10 { app.swipeUp() } else { app.swipeDown(velocity: .slow) }; continue }
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)))
        }
    }
    /// The pages that are empty at the start show the drawn gorilla instead of a bare symbol.
    func testEmptyPagesShowTheGorilla() {
        app.launchArguments.append("-REDFitEmptyPages")
        start()
        app.tabBars.buttons["Ernährung"].tap()
        let list = app.buttons["Einkaufsliste"].firstMatch
        XCTAssertTrue(app.buttons["Woche vor"].waitForExistence(timeout: 10)); scroll(to: list); list.tap()
        XCTAssertTrue(app.staticTexts["Deine Einkaufsliste ist leer"].waitForExistence(timeout: 10)); sleep(1); shot("redfit-gorilla-shopping")
        // The bar folds up while scrolling; back at the top it is whole again.
        app.navigationBars.buttons.firstMatch.tap()
        let training = app.tabBars.buttons["Training"]
        for _ in 0..<6 where !(training.exists && training.isHittable) { app.swipeDown() }
        training.tap()
        let history = app.buttons["Trainingsverlauf"].firstMatch
        XCTAssertTrue(app.navigationBars["Training"].waitForExistence(timeout: 10)); scroll(to: history); sleep(1)
        let plan = app.staticTexts["Dein erster Plan"]
        XCTAssertTrue(plan.exists) // No picture: licensed exercise pictures can be next to it.
        history.tap(); XCTAssertTrue(app.staticTexts["Noch kein Training"].waitForExistence(timeout: 10)); sleep(1); shot("redfit-gorilla-history")
    }
    /// The scenes on the food pages: goals, an empty week, a search without a hit and the new food pictures.
    func testNewScenesOnTheFoodPages() {
        app.launchArguments.append("-REDFitEmptyPages")
        start()
        app.tabBars.buttons["Ernährung"].tap()
        XCTAssertTrue(app.buttons["Woche vor"].waitForExistence(timeout: 10))
        let goals = app.buttons["Ernährungsziele"].firstMatch
        scroll(to: goals); goals.tap(); XCTAssertTrue(app.buttons["Ziele speichern"].waitForExistence(timeout: 10)); sleep(1); shot("redfit-scene-goals")
        app.navigationBars.buttons.firstMatch.tap(); sleep(1); shot("redfit-scene-foods")
        let plan = app.buttons["Wochen-Essensplan"].firstMatch
        XCTAssertTrue(plan.waitForExistence(timeout: 10)); scroll(to: plan); plan.tap()
        XCTAssertTrue(app.staticTexts["Noch nichts geplant"].waitForExistence(timeout: 10)); sleep(1); shot("redfit-scene-mealplan")
        app.navigationBars.buttons.firstMatch.tap()
        let add = app.buttons["redfit-add-Snack"]
        for _ in 0..<6 where !(add.exists && add.isHittable) { app.swipeDown() }
        add.tap()
        let find = app.buttons["redfit-stage-find"], search = app.textFields["redfit-stage-search"]
        XCTAssertTrue(find.waitForExistence(timeout: 10)); find.tap(); XCTAssertTrue(search.waitForExistence(timeout: 5)); search.tap(); search.typeText("qqqqzz")
        XCTAssertTrue(app.staticTexts["Nichts gefunden"].waitForExistence(timeout: 8)); sleep(1); shot("redfit-scene-nofood")
        // Dishes, spreads, snacks and drinks of the second picture series land where they belong.
        for (n, food) in ["tiramisu", "honig", "chips", "rivella", "sushi", "tomatensuppe"].enumerated() {
            if n > 0 { find.tap(); XCTAssertTrue(search.waitForExistence(timeout: 5)); search.tap() }
            search.typeText(n > 0 ? food : String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6) + food)
            let hit = app.buttons.matching(NSPredicate(format: "identifier == %@ AND label CONTAINS[c] %@", "redfit-stage-result", food)).firstMatch
            XCTAssertTrue(hit.waitForExistence(timeout: 8), food); sleep(1); if n < 3 { shot("redfit-scene-search-" + food) }; hit.tap()
            XCTAssertTrue(find.waitForExistence(timeout: 8)); sleep(1); if n % 2 == 1 { shot("redfit-scene-plate-\(n)") }
        }
        app.buttons["redfit-stage-close"].tap()
    }
    /// The drawings are made for black: in light mode they stand on their own dark stage.
    func testNewScenesInLight() {
        app.launchArguments.append("-REDFitEmptyPages")
        start(); design("Hell")
        app.tabBars.buttons["Mehr"].tap()
        let backup = app.buttons["Backup & Datenübernahme"].firstMatch
        scroll(to: backup); backup.tap(); XCTAssertTrue(app.buttons["Backup exportieren"].waitForExistence(timeout: 10)); sleep(1); shot("redfit-light-backup")
        app.navigationBars.buttons.firstMatch.tap(); app.tabBars.buttons["Ernährung"].tap()
        let goals = app.buttons["Ernährungsziele"].firstMatch
        XCTAssertTrue(app.buttons["Woche vor"].waitForExistence(timeout: 10)); scroll(to: goals); goals.tap()
        XCTAssertTrue(app.buttons["Ziele speichern"].waitForExistence(timeout: 10)); sleep(1); shot("redfit-light-goals"); app.navigationBars.buttons.firstMatch.tap()
        let plan = app.buttons["Wochen-Essensplan"].firstMatch
        XCTAssertTrue(plan.waitForExistence(timeout: 10)); scroll(to: plan); plan.tap()
        XCTAssertTrue(app.staticTexts["Noch nichts geplant"].waitForExistence(timeout: 10)); sleep(1); shot("redfit-light-mealplan"); app.navigationBars.buttons.firstMatch.tap()
        let add = app.buttons["redfit-add-Snack"]
        for _ in 0..<16 where !(add.exists && add.isHittable) { app.swipeDown() }
        add.tap()
        let find = app.buttons["redfit-stage-find"], search = app.textFields["redfit-stage-search"]
        for (n, food) in ["honig", "hummus", "risotto", "rivella", "sushi", "ketchup"].enumerated() {
            XCTAssertTrue(find.waitForExistence(timeout: 10)); find.tap(); XCTAssertTrue(search.waitForExistence(timeout: 5)); search.tap(); search.typeText(food)
            let hit = app.buttons.matching(NSPredicate(format: "identifier == %@ AND label CONTAINS[c] %@", "redfit-stage-result", food)).firstMatch
            XCTAssertTrue(hit.waitForExistence(timeout: 8), food); hit.tap(); XCTAssertTrue(find.waitForExistence(timeout: 8)); sleep(1); if n > 2 { shot("redfit-light-plate-\(n)") }
        }
        app.buttons["redfit-stage-close"].tap(); app.terminate(); start(); design("Dunkel")
    }
    private func design(_ name: String) {
        app.tabBars.buttons["Mehr"].tap()
        let picker = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Design")).firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 10)); picker.tap(); app.buttons[name].firstMatch.tap(); sleep(1)
    }
    /// The scenes behind Mehr, on the body page, in the exercise search and on the water goal.
    func testNewScenesOnTheOtherPages() {
        start()
        app.tabBars.buttons["Mehr"].tap()
        let backup = app.buttons["Backup & Datenübernahme"].firstMatch
        XCTAssertTrue(app.navigationBars["Mehr"].waitForExistence(timeout: 10)); scroll(to: backup); backup.tap()
        XCTAssertTrue(app.buttons["Backup exportieren"].waitForExistence(timeout: 10)); sleep(1); shot("redfit-scene-backup")
        openBody()
        let badges = app.descendants(matching: .any)["redfit-streak-badges"].firstMatch
        for _ in 0..<8 where !(badges.exists && badges.isHittable) { app.swipeUp() }
        sleep(1); shot("redfit-scene-badges")
        // The bar folds up while scrolling; a relaunch is quicker than scrolling the long page back.
        app.terminate(); start()
        app.tabBars.buttons["Training"].tap(); let create = app.buttons["Plan erstellen"]
        XCTAssertTrue(create.waitForExistence(timeout: 10)); create.tap(); app.buttons["Übung hinzufügen"].tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10)); search.tap(); search.typeText("qqqqzz")
        XCTAssertTrue(app.staticTexts["Nichts gefunden"].waitForExistence(timeout: 45)); sleep(1); shot("redfit-scene-noexercise") // No exercise is on screen here.
        app.terminate(); start()
        let more = app.buttons["Andere Menge oder Ziel"].firstMatch
        swipeHome(to: more); XCTAssertTrue(more.waitForExistence(timeout: 5)); more.tap()
        app.buttons["Wasserziel ändern"].firstMatch.tap()
        XCTAssertTrue(app.buttons["redfit-save-water-goal"].waitForExistence(timeout: 8)); sleep(1); shot("redfit-scene-water"); app.buttons["Abbrechen"].firstMatch.tap()
    }
    func testNativePlanExerciseAndWorkout() {
        start()
        app.tabBars.buttons["Training"].tap()
        let create = app.buttons["Plan erstellen"]
        XCTAssertTrue(create.waitForExistence(timeout: 10)); create.tap()
        let name = app.textFields["redfit-plan-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 10)); name.tap(); name.typeText("QA Oberkörper")
        app.buttons["Übung hinzufügen"].tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10)); search.tap(); search.typeText("bench press")
        // The unfiltered list is still on screen while the search runs: wait for a real match.
        let result = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS[c] %@", "redfit-exercise-", "bench press")).firstMatch
        // The editor is opened over the cached copy on purpose: it must survive the core going live.
        XCTAssertTrue(result.waitForExistence(timeout: 45), "search never answered"); result.tap()
        app.buttons["redfit-save-plan"].tap()
        let train = app.buttons["QA Oberkörper trainieren"].firstMatch
        _ = train.waitForExistence(timeout: 5)
        for _ in 0..<6 where !(train.exists && train.isHittable) { app.swipeUp() }
        XCTAssertTrue(train.exists, "new plan missing")
        train.tap()
        let checkbox = app.buttons["redfit-set-0-0-both"]
        XCTAssertTrue(checkbox.waitForExistence(timeout: 20), "native workout did not receive original session entries")
        // A workout still running from an earlier run on this Simulator is resumed: start from an open set.
        if checkbox.label == "Satz zurücknehmen" { checkbox.tap(); XCTAssertTrue(waitForLabel(checkbox, "Satz abschließen")) }
        let weight = app.textFields["Gewicht Satz 1"]
        XCTAssertTrue(weight.waitForExistence(timeout: 10)); weight.tap()
        let old = weight.value as? String ?? "0"
        weight.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count) + "60")
        checkbox.tap()
        // The label follows the original core's confirmed state, one bridge round trip later.
        XCTAssertTrue(waitForLabel(checkbox, "Satz zurücknehmen"), "set not marked done")
        shot("redfit-swiftui-workout")
        app.terminate(); app.launch()
        XCTAssertTrue(app.buttons["redfit-active-workout"].waitForExistence(timeout: 45), "active original workout lost after restart")
        app.buttons["redfit-active-workout"].tap()
        XCTAssertTrue(checkbox.waitForExistence(timeout: 15)); XCTAssertTrue(waitForLabel(checkbox, "Satz zurücknehmen"), "done set lost after restart")
    }
    /// Opens the figure's own tabs and controls, then the clip behind an exercise.
    func testMuscleFigureShowsTheMovementOfAnExercise() {
        start()
        app.tabBars.buttons["Training"].tap()
        let open = app.buttons["redfit-open-figure"]
        XCTAssertTrue(open.waitForExistence(timeout: 10)); open.tap()
        let moves = app.webViews.buttons["Bewegungen"].firstMatch
        let tab = moves.waitForExistence(timeout: 40) ? moves : app.webViews.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Bewegungen")).firstMatch
        XCTAssertTrue(tab.waitForExistence(timeout: 5), "figure never became ready")
        app.webViews.buttons["Achsen X, Y und Z"].tap()
        XCTAssertTrue(app.webViews.sliders.firstMatch.waitForExistence(timeout: 5), "axis sliders missing")
        drag(app.webViews.sliders.element(boundBy: 0))
        drag(app.webViews.sliders.element(boundBy: 2))
        shot("redfit-figure-axes")
        app.buttons["redfit-figure-close"].tap()
        XCTAssertTrue(app.navigationBars["Training"].waitForExistence(timeout: 10))
        app.buttons["Übungen entdecken"].tap()
        // The hip bridge took minutes to place before its frames were stored with the app.
        for (name, short) in [("Bankdrücken mit Langhantel", "bench"), ("Flache Glute Bridge am Boden", "bridge")] {
            let search = app.searchFields.firstMatch
            XCTAssertTrue(search.waitForExistence(timeout: 10)); search.tap(); search.typeText(name)
            let result = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label BEGINSWITH[c] %@", "redfit-exercise-", name)).firstMatch
            XCTAssertTrue(result.waitForExistence(timeout: 45), "\(name) not found"); result.tap()
            let show = app.buttons["redfit-exercise-3d"]
            for _ in 0..<5 where !(show.exists && show.isHittable) { app.swipeUp() }
            XCTAssertTrue(show.exists, "3D movement missing for \(name)"); show.tap()
            XCTAssertTrue(app.webViews.staticTexts["Bewegt"].waitForExistence(timeout: 25), "\(name) never played")
            shot("redfit-figure-" + short)
            app.buttons["redfit-figure-close"].tap()
            app.navigationBars.buttons["Übungen"].tap()
            app.buttons.matching(NSPredicate(format: "label IN %@", ["Text löschen", "Clear text"])).firstMatch.tap()
        }
    }
    private func drag(_ slider: XCUIElement) {
        let from = slider.coordinate(withNormalizedOffset: CGVector(dx: 0.52, dy: 0.5))
        from.press(forDuration: 0.1, thenDragTo: slider.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.5)))
    }
    func testForgottenMusclesStartAWorkout() {
        start()
        app.tabBars.buttons["Training"].tap()
        XCTAssertTrue(app.navigationBars["Training"].waitForExistence(timeout: 10))
        let forgotten = app.buttons["redfit-forgotten-muscles"]
        // Another test may have left a workout running on this Simulator: finish it first.
        if app.buttons["redfit-active-workout"].waitForExistence(timeout: 5) { finishWorkout() }
        XCTAssertTrue(forgotten.waitForExistence(timeout: 20), "forgotten muscles missing"); forgotten.tap()
        let go = app.buttons["redfit-forgotten-start"]
        XCTAssertTrue(go.waitForExistence(timeout: 45), "no forgotten muscles listed")
        shot("redfit-forgotten-muscles")
        go.tap()
        XCTAssertTrue(app.buttons["redfit-set-0-0-both"].waitForExistence(timeout: 20), "workout did not open with its exercises")
        shot("redfit-forgotten-workout")
        app.buttons["redfit-set-0-0-both"].tap()
        shot("redfit-rest-breathing")
        app.buttons["Minimieren"].tap()
        openBody()
        let badges = app.descendants(matching: .any)["redfit-streak-badges"].firstMatch
        for _ in 0..<8 where !(badges.exists && badges.isHittable) { app.swipeUp() }
        XCTAssertTrue(badges.exists, "streak badges missing")
        shot("redfit-streak-badges")
    }
    private func finishWorkout() {
        app.buttons["redfit-active-workout"].tap()
        let finish = app.buttons["redfit-finish-workout"]
        for _ in 0..<8 where !(finish.exists && finish.isHittable) { app.swipeUp() }
        finish.tap()
        app.buttons["Abschließen und speichern"].firstMatch.tap()
        let done = app.buttons["Fertig"]
        XCTAssertTrue(done.waitForExistence(timeout: 20), "finished workout was not celebrated"); sleep(2); shot("redfit-gorilla-finish"); done.tap()
    }
}
