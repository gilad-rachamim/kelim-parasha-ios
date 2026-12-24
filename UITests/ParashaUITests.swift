import XCTest

final class ParashaUITests: XCTestCase {
    private var app = XCUIApplication()
    private let mock = "http://127.0.0.1:8765"
    private let dead = "http://127.0.0.1:1"

    override func setUp() { continueAfterFailure = false }

    private func launch(api: String? = nil, date: String = "2026-12-24", reset: Bool = true, skipGuide: Bool = true) {
        app.terminate()
        // הווים נקראים באפליקציה רק בתוך #if DEBUG
        app.launchEnvironment = ["UITEST_API": api ?? mock + "/ok", "UITEST_DATE": date]
        if reset { app.launchEnvironment["UITEST_RESET"] = "1" }
        app.launchArguments = ["-AppleLanguages", "(he)", "-AppleLocale", "he_IL"]
        if skipGuide { app.launchArguments += ["-seenGuide", "YES"] }
        app.launch()
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    // טקסט עם ערך משתנה מקבל תווי כיווניות בלתי נראים (U+2068), ולכן מתעלמים מתווי Cf
    private func like(_ part: String) -> NSPredicate {
        let p = part.map { NSRegularExpression.escapedPattern(for: String($0)) }.joined(separator: "\\p{Cf}*")
        return NSPredicate(format: "label MATCHES %@", "(?s).*\(p).*")
    }

    private func text(_ part: String) -> XCUIElement {
        app.staticTexts.matching(like(part)).firstMatch
    }

    private func button(_ part: String) -> XCUIElement {
        app.buttons.matching(like(part)).firstMatch
    }

    private func has(_ part: String, _ wait: TimeInterval = 15) -> Bool { text(part).waitForExistence(timeout: wait) }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 15), "missing \(element)", file: file, line: line)
        for _ in 0..<6 where !element.isHittable { app.swipeUp() }
        element.tap()
    }

    func testFirstRunGuideShownOnceAndCanReopen() {
        launch(skipGuide: false)
        XCTAssertTrue(has("קלפים על השולחן"))
        tap(app.buttons["הלאה"])
        XCTAssertTrue(has("ערכת השבוע להדפסה"))
        tap(app.buttons["הלאה"])
        tap(app.buttons["לשולחן!"])
        XCTAssertTrue(has("פרשת ויחי"))
        launch(reset: false, skipGuide: false)
        XCTAssertTrue(has("פרשת ויחי"))
        XCTAssertFalse(app.buttons["דלג"].exists, "guide shown again after relaunch")
        tap(app.buttons["הדרכה"])
        XCTAssertTrue(app.buttons["דלג"].waitForExistence(timeout: 5))
    }

    func testCardsTopicSheetAndKidQuestion() {
        launch()
        XCTAssertTrue(has("פרשת ויחי"))
        XCTAssertTrue(has("קלף 1 מתוך 13"))
        shot("1-home")
        app.swipeRight()
        XCTAssertTrue(has("קלף 2 מתוך 13"), "swiping right did not advance the cards")
        let kid = button("על ראש מי שם יעקב")
        XCTAssertTrue(kid.waitForExistence(timeout: 10))
        XCTAssertFalse(kid.label.contains("על ראש אפרים"))
        tap(kid)
        XCTAssertTrue(button("על ראש אפרים").waitForExistence(timeout: 5), "answer not revealed")
        app.swipeRight()
        XCTAssertTrue(has("קלף 3 מתוך 13"))
        tap(app.buttons["לקרוא את דבר התורה"].firstMatch)
        XCTAssertTrue(app.buttons["הקראה"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.sliders.firstMatch.waitForExistence(timeout: 5), "text size slider missing from the topic sheet")
        XCTAssertTrue(has("השבועה של יוסף לאביו"))
        shot("2-topic")
        tap(app.buttons["הקראה"])
        XCTAssertTrue(app.buttons["עצירה"].waitForExistence(timeout: 5))
        tap(app.buttons["עצירה"])
        XCTAssertTrue(app.buttons["הקראה"].waitForExistence(timeout: 5))
        tap(app.buttons["סגור"])
        XCTAssertTrue(has("קלף 3 מתוך 13"))
    }

    func testPickAnotherParasha() {
        launch()
        tap(app.buttons["כל הפרשות"])
        XCTAssertTrue(has("השבתות הקרובות"))
        tap(button("פרשת שמות"))
        XCTAssertTrue(has("פרשת שמות"))
        XCTAssertTrue(has("קלף 1 מתוך 12"))
        XCTAssertFalse(text("השבתות הקרובות").exists)
    }

    private var share: XCUIElement { app.buttons["שיתוף והדפסה"] }

    func testKitDownloadsAndStaysAvailableOffline() {
        launch()
        tap(button("ערכת השבוע להדפסה"))
        XCTAssertTrue(share.waitForExistence(timeout: 20), "kit not downloaded")
        shot("3-kit")
        launch(api: dead, reset: false)
        tap(button("ערכת השבוע להדפסה"))
        XCTAssertTrue(share.waitForExistence(timeout: 15), "saved kit not opened offline")
        XCTAssertFalse(text("אין חיבור").exists)
    }

    func testKitOfflineWithoutSavedCopy() {
        launch(api: dead)
        tap(button("ערכת השבוע להדפסה"))
        XCTAssertTrue(has("אין חיבור לאינטרנט", 30))
        XCTAssertTrue(app.buttons["לנסות שוב"].isHittable)
        XCTAssertFalse(share.exists)
    }

    func testKitNotPublishedYet() {
        launch(api: mock + "/missing")
        tap(button("ערכת השבוע להדפסה"))
        XCTAssertTrue(has("עוד לא עלתה"))
        tap(app.buttons["לנסות שוב"])
        XCTAssertTrue(has("עוד לא עלתה"))
    }

    func testKitOfDoubleParashaFallsBackToFirst() {
        launch(api: mock + "/single", date: "2027-07-28")
        XCTAssertTrue(has("פרשת מטות־מסעי"))
        tap(button("ערכת השבוע להדפסה"))
        XCTAssertTrue(share.waitForExistence(timeout: 20))
    }

    private func addName(_ name: String) {
        let field = app.textFields["שם"]
        tap(field)
        field.typeText(name)
        tap(app.buttons["הוספה"])
        XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 5), "\(name) not added")
    }

    func testDealTopicsToFamilyAndKeepNames() {
        launch()
        tap(button("מי אומר מה?"))
        XCTAssertTrue(app.textFields["שם"].waitForExistence(timeout: 10))
        XCTAssertFalse(button("מחלקים!").isEnabled)
        addName("אבא")
        addName("נועה")
        XCTAssertTrue(app.buttons["הוספה"].exists)
        tap(button("מחלקים!"))
        XCTAssertTrue(has("השבת אומרים"), "nothing dealt")
        for _ in 0..<4 where !button("שליחה למשפחה").exists { app.swipeUp() }
        XCTAssertTrue(button("שליחה למשפחה").waitForExistence(timeout: 5))
        shot("4-dealt")
        launch(reset: false)
        tap(button("מי אומר מה?"))
        XCTAssertTrue(app.staticTexts["אבא"].waitForExistence(timeout: 10), "name lost after relaunch")
        XCTAssertTrue(app.staticTexts["נועה"].exists)
        app.staticTexts["אבא"].swipeRight()
        let delete = app.buttons.matching(NSPredicate(format: "label IN %@", ["Delete", "מחיקה", "מחק"])).firstMatch
        if !delete.waitForExistence(timeout: 3) { app.staticTexts["אבא"].swipeLeft() }
        tap(delete)
        XCTAssertTrue(app.staticTexts["אבא"].waitForNonExistence(timeout: 5))
    }

    func testFridayReminderSurvivesRelaunch() {
        launch()
        tap(app.buttons["תזכורת ואודות"])
        let toggle = app.switches["להזכיר לי"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        let knob = toggle.switches.firstMatch
        (knob.exists ? knob : toggle).tap()
        let alert = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        if alert.waitForExistence(timeout: 8) { alert.buttons.element(boundBy: 1).tap() }
        XCTAssertTrue(button("10:00").waitForExistence(timeout: 10), "hour picker missing")
        XCTAssertEqual(toggle.value as? String, "1")
        launch(reset: false)
        tap(app.buttons["תזכורת ואודות"])
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        XCTAssertEqual(toggle.value as? String, "1")
    }
}
