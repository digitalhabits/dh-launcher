import Foundation
import Testing
@testable import LauncherCore

struct UsagePingTests {
    /// 2026-11-30 23:30 UTC, which is already 1 December in Copenhagen.
    let lateNov30 = Date(timeIntervalSince1970: 1_796_081_400)
    let fixedKey = UUID(uuidString: "0F1E2D3C-4B5A-4978-8695-A4B3C2D1E0F0")!

    @Test func dayIsUTC() {
        #expect(UsagePing.utcDay(lateNov30) == "2026-11-30")
    }

    @Test func firstPingMakesALowercaseKey() throws {
        let state = try #require(UsagePing.pending(stored: nil, now: lateNov30, newKey: { fixedKey }))
        #expect(state.month == "2026-11")
        #expect(state.key == "0f1e2d3c-4b5a-4978-8695-a4b3c2d1e0f0")
        #expect(state.lastDay == nil)
        #expect(UsagePing.isValidKey(state.key))
    }

    @Test func onceADay() {
        let sent = UsagePing.State(month: "2026-11", key: "0f1e2d3c-4b5a-4978-8695-a4b3c2d1e0f0", lastDay: "2026-11-30")
        #expect(UsagePing.pending(stored: sent, now: lateNov30) == nil)
    }

    @Test func sameMonthKeepsTheKey() throws {
        let stored = UsagePing.State(month: "2026-11", key: "0f1e2d3c-4b5a-4978-8695-a4b3c2d1e0f0", lastDay: "2026-11-29")
        let state = try #require(UsagePing.pending(stored: stored, now: lateNov30, newKey: { UUID() }))
        #expect(state.key == stored.key)
    }

    @Test func unsentKeyIsReusedOnRetry() throws {
        // Saved before sending, reply lost: the same key goes again.
        let stored = UsagePing.State(month: "2026-11", key: "0f1e2d3c-4b5a-4978-8695-a4b3c2d1e0f0")
        let state = try #require(UsagePing.pending(stored: stored, now: lateNov30, newKey: { UUID() }))
        #expect(state.key == stored.key)
    }

    @Test func newMonthNewKey() throws {
        let stored = UsagePing.State(month: "2026-10", key: "0f1e2d3c-4b5a-4978-8695-a4b3c2d1e0f0", lastDay: "2026-10-31")
        let state = try #require(UsagePing.pending(stored: stored, now: lateNov30, newKey: { UUID() }))
        #expect(state.month == "2026-11")
        #expect(state.key != stored.key)
    }

    @Test func badStoredKeyIsReplaced() throws {
        let stored = UsagePing.State(month: "2026-11", key: "NOT-A-KEY")
        let state = try #require(UsagePing.pending(stored: stored, now: lateNov30, newKey: { fixedKey }))
        #expect(state.key == "0f1e2d3c-4b5a-4978-8695-a4b3c2d1e0f0")
    }

    @Test func bodyHoldsOnlyProductPlatformAndKey() throws {
        let data = UsagePing.body(key: "0f1e2d3c-4b5a-4978-8695-a4b3c2d1e0f0")
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: String])
        #expect(json == ["product": "launcher", "platform": "ios", "key": "0f1e2d3c-4b5a-4978-8695-a4b3c2d1e0f0"])
        #expect(data.count <= 256)
    }

    @Test func pingIsOnByDefaultAndOldSettingsKeepIt() throws {
        #expect(LauncherSettings.default.usagePing)
        let old = Data(#"{"alignment":"leading"}"#.utf8)
        #expect(try JSONDecoder().decode(LauncherSettings.self, from: old).usagePing)
    }
}
