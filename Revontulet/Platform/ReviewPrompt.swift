import Foundation

/// Decides when to ask for an App Store review: after five different days of use, at most once
/// per app version. Stays on the device.
struct ReviewPrompt {
    static let requiredDays = 5

    var defaults = UserDefaults.standard
    var version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""

    var isDue: Bool {
        defaults.integer(forKey: "reviewDaysUsed") >= Self.requiredDays
            && defaults.string(forKey: "reviewAskedVersion") != version
    }

    func recordUse(on date: Date = Date(), calendar: Calendar = .current) {
        if let last = defaults.object(forKey: "reviewLastDay") as? Date,
           calendar.isDate(last, inSameDayAs: date) { return }
        defaults.set(date, forKey: "reviewLastDay")
        defaults.set(defaults.integer(forKey: "reviewDaysUsed") + 1, forKey: "reviewDaysUsed")
    }

    /// iOS never tells whether the dialog was shown, so asking counts as shown.
    func markAsked() {
        defaults.set(version, forKey: "reviewAskedVersion")
        defaults.set(0, forKey: "reviewDaysUsed")
    }
}
