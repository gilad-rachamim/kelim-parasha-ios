import SwiftUI
import PDFKit

/// ערכת שולחן שבת השבועית: אותו קובץ שמתפרסם בכל שבוע ב-hakelim.com.
/// יורד פעם אחת, נשמר בטלפון ונפתח גם בלי אינטרנט. לא נשלח שום מידע.
@MainActor
final class Kit: ObservableObject {
    enum State: Equatable { case checking, ready(URL), notYet, offline }
    @Published var state: State = .checking

    private var folder: URL { FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0] }

    private var site: String {
        #if DEBUG
        if let api = ProcessInfo.processInfo.environment["UITEST_API"] { return api }
        #endif
        return "https://hakelim.com"
    }

    /// שמות הקבצים לשבת: בפרשה מחוברת קודם השם המשולב
    static func files(_ week: Week) -> [String] {
        let names = week.slugs.count > 1 ? [week.slugs.joined(separator: "-"), week.slugs[0]] : week.slugs
        return names.map { "\($0)-\(week.hebrewYear).pdf" }
    }

    func load(_ week: Week) async {
        let files = Kit.files(week)
        if let saved = files.map({ folder.appendingPathComponent($0) }).first(where: { FileManager.default.fileExists(atPath: $0.path) }) {
            state = .ready(saved)
        } else {
            state = .checking
        }
        // תמיד בודקים אם יש גרסה מתוקנת
        for file in files {
            guard let url = URL(string: "\(site)/assets/erka/\(file)") else { continue }
            var req = URLRequest(url: url)
            req.cachePolicy = .reloadRevalidatingCacheData
            do {
                let (data, resp) = try await URLSession.shared.data(for: req)
                guard (resp as? HTTPURLResponse)?.statusCode == 200, data.starts(with: Data("%PDF".utf8)) else { continue }
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                let dest = folder.appendingPathComponent(file)
                try data.write(to: dest, options: .atomic)
                state = .ready(dest)
                return
            } catch {
                if case .ready = state { return }
                state = .offline
                return
            }
        }
        if case .ready = state { return }
        state = .notYet
    }
}

struct PDFPages: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> PDFView {
        let v = PDFView()
        v.autoScales = true
        v.backgroundColor = .secondarySystemBackground
        v.document = PDFDocument(url: url)
        return v
    }
    func updateUIView(_ v: PDFView, context: Context) {
        if v.document?.documentURL != url { v.document = PDFDocument(url: url) }
    }
}

struct KitView: View {
    let week: Week
    @ObservedObject var kit: Kit
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                switch kit.state {
                case .checking:
                    ProgressView("מורידים את הערכה…")
                case .ready(let url):
                    PDFPages(url: url)
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                ShareLink(item: url) { Label("שיתוף והדפסה", systemImage: "printer") }
                            }
                        }
                case .notYet:
                    message("הערכה של פרשת \(week.name) עוד לא עלתה. היא מתפרסמת לקראת השבת.", "hourglass")
                case .offline:
                    message("אין חיבור לאינטרנט. בחיבור הראשון הערכה תישמר בטלפון.", "wifi.slash")
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle("ערכת פרשת \(week.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("סגור") { dismiss() } } }
            .task { await kit.load(week) }
        }
    }

    private func message(_ text: String, _ icon: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: icon).font(.system(size: 48)).foregroundStyle(Color.gold)
            Text(text).multilineTextAlignment(.center).font(.title3)
            Button("לנסות שוב") { Task { await kit.load(week) } }.buttonStyle(.borderedProminent)
        }.padding(32)
    }
}
