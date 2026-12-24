import SwiftUI
import AVFoundation

final class Speaker: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    private let synth = AVSpeechSynthesizer()
    @Published var speaking = false
    override init() { super.init(); synth.delegate = self }
    func toggle(_ text: String) {
        if speaking { stop(); return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        let u = AVSpeechUtterance(string: text.replacingOccurrences(of: "יי", with: "השם"))
        u.voice = AVSpeechSynthesisVoice(language: "he-IL")
        u.rate = 0.45
        synth.speak(u); speaking = true
    }
    func stop() { synth.stopSpeaking(at: .immediate); speaking = false }
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish u: AVSpeechUtterance) { DispatchQueue.main.async { self.speaking = false } }
}

struct TopicSheet: View {
    let topic: Topic
    @Environment(\.dismiss) private var dismiss
    @StateObject private var speaker = Speaker()
    @AppStorage("textSize") private var size = 19.0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(topic.title).font(.system(size: size + 10, weight: .bold, design: .serif)).foregroundStyle(Color.wineText)
                    Text(topic.ref).font(.footnote).opacity(0.7)
                    ForEach(Array(topic.parts.enumerated()), id: \.offset) { _, p in part(p) }
                    Slider(value: $size, in: 16...30, step: 1) { Text("גודל אות") } minimumValueLabel: { Text("א").font(.footnote) } maximumValueLabel: { Text("א").font(.title) }
                }
                .padding(20)
            }
            .background(Color.cardBg)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("סגור") { dismiss() } }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { speaker.toggle(topic.title + ". " + topic.fullText) } label: { Image(systemName: speaker.speaking ? "stop.circle.fill" : "speaker.wave.2.fill") }
                        .accessibilityLabel(speaker.speaking ? "עצירה" : "הקראה")
                    ShareLink(item: "\(topic.title)\n\n\(topic.fullText)\n\nמתוך hakelim.com") { Image(systemName: "square.and.arrow.up") }
                }
            }
            .onDisappear { speaker.stop() }
        }
    }

    @ViewBuilder private func part(_ p: Part) -> some View {
        switch p.k {
        case "v":
            VStack(alignment: .leading, spacing: 4) {
                Text(p.t).font(.system(size: size + 2, weight: .semibold, design: .serif))
                Text(p.r ?? "").font(.caption).opacity(0.6)
            }.padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Color.gold.opacity(0.16), in: RoundedRectangle(cornerRadius: 14))
        case "l":
            Text("**למעשה:** \(p.t)").font(.system(size: size)).padding(14).frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.wineText.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
        default:
            Text(p.t).font(.system(size: size)).lineSpacing(5)
        }
    }
}

struct AllSheet: View {
    let pick: (Week) -> Void
    @Environment(\.dismiss) private var dismiss
    private var upcoming: [Week] {
        let today = Week.iso.string(from: Library.now)
        return Array(Library.weeks.filter { $0.date >= today }.prefix(54))
    }
    var body: some View {
        NavigationStack {
            List(upcoming) { w in
                Button { pick(w) } label: {
                    HStack { Text("פרשת \(w.name)").font(.headline); Spacer(); Text(w.hebrewDate).font(.footnote).opacity(0.6) }
                        .foregroundStyle(Color.ink)
                }
            }
            .navigationTitle("השבתות הקרובות")
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("סגור") { dismiss() } } }
        }
    }
}

/// החתימה של האפליקציה: מחלקים את דברי התורה בין היושבים בשולחן.
struct ShareOutSheet: View {
    let topics: [Topic]
    let parasha: String
    @Environment(\.dismiss) private var dismiss
    @AppStorage("family") private var family = ""
    @State private var dealt: [(String, String)] = []
    @State private var newName = ""
    @FocusState private var typing: Bool
    @State private var rounds = 0

    private var names: [String] { family.split(separator: "\n").map(String.init) }

    var body: some View {
        NavigationStack {
            List {
                Section("מי יושב בשולחן?") {
                    ForEach(names, id: \.self) { Text($0) }
                        .onDelete { i in var n = names; n.remove(atOffsets: i); family = n.joined(separator: "\n") }
                    HStack {
                        TextField("שם", text: $newName).focused($typing).onSubmit(add)
                        Button("הוספה", action: add).disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
                Section {
                    Button(action: deal) {
                        Label("מחלקים!", systemImage: "shuffle").font(.title3.bold()).frame(maxWidth: .infinity)
                    }.disabled(names.isEmpty || topics.isEmpty)
                }
                if !dealt.isEmpty {
                    Section("השבת אומרים") {
                        ForEach(dealt, id: \.0) { name, topic in
                            VStack(alignment: .leading) { Text(name).font(.headline).foregroundStyle(Color.wineText); Text(topic) }
                        }
                        ShareLink(item: "פרשת \(parasha) – מי אומר מה:\n" + dealt.map { "\($0.0): \($0.1)" }.joined(separator: "\n")) {
                            Label("שליחה למשפחה", systemImage: "square.and.arrow.up")
                        }
                    }
                }
            }
            .navigationTitle("מי אומר מה?")
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("סגור") { dismiss() } } }
            .sensoryFeedback(.success, trigger: rounds)
            .onAppear {
                if UserDefaults.standard.string(forKey: "shot") == "share" { deal() }
            }
        }
    }

