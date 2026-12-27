import Foundation
import Testing
@testable import LauncherCore

struct OnboardingTests {
    let defaults = UserDefaults(suiteName: "OnboardingTests-\(UUID().uuidString)")!

    @Test func existingUsersSeeNothing() {
        #expect(Onboarding(defaults: defaults).page == nil)
    }

    @Test func newInstallGoesThroughBothPagesOnce() {
        let onboarding = Onboarding(defaults: defaults)
        onboarding.start()
        #expect(onboarding.page == .welcome)
        onboarding.acceptEula(at: Date(timeIntervalSince1970: 1_000))
        #expect(onboarding.page == .setup)
        #expect(defaults.integer(forKey: Onboarding.revisionKey) == Onboarding.eulaRevision)
        #expect(defaults.double(forKey: Onboarding.dateKey) == 1_000)
        onboarding.finish()
        #expect(onboarding.page == nil)
        #expect(defaults.integer(forKey: Onboarding.revisionKey) == Onboarding.eulaRevision)
    }

    @Test func leavingHalfwayKeepsThePage() {
        Onboarding(defaults: defaults).start()
        #expect(Onboarding(defaults: defaults).page == .welcome)
        Onboarding(defaults: defaults).acceptEula()
        #expect(Onboarding(defaults: defaults).page == .setup)
    }
}
