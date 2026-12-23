import UserNotifications

/// תזכורת ביום שישי, עם שם הפרשה של אותו שבוע. 8 שבועות קדימה, מתחדש בכל פתיחה.
enum Reminder {
    static func schedule(on: Bool, hour: Int) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard on else { return }
        let cal = Calendar.current
        let upcoming = Library.weeks.filter { $0.date >= Week.iso.string(from: Date()) }.prefix(8)
        for week in upcoming {
            guard let friday = cal.date(byAdding: .day, value: -1, to: week.day) else { continue }
            var comps = cal.dateComponents([.year, .month, .day], from: friday)
            comps.hour = hour
            guard let fire = cal.date(from: comps), fire > Date() else { continue }
            let content = UNMutableNotificationContent()
            content.title = "שולחן שבת – פרשת \(week.name)"
            content.body = week.slugs.first.flatMap { Library.parasha($0)?.kidQ } ?? "דבר תורה קצר מחכה לשולחן."
            content.sound = .default
            center.add(UNNotificationRequest(identifier: week.date, content: content,
                                             trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
        }
    }

    static func ask(_ done: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { ok, _ in
            DispatchQueue.main.async { done(ok) }
        }
    }
}
