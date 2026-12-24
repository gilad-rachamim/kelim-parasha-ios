import Foundation

struct Part: Decodable { let k: String; let t: String; let r: String? }
struct Topic: Decodable, Identifiable {
    let title: String, ref: String, idea: String
    let parts: [Part]
    var id: String { title }
    var lesson: String { parts.first { $0.k == "l" }?.t ?? "" }
    var fullText: String {
        parts.map { $0.k == "v" ? "\($0.t) (\($0.r ?? ""))" : $0.k == "l" ? "למעשה: \($0.t)" : $0.t }.joined(separator: "\n\n")
    }
}
struct QA: Decodable, Hashable { let q: String; let a: String }
struct Parasha: Decodable, Identifiable {
    let slug: String, name: String, range: String, haftara: String
    let aliyot: [String]
    let topics: [Topic]
    let summary: String, pasuk: String, pasukRef: String, table: String, kidQ: String, kidA: String
    let quiz: [QA]
    var id: String { slug }
}

/// שבת אחת: תאריך והפרשה (או שתי פרשות מחוברות)
struct Week: Identifiable {
    let date: String
    let slugs: [String]
    let name: String
    var id: String { date }
    var day: Date { Week.iso.date(from: date) ?? Date() }
    var hebrewDate: String { Week.hebrew(day) }
    var hebrewYear: Int { Calendar(identifier: .hebrew).component(.year, from: day) }

    static let iso: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"; return f
    }()
    static func hebrew(_ d: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .hebrew); f.locale = Locale(identifier: "he_IL@numbers=hebr")
        f.dateFormat = "d בMMMM"
        return f.string(from: d)
    }
}

enum Library {
    static let parashot: [Parasha] = {
        guard let url = Bundle.main.url(forResource: "parashot", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let all = try? JSONDecoder().decode([Parasha].self, from: data) else { return [] }
        return all
    }()
    static let weeks: [Week] = {
        guard let url = Bundle.main.url(forResource: "weeks", withExtension: "tsv"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return text.split(separator: "\n").compactMap { line in
            let c = line.split(separator: "\t").map(String.init)
            return c.count == 3 ? Week(date: c[0], slugs: c[1].split(separator: ",").map(String.init), name: c[2]) : nil
        }
    }()
    /// היום; בבדיקות אפשר לקבוע תאריך
    static var now: Date {
        #if DEBUG
        if let s = ProcessInfo.processInfo.environment["UITEST_DATE"], let d = Week.iso.date(from: s) { return d }
        #endif
        return Date()
    }
    /// השבת הקרובה (שבת עצמה נחשבת)
    static func current(_ now: Date = Library.now) -> Week? {
        let today = Week.iso.string(from: now)
        return weeks.first { $0.date >= today }
    }
    static func parasha(_ slug: String) -> Parasha? { parashot.first { $0.slug == slug } }
}
