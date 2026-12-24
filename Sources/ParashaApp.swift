import SwiftUI

extension Color {
    static func dyn(_ light: UInt, _ dark: UInt) -> Color {
        Color(uiColor: UIColor { t in
            let h = t.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((h >> 16) & 255) / 255, green: CGFloat((h >> 8) & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: 1)
        })
    }
    static let wine = dyn(0x6D1F36, 0x4A1526)      // מפה של שבת
    static let wineText = dyn(0x6D1F36, 0xF2B8C6)
    static let cream = dyn(0xFBF3E4, 0x1C1114)
    static let cardBg = dyn(0xFFFDF8, 0x2B1B20)
    static let ink = dyn(0x2B1A14, 0xF7EDE0)
    static let gold = Color(red: 0.91, green: 0.67, blue: 0.19)
}

@main
struct ParashaApp: App {
    #if DEBUG
    init() {
        // בדיקות בלבד: מצב נקי
        if ProcessInfo.processInfo.environment["UITEST_RESET"] != nil {
            UserDefaults.standard.removePersistentDomain(forName: Bundle.main.bundleIdentifier!)
            let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            for f in (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? [] {
                try? FileManager.default.removeItem(at: f)
            }
        }
    }
    #endif

    var body: some Scene {
        WindowGroup {
            TableView()
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "he_IL"))
                .tint(.wineText)
        }
    }
}
