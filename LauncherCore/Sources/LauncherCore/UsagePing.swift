import Foundation

/// The anonymous daily usage count, so we know roughly how many people use
/// DH Launcher. The same ping as the other Digital Habits tools.
///
/// At most once per UTC day, when the app comes to the front, it sends
/// `{ "product": "launcher", "platform": "ios", "key": "<uuid>" }` to the
/// planner. A widget tap opens the app first, so using the widget counts.
///
/// The key is a random id that is replaced at the start of each calendar
/// month (UTC), so no two months of one install can be linked. Nothing about
/// the user's list, apps or settings is sent. The user can turn it off in
/// Settings (`LauncherSettings.usagePing`, on by default).
///
/// This type holds the rules only; the app does the sending.
public enum UsagePing {
    public static let url = URL(string: "https://plan.digitalhabits.org/api/ping")!
    public static let product = "launcher"
    public static let platform = "ios"

    /// What the app keeps between pings. Not in the App Group: the widget
    /// never pings, and the key must not travel with the user's list.
    public struct State: Codable, Equatable, Sendable {
        /// "YYYY-MM" (UTC) that `key` belongs to.
        public var month: String
        /// Lowercase UUID, as the planner's route requires.
        public var key: String
        /// "YYYY-MM-DD" (UTC) of the last ping the planner accepted.
        public var lastDay: String?

        public init(month: String, key: String, lastDay: String? = nil) {
            self.month = month
            self.key = key
            self.lastDay = lastDay
        }
    }

    /// "YYYY-MM-DD" in UTC.
    public static func utcDay(_ date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    /// The state to send with now, or nil when today is already counted.
    /// It keeps the stored key within its month and makes a new one after.
    /// The caller saves the result before sending, so a retry after a lost
    /// reply reuses the key and the day is not counted twice.
    public static func pending(stored: State?, now: Date, newKey: () -> UUID = UUID.init) -> State? {
        let today = utcDay(now)
        if stored?.lastDay == today { return nil }
        let month = String(today.prefix(7))
        if let stored, stored.month == month, isValidKey(stored.key) {
            return State(month: month, key: stored.key, lastDay: stored.lastDay)
        }
        return State(month: month, key: newKey().uuidString.lowercased())
    }

    /// The request body. It holds only product, platform and key.
    public static func body(key: String) -> Data {
        // Fixed field order keeps the body easy to check in tests.
        Data(#"{"product":"\#(product)","platform":"\#(platform)","key":"\#(key)"}"#.utf8)
    }

    static func isValidKey(_ key: String) -> Bool {
        key.range(of: #"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"#,
                  options: .regularExpression) != nil
    }
}
