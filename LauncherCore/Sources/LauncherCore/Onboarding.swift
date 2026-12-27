import Foundation

/// Which first-launch page a new install is on: the welcome (with the End User
/// License Agreement), then the three set-up steps. People who already use the
/// app never see either.
///
/// Kept in the app's own UserDefaults, so someone who leaves halfway (the
/// set-up steps happen on the home screen) comes back to the same page.
public struct Onboarding {
    public enum Page: String, Sendable { case welcome, setup }

    /// Raise it when the agreement changes in a way people must agree to again.
    /// (Asking again also needs code: today only new installs are asked.)
    public static let eulaRevision = 1

    static let pageKey = "onboarding.page"
    static let revisionKey = "eula.acceptedRevision"
    static let dateKey = "eula.acceptedAt"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// The page to show, or nil when there is nothing (left) to show.
    public var page: Page? {
        defaults.string(forKey: Self.pageKey).flatMap(Page.init)
    }

    /// Call on a new install, before the starter apps are saved.
    public func start() {
        defaults.set(Page.welcome.rawValue, forKey: Self.pageKey)
    }

    /// The person agreed to the End User License Agreement: on to the set-up steps.
    public func acceptEula(at date: Date = Date()) {
        defaults.set(Self.eulaRevision, forKey: Self.revisionKey)
        defaults.set(date.timeIntervalSince1970, forKey: Self.dateKey)
        defaults.set(Page.setup.rawValue, forKey: Self.pageKey)
    }

    public func finish() {
        defaults.removeObject(forKey: Self.pageKey)
    }
}
