import Foundation
import Testing
@testable import LingoLog

@Suite(.serialized)
struct CloudConsentTests {
    @Test func translationRejectsBeforeMakingAnUnauthorisedRequest() async {
        let defaults = UserDefaults.standard
        let previous = defaults.object(forKey: CloudConsent.translationKey)
        defer { defaults.set(previous, forKey: CloudConsent.translationKey) }
        defaults.set(false, forKey: CloudConsent.translationKey)
        do {
            _ = try await TranslationService.shared.translate(text: "hello", from: "en", to: "ko")
            Issue.record("Translation proceeded without consent")
        } catch {
            #expect(error is CloudConsent.ConsentRequired)
        }
    }

    @Test func storiesRejectBeforeAttestationOrSubscriptionChecks() async {
        let defaults = UserDefaults.standard
        let previous = defaults.object(forKey: CloudConsent.storiesKey)
        let legacyKey = "geminiStoriesConsent.v1"
        let legacyConsent = defaults.object(forKey: legacyKey)
        defer {
            defaults.set(previous, forKey: CloudConsent.storiesKey)
            defaults.set(legacyConsent, forKey: legacyKey)
        }
        defaults.set(false, forKey: CloudConsent.storiesKey)
        defaults.set(true, forKey: legacyKey)
        do {
            _ = try await StoryGenerationService.shared.generateStory(words: [], language: "ko", languageName: "Korean", subscriptionJWS: nil)
            Issue.record("Story generation proceeded without consent")
        } catch {
            #expect(error is CloudConsent.ConsentRequired)
        }
    }
}
