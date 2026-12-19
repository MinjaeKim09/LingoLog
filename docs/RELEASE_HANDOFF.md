## November 16, 2026 — release preflight fixes

- Deployed `generateDailyStoryV2` with `APP_STORE_ENVIRONMENT=Production`, Apple app ID `6809499793`, the sandbox fallback for TestFlight, and Groq secret version 1. Groq inference Zero Data Retention is enabled on the Free plan. A synthetic Korean story passed live generation and screening. Earlier builds receive HTTP 410 from `generateDailyStory`; the retired endpoint has no attached secrets. Both former LingoLog Gemini keys were revoked and their secret versions disabled.
- Deployed `translation` with rate limiting keyed to verified App Check token data and an explicit daily-limit response. Cloud Translation has a 25,000-character daily quota. The live translation and Groq endpoints returned HTTP 401 without attestation.
- Excluded `Secrets.plist` from the app target. The signed iPhone-only [1.0 build 5](https://appstoreconnect.apple.com/teams/eab802a4-9213-4723-b560-4ab8a5138ba3/apps/6809499793/testflight/ios/5649dbf1-04e7-4ee1-a6c6-c4b6f63f9d08) is Ready to Submit and assigned to the internal TestFlight group. The local App Store IPA at `/tmp/lingolog-build5-groq-export/LingoLog.ipa` contains neither legacy credential and uses the new Groq route. Build 3 is still the approved App Store submission.
- The former Azure Translator credential returned HTTP 401. Rotated the bundled legacy Gemini key in the separate `stalk market` project, verified generation and batch embeddings using the new credential, updated that project's local configuration, and revoked its exposed key.
- Published the Groq and translation rate-limit disclosures at the existing privacy URL. The iOS app requires fresh consent for Groq. An iPhone 17 Pro simulator on iOS 27.2 saved a word without online translation consent, and the 20 iOS unit tests and 25 backend tests passed.
- Rebuilt the local StoreKit configuration using Xcode's current fixture schema. The iOS 27.2 simulator loaded the local `$2.99` monthly product and passed simulated purchase, restore, and expiration checks. Expiration was tested with automatic renewal disabled. Production receipt validation remains unverified end to end.

## November 2, 2026 — build 3

- Prepared and uploaded version 1.0 build 3 with the app target device family set to iPhone only (UIDeviceFamily `[1]`).
- Signed Release archive: `/tmp/LingoLog-build3.xcarchive`; upload log: `/tmp/lingolog-build3-upload.log`. Xcode reported upload/export succeeded. Apple processing completed; build 3 is Ready to Submit and automatically assigned to the existing main group (one invited tester).
- 19 unit/regression/consent tests passed on the connected physical iPhone; simulator service unavailable due to CoreSimulator version mismatch.
- Build includes current pending iOS data-save, practice-session, story-quota-date, CSV-export, and accessibility changes. Backend changes were not deployed by this upload.
- Paid Apps Agreement verified Active, effective November 2, 2026; bank and tax records also Active. EU trader declaration remains pending.
- Physical TestFlight build 3 installed on the iPhone; existing learning data retained. Active sandbox entitlement recognized, and Apple subscription management displayed Daily Stories at $2.99/month. Live paid story generation succeeded and its quiz loaded with correct-answer feedback. Sandbox renewal cancellation was confirmed by Apple ("You’ve canceled your subscription"); access remains active until expiry, listed as November 2 without a time. Restore Purchases returned after owner authentication without a visible error; the already-active entitlement remained Active. Restoration from an inactive/new installation was not established. Fresh paywall/product loading and purchase remain unverified.
- App Review reported subscription products missing on iPad Air M3 / iPadOS 27.2. This upload does not establish that sandbox loading/purchase is fixed. Verify build 3 from TestFlight before selecting/resubmitting it for App Review.

# LingoLog v1 release handoff

Updated September 10, 2026. Version 1.0 build 2 was rejected under Guideline 2.1 — Information Needed. The subscription group and product remain Ready for Review. Manual release is selected. The canonical response is prepared in `APP_REVIEW_RESPONSE.md`, but it has not been sent and the submission is unchanged.

## Completed and verified

- Apple Developer Program membership is active for team `5699GDC3LT` and renews September 7, 2027.
- App Store Connect app record created: LingoLog, bundle ID `mkim.LingoLog`, SKU `lingolog-ios`, Apple ID `6809499793`, version 1.0.
- Subscription group `Daily Stories` created with ID `22366863`. Monthly product `com.lingolog.dailystories.monthly` created with Apple ID `6809546425`, US price `$2.99`, Apple-converted pricing, all 175 storefronts plus future storefronts, English (U.S.) localization, and review notes.
- Firebase project `lingolog-eed1b` contains both HTTPS functions. App Check is registered with App Attest and team `5699GDC3LT`.
- The iOS Release provider now uses App Attest with the production entitlement, matching Firebase. Debug builds still use the debug provider.
- Translation and Gemini story sharing have separate explicit opt-ins, controls in More, and service-level guards. Reset clears those choices. Tests verify requests are rejected before network/attestation without consent.
- First-language setup has an immediate common-language list when the full network list is unavailable. Simulator verification confirmed selection and onboarding complete in that state, and the translation consent screen renders correctly. iPad Pro 13-inch launch and landscape layout were also checked in Simulator.
- iPad supports all four orientations. Unused JPEGs mislabeled as PNGs and the local StoreKit fixture are excluded from app resources.
- Privacy manifest uses Apple's valid categories for other user content, purchase history, user identifiers, and operational diagnostics. Content associated with a purchase identifier is marked linked.
- Backend verification supports sandbox transactions on a Production service only after a verified environment mismatch. Invalid signatures never cause fallback. Hosted development bypass is rejected.
- The local deployment environment has `DEV_SKIP_APPLE_VERIFICATION=false`, `APP_STORE_ENVIRONMENT=Sandbox`, and Apple app ID `6809499793`. This file is intentionally ignored by Git.
- Downloaded Apple Root CA G3 from Apple's certificate-authority website and verified its subject, dates, and acceptance by Apple's server library. Stored Firebase secret version 2.
- Deployed the tested `translation` and `generateDailyStory` functions successfully on September 7, 2026.
- Backend: 20 tests and lint pass. On September 10, iOS: 18 unit/regression/consent tests passed with `xcodebuild test` on iPhone 17 Pro Max, iOS 26.5 simulator. This does not replace physical-device QA.
- A signed device Release archive succeeds at `/tmp/LingoLog-signed.xcarchive`. App Store export succeeds at `/tmp/LingoLog-AppStore/LingoLog.ipa`; signature inspection confirms Apple Distribution team `5699GDC3LT`, bundle `mkim.LingoLog`, and production App Attest entitlement.
- App Store validation initially found a missing 152×152 iPad icon and invalid bundle package type. Both packaging issues were corrected, all icon assets were converted to real PNG files, and the corrected `/tmp/LingoLog-signed-v2.xcarchive` passed every App Store validation check.
- LingoLog 1.0 build 1 was uploaded successfully to App Store Connect. Its export-compliance declaration is complete and it is Ready to Submit.
- Build 2 includes `ITSAppUsesNonExemptEncryption=false` and the production privacy-policy link. Its signed archive succeeded at `/tmp/LingoLog-build2.xcarchive`, it was uploaded successfully, reached Ready to Submit, and is selected and saved on App Store version 1.0.
- App Store copy and screenshot shot list are in `APP_STORE_METADATA.md`.
- Four final iPhone screenshots with fictional Korean vocabulary are in `app-store-screenshots/upload-6.5` at App Store-ready 1284×2778 resolution, including the `$2.99/month` paywall. Native 1320×2868 captures are retained in the parent folder.
- The public support, privacy, and terms pages are live through GitHub Pages. Support email `kim.minjae@nyu.edu` was confirmed by the owner.
- App Store Connect uses Education as the primary category and a 4+ age rating. The privacy label is published with user content, user/device identifiers, and purchase history linked to the user; operational diagnostics are not linked; no data is used for tracking.
- The App Store Support URL and Privacy Policy URL are populated with the live GitHub Pages site.
- The app itself is priced Free and is available in all 175 App Store countries and regions on release. The optional Daily Stories subscription remains US `$2.99/month` with Apple-converted storefront pricing.
- The three-item package was submitted to Apple on September 8, 2026 at 5:48 PM: iOS app version 1.0 build 2, the `Daily Stories` subscription group, and the `Daily Stories Monthly` subscription. Submission ID: `9333e820-85cf-46df-87f4-be5c225952a6`. The current App Store Connect review page shows the app version as `Rejected` with `2.1.0 Performance: App Completeness`; the subscription group and product show `Ready for Review`.
- A clean 13-inch iPad screenshot was captured at the required 2064×2752 resolution, saved as `app-store-screenshots/05-ipad-home.png`, and uploaded to version 1.0.
- The current working tree contains an uncommitted Gemini model/schema change in `functions/index.js`; automated helper tests pass, but this change is not evidence that the deployed backend revision has changed.
- Partial physical smoke QA completed September 10, 2026 on iPhone 13 Pro Max running iOS 27.0: LingoLog launched; More showed an active Daily Stories entitlement; Apple sandbox subscription management opened and showed `$2.99 per month`; Privacy and Terms opened; a fictional `hello` entry translated successfully through live Google Cloud Translation and was not saved; an existing story opened; and its comprehension quiz completed `4 of 4 correct`. Restore Purchases reached the Apple Account password prompt and was canceled without credentials, so restore remains unverified.

## Support site

The simple support, privacy, and terms pages are stored directly in `docs/` and published from the `ui-overhaul` branch's `/docs` folder at https://minjaekim09.github.io/LingoLog/. The app and App Store Connect link to the live privacy policy at `privacy.html`.

## Requires owner / App Store completion

- Final subscription pricing is approved at US $2.99/month; the local StoreKit fixture matches.
- Confirm paid development team and distribution signing in Xcode. Enable App Attest on the registered App ID if required.
- Paid Apps Agreement accepted; its status is `Pending User Info`. The U.S. W-9 is now Active. Add a bank account and complete the EU Digital Services Act trader-status declaration personally.
- The subscription review screenshot and four iPhone App Store screenshots are uploaded.
- Record the numeric App Store app ID in `APPLE_APP_ID`; set `APP_STORE_ENVIRONMENT=Production` when ready to handle real purchases. The code then also accepts verified sandbox review/TestFlight purchases.
- Verify provider key restrictions, Gemini key billing/data-processing configuration, and live Firestore rules. Their deployed values have not been audited.
- Register an authorized simulator debug token if simulator online testing is needed; verify production App Attest on a physical device.

## Remaining release gates

- Verify successful translation/story requests, invalid attestation, real sandbox purchase, restore, expiry/cancellation, and quota recovery against the deployed backend.
- Test physical iPhone and iPad, iPad landscape, VoiceOver, larger text, dark mode, notifications, export, reset, offline errors, and upgrade behavior.
- Complete any remaining Mac/Apple Vision Pro availability and accessibility declarations.
- Complete any remaining desired TestFlight testing.
- Monitor App Store Connect and the support email for App Review questions or a decision. Manual release is selected, so an approval will still require releasing version 1.0 from App Store Connect.

## App Review response status

**App Review response prepared; not sent. Submission unchanged.**

The seven requested answers and the recording script are in [`APP_REVIEW_RESPONSE.md`](APP_REVIEW_RESPONSE.md). Before sending the same finalized text in both App Review Reply and App Review Information → Notes, the account holder must add the playable physical-iPhone recording and actual device/build/date details, verify the live purchase and App Attest path, test a physical iPad, confirm asset provenance, and recheck Paid Apps Agreement, banking, and EU trader-status requirements.

Remaining work is evidence-gated, not a demonstrated reason to replace build 2. Partial physical smoke QA is recorded above, but it is not the requested continuous recording of the complete TestFlight build 2 flow:

| Action | Owner | Evidence / completion criterion |
| --- | --- | --- |
| Record normal flow on physical iPhone using TestFlight build 2 | Account holder / tester | Playable recording with actual device, public OS, build, date, paywall/legal links, purchase, story, quiz, restore, and management |
| Verify paid functionality and production App Attest | Account holder / backend maintainer | Successful sandbox purchase → unlock → story → quiz → restore/manage, plus deployed `Production` environment verification |
| Test supported physical iPad | Account holder / tester | Actual portrait and landscape results, including accessibility and offline/error checks |
| Finish business setup | Account holder | Current Paid Apps Agreement, bank, and EU trader-status records |
| Confirm asset provenance | Account holder | Ownership/license confirmation for every bundled asset before claiming no authorization documents apply |
| Finalize seven answers | Maintainer, then account holder | Identical finalized `APP_REVIEW_RESPONSE.md` text pasted to Reply and Notes |

## Known limits

The backend still has no automatic expiry for story/quota records; the drafted policy discloses this instead of promising a retention limit that does not exist. Data-reset in the app is local only. Existing Swift concurrency warnings remain warnings under the project's current Swift language mode. The signed archive and production App Attest entitlement were verified previously, but physical-device runtime, live purchases, and production App Attest behavior remain unverified.
