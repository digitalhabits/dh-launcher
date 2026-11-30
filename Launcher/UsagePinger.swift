import Foundation
import UIKit
import LauncherCore

/// Sends the anonymous daily usage count (rules in `UsagePing`). Release
/// builds only: Debug builds from Xcode and the simulator never ping.
@MainActor
final class UsagePinger {
    private static let stateKey = "usagePing"
    private let defaults: UserDefaults
    private var inFlight = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Call when the app comes to the front, and when the switch is turned on.
    /// A failed ping is tried again the next time the app comes to the front.
    func sendIfDue(enabled: Bool) {
        #if DEBUG
        return
        #else
        guard enabled, !inFlight,
              let state = UsagePing.pending(stored: loadState(), now: Date())
        else { return }
        // Keep the key before sending, so a retry after a lost reply reuses it.
        guard saveState(state) else { return }
        inFlight = true

        var request = URLRequest(url: UsagePing.url, timeoutInterval: 20)
        request.httpMethod = "POST"
        request.setValue("text/plain", forHTTPHeaderField: "content-type")
        request.httpBody = UsagePing.body(key: state.key)

        // A widget tap opens the app and leaves it at once. Ask iOS for a
        // few seconds in the background so the ping can finish.
        var task = UIBackgroundTaskIdentifier.invalid
        task = UIApplication.shared.beginBackgroundTask(withName: "usage-ping") {
            UIApplication.shared.endBackgroundTask(task)
        }
        Task {
            defer {
                inFlight = false
                UIApplication.shared.endBackgroundTask(task)
            }
            // No cookies, no cache, nothing stored about the request.
            let session = URLSession(configuration: .ephemeral)
            defer { session.finishTasksAndInvalidate() }
            guard let (_, response) = try? await session.data(for: request),
                  let http = response as? HTTPURLResponse,
                  (200..<300).contains(http.statusCode)
            else { return }
            var sent = state
            sent.lastDay = UsagePing.utcDay(Date())
            saveState(sent)
        }
        #endif
    }

    private func loadState() -> UsagePing.State? {
        guard let data = defaults.data(forKey: Self.stateKey) else { return nil }
        return try? JSONDecoder().decode(UsagePing.State.self, from: data)
    }

    @discardableResult
    private func saveState(_ state: UsagePing.State) -> Bool {
        guard let data = try? JSONEncoder().encode(state) else { return false }
        defaults.set(data, forKey: Self.stateKey)
        return true
    }
}
