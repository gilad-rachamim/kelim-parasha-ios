import SwiftUI

/// המסך היחיד: "שולחן שבת" – קלפים על מפה, מחליקים מאחד לשני.
struct TableView: View {
    @AppStorage("seenGuide") private var seenGuide = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @StateObject private var kit = Kit()
    @State private var week = Library.current()
    @State private var card = 0
    @State private var sheet: SheetKind?

    enum SheetKind: Identifiable {
        case topic(Topic), kit, all, share, settings
        var id: String {
            switch self {
            case .topic(let t): return t.id
            case .kit: return "kit"
            case .all: return "all"
            case .share: return "share"
            case .settings: return "settings"
            }
        }
    }

    private var parashot: [Parasha] { week?.slugs.compactMap { Library.parasha($0) } ?? [] }
    private var topics: [Topic] { parashot.flatMap { $0.topics } }
    private var cardCount: Int { 2 + topics.count }

    var body: some View {
        ZStack(alignment: .top) {
            Color.cream.ignoresSafeArea()
            Color.wine.frame(height: 300).ignoresSafeArea(edges: .top)
            VStack(spacing: 12) {
                header
                if let week, let first = parashot.first {
                    TabView(selection: $card) {
                        summaryCard(week).tag(0)
                        tableCard(first).tag(1)
                        ForEach(Array(topics.enumerated()), id: \.element.id) { i, t in
                            topicCard(t, number: i + 1).tag(i + 2)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    Text("קלף \(card + 1) מתוך \(cardCount) · מחליקים הצידה")
                        .font(.footnote).foregroundStyle(Color.ink.opacity(0.7))
                } else {
                    Spacer(); Text("לא נמצאה פרשה לתאריך הזה"); Spacer()
                }
                buttons
            }
        }
        .foregroundStyle(Color.ink)
        .sheet(item: $sheet) { kind in
            Group {
                switch kind {
                case .topic(let t): TopicSheet(topic: t)
                case .kit: if let week { KitView(week: week, kit: kit) }
                case .all: AllSheet { week = $0; card = 0; sheet = nil }
                case .share: ShareOutSheet(topics: topics, parasha: week?.name ?? "")
                case .settings: SettingsSheet()
                }
            }
            .environment(\.layoutDirection, .rightToLeft)
        }
        .fullScreenCover(isPresented: Binding(get: { !seenGuide }, set: { seenGuide = !$0 })) {
            GuideView { seenGuide = true }.environment(\.layoutDirection, .rightToLeft)
        }
        .onAppear(perform: onLaunch)
    }

    private func onLaunch() {
        let d = UserDefaults.standard
        Reminder.schedule(on: d.bool(forKey: "remind"), hour: d.object(forKey: "remindHour") as? Int ?? 10)
        // לצילומים האוטומטיים בסימולטור בלבד
        switch d.string(forKey: "shot") {
        case "topic": card = 2; if let t = topics.first { sheet = .topic(t) }
        case "kit": sheet = .kit
        case "share": sheet = .share
        case "card": card = 1
        default: break
        }
    }

    private var header: some View {
        VStack(spacing: 4) {
            HStack {
                Button { seenGuide = false } label: { Image(systemName: "questionmark.circle").font(.title2).frame(width: 44, height: 44) }.accessibilityLabel("הדרכה")
                Spacer()
                Text("שולחן שבת").font(.headline)
                Spacer()
                Button { sheet = .settings } label: { Image(systemName: "bell").font(.title2).frame(width: 44, height: 44) }.accessibilityLabel("תזכורת ואודות")
            }
            if let week {
                Text("פרשת \(week.name)").font(.system(size: 40, weight: .black, design: .serif)).minimumScaleFactor(0.5).lineLimit(1)
                Text("שבת \(week.hebrewDate)").font(.subheadline).opacity(0.85)
            }
        }
        .padding(.horizontal, 16)
        .foregroundStyle(.white)
    }

    private func deck<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        ScrollView { VStack(alignment: .leading, spacing: 14) { content() }.padding(22).frame(maxWidth: .infinity, alignment: .leading) }
            .background(Color.cardBg, in: RoundedRectangle(cornerRadius: 26))
            .shadow(color: .black.opacity(0.18), radius: 10, y: 6)
            .padding(.horizontal, 20).padding(.vertical, 8)
    }

    private func label(_ text: String) -> some View {
        Text(text).font(.subheadline.bold()).padding(.horizontal, 12).padding(.vertical, 5)
            .background(Color.gold, in: Capsule()).foregroundStyle(Color(red: 0.2, green: 0.1, blue: 0))
    }

    private func summaryCard(_ week: Week) -> some View {
        deck {
            label("הפרשה בדקה")
            ForEach(parashot) { p in
                Text(p.summary).font(.title3).lineSpacing(5)
                Divider()
                Text("\(p.range)\nהפטרה – \(p.haftara)").font(.footnote).opacity(0.75)
            }
        }
    }

    private func tableCard(_ p: Parasha) -> some View {
        deck {
            label("לפתוח את הסעודה")
            Text(p.pasuk).font(.system(size: 27, weight: .bold, design: .serif)).foregroundStyle(Color.wineText)
            Text(p.pasukRef).font(.footnote).opacity(0.7)
            Text(p.table).font(.title3).lineSpacing(4)
            KidQuestion(q: p.kidQ, a: p.kidA)
            ForEach(p.quiz, id: \.self) { KidQuestion(q: $0.q, a: $0.a) }
        }
    }

    private func topicCard(_ t: Topic, number: Int) -> some View {
        deck {
            label("דבר תורה \(number)")
            Text(t.title).font(.system(size: 30, weight: .bold, design: .serif)).foregroundStyle(Color.wineText)
            Text(t.ref).font(.footnote).opacity(0.7)
            Text(t.idea).font(.title3).lineSpacing(4)
            Button { sheet = .topic(t) } label: {
                Text("לקרוא את דבר התורה").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 13)
                    .background(Color.wine, in: Capsule()).foregroundStyle(.white)
            }
        }
    }

    private var buttons: some View {
        VStack(spacing: 10) {
            Button { sheet = .kit } label: {
                Label("ערכת השבוע להדפסה", systemImage: "printer.fill").font(.title3.bold())
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Color.gold, in: RoundedRectangle(cornerRadius: 18)).foregroundStyle(Color(red: 0.2, green: 0.1, blue: 0))
            }
            // בטקסט גדול הכפתורים זה מתחת לזה, כדי שלא ייחתכו
            let row = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
            row {
                small("מי אומר מה?", "person.3.fill") { sheet = .share }
                small("כל הפרשות", "books.vertical.fill") { sheet = .all }
            }
        }
        .padding(.horizontal, 20).padding(.bottom, 8)
    }

    private func small(_ title: String, _ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                .background(Color.cardBg, in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.wineText.opacity(0.35)))
                .foregroundStyle(Color.wineText)
        }
    }
}

struct KidQuestion: View {
    let q: String, a: String
    @State private var open = false
    var body: some View {
        Button { open.toggle() } label: {
            VStack(alignment: .leading, spacing: 8) {
                Text("שאלה לילדים").font(.caption.bold()).foregroundStyle(Color.wineText)
                Text(q).font(.body.weight(.semibold)).multilineTextAlignment(.leading)
                Text(open ? a : "נוגעים כדי לגלות").font(open ? .body : .footnote).opacity(open ? 1 : 0.6).multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding(14)
            .background(Color.gold.opacity(0.16), in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: open)
    }
}