    private func add() {
        let n = newName.trimmingCharacters(in: .whitespaces)
        newName = ""
        if !n.isEmpty && !names.contains(n) { family = (names + [n]).joined(separator: "\n") }
    }

    private func deal() {
        let pool = topics.shuffled()
        guard !pool.isEmpty else { return }
        typing = false // שהמקלדת לא תסתיר את החלוקה
        withAnimation { dealt = names.enumerated().map { ($0.element, pool[$0.offset % pool.count].title) } }
        rounds += 1
    }
}

struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("remind") private var remind = false
    @AppStorage("remindHour") private var hour = 10
    @State private var denied = false

    var body: some View {
        NavigationStack {
            Form {
                Section("תזכורת ביום שישי") {
                    Toggle("להזכיר לי", isOn: Binding(get: { remind }, set: set))
                    if remind {
                        Picker("שעה", selection: $hour) { ForEach(7...15, id: \.self) { Text("\($0):00").tag($0) } }
                            .onChange(of: hour) { Reminder.schedule(on: true, hour: hour) }
                    }
                    if denied { Text("ההתראות חסומות. אפשר לאשר בהגדרות הטלפון.").font(.footnote) }
                }
                Section("מיזם הכלים של גילעד רחמים") {
                    Text("בחינם, בלי הגבלה, בלי הרשמה, בלי פרסומות. מיזם חסד, בלי כוונת רווח.")
                    Link("עוד כלים בחינם", destination: URL(string: "https://hakelim.com/kelim/?utm_source=app&utm_medium=ios&utm_campaign=parasha")!)
                    Link("הצעה או תקלה", destination: URL(string: "https://wa.me/972584049049")!)
                }
                Section {
                    Text("נוסח הפסוקים: \"מקרא על פי המסורה\" ומקורות ספריא. לוח הקריאה לפי ארץ ישראל.").font(.footnote)
                }
            }
            .navigationTitle("תזכורת ואודות")
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("סגור") { dismiss() } } }
        }
    }

    private func set(_ on: Bool) {
        if !on { remind = false; Reminder.schedule(on: false, hour: hour); return }
        Reminder.ask { ok in
            remind = ok; denied = !ok
            Reminder.schedule(on: ok, hour: hour)
        }
    }
}

struct GuideView: View {
    let done: () -> Void
    @State private var page = 0
    private let pages = [
        ("rectangle.on.rectangle.angled", "קלפים על השולחן", "הפרשה בדקה, פסוק לפתיחה, שאלות לילדים ודברי תורה. מחליקים מקלף לקלף."),
        ("printer.fill", "ערכת השבוע להדפסה", "ערכה מוכנה שמתעדכנת כל שבוע. מדפיסים לפני שבת, והיא נשמרת בטלפון."),
        ("person.3.fill", "מי אומר מה?", "כותבים את שמות היושבים בשולחן, והאפליקציה מחלקת לכל אחד דבר תורה.")
    ]
    var body: some View {
        ZStack {
            Color.wine.ignoresSafeArea()
            VStack(spacing: 20) {
                HStack { Spacer(); Button("דלג", action: done).font(.headline).padding() }
                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { i in
                        VStack(spacing: 22) {
                            Image(systemName: pages[i].0).font(.system(size: 80)).foregroundStyle(Color.gold)
                            Text(pages[i].1).font(.system(size: 32, weight: .black, design: .serif)).multilineTextAlignment(.center)
                            Text(pages[i].2).font(.title3).multilineTextAlignment(.center)
                        }.padding(32).tag(i)
                    }
                }
                .tabViewStyle(.page)
                Button { if page < pages.count - 1 { withAnimation { page += 1 } } else { done() } } label: {
                    Text(page < pages.count - 1 ? "הלאה" : "לשולחן!").font(.title3.bold()).frame(maxWidth: .infinity).padding(.vertical, 15)
                        .background(Color.gold, in: Capsule()).foregroundStyle(.black)
                }.padding(24)
            }
            .foregroundStyle(.white)
        }
    }
}
