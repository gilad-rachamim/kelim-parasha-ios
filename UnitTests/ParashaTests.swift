import XCTest
@testable import Parasha

final class ParashaTests: XCTestCase {
    func testStoreRequirements() {
        let info = Bundle.main.infoDictionary ?? [:]
        XCTAssertFalse((info["CFBundleDisplayName"] as? String ?? "").isEmpty)
        // אפל דוחה העלאה בלי ארבעת הכיוונים
        XCTAssertEqual((info["UISupportedInterfaceOrientations"] as? [String])?.count, 4)
    }

    func testEveryWeekHasItsContent() {
        XCTAssertEqual(Library.parashot.count, 54)
        XCTAssertGreaterThan(Library.weeks.count, 500)
        for w in Library.weeks {
            XCTAssertFalse(w.slugs.isEmpty, w.date)
            for slug in w.slugs {
                guard let p = Library.parasha(slug) else { XCTFail("\(w.date): no parasha \(slug)"); continue }
                XCTAssertFalse(p.topics.isEmpty, slug)
            }
        }
        XCTAssertEqual(Library.weeks.map(\.date), Library.weeks.map(\.date).sorted())
        for p in Library.parashot {
            XCTAssertFalse(p.summary.isEmpty || p.pasuk.isEmpty || p.kidQ.isEmpty || p.kidA.isEmpty, p.slug)
            XCTAssertEqual(Set(p.topics.map(\.title)).count, p.topics.count, "duplicate topic title in \(p.slug)")
            for t in p.topics { XCTAssertFalse(t.fullText.isEmpty, t.title) }
        }
    }

    private func day(_ s: String) -> Date { Week.iso.date(from: s)!.addingTimeInterval(12 * 3600) }

    func testCurrentWeek() {
        XCTAssertEqual(Library.current(day("2026-12-24"))?.date, "2026-12-26")
        XCTAssertEqual(Library.current(day("2026-12-26"))?.date, "2026-12-26", "shabbat itself")
        XCTAssertEqual(Library.current(day("2026-12-27"))?.date, "2027-01-02")
    }

    @MainActor
    func testKitFileNames() {
        let single = Week(date: "2026-12-26", slugs: ["vayechi"], name: "ויחי")
        XCTAssertEqual(Kit.files(single), ["vayechi-5787.pdf"])
        let double = Week(date: "2027-07-31", slugs: ["matot", "masei"], name: "מטות־מסעי")
        XCTAssertEqual(Kit.files(double), ["matot-masei-5787.pdf", "matot-5787.pdf"])
    }
}
