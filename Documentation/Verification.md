# Verification

Executed December 29, 2026 on Xcode 27.0, using the iOS 27.0 SDK and iPhone 18 Pro simulator. The app target uses Swift 6 and complete concurrency checking, iOS 17 minimum deployment. All checks below are local development evidence, not production security or App Store certification.

## Final executed results

| Check | Result |
|---|---|
| Debug simulator compilation (app, unit and UI targets) | Succeeded |
| App-hosted XCTest suite | 7 passed, 0 failures |
| Actual application XCUITest suite | 2 passed, 0 failures |
| Unsigned generic iOS Release archive | Succeeded |
| Screenshots | Four actual UI-test captures, visually reviewed |

### Unit tests

- Reject a non-demo address and malformed code without a service call; normalize a valid demo address.
- Service rejection, retry success, duplicate-submit suppression and sign-out.
- A starts, cancel, B starts and succeeds, A completes successfully despite cancellation; B remains authenticated.
- Cancelled A fails after B succeeds; B remains authenticated with no stale error.
- Cancelled A fails while B is still working; B retains ownership of its task, and cancellation of B prevents its later completion from committing.
- Sign-out revokes a pending request; its uncooperative completion cannot authenticate.
- Verify the concrete local fake accepts its known fixture and rejects a wrong synthetic code.

The race tests explicitly synchronize on registered continuations, resolve them in the requested order, await the real owned operations and assert state. They contain no sleeps or timing-based assertions. The demo fixture constructor is private; only validated input can reach the service protocol.

### UI tests

Launch the actual app through its Xcode UI target. Verify initial signed-out screen, exact invalid-address and rejected-code messages, masked accessibility value not exposing the demo code, native reveal/hide controls, retry, current synthetic identity, sign-out, working state and cancellation. The cancellation UI test uses a Debug-only longer simulated service latency to make the cancel control observable; production behavior uses the same state machine. No real identity or network is involved. Screenshot attachments from this final run are included as [signed-out](Screenshots/signed-out.png), [working](Screenshots/working.png), [rejected](Screenshots/rejected.png), [authenticated](Screenshots/authenticated.png). Secure field contents are not visible in those captures; reveal/hide and successful submission were separately asserted in the UI test.

## Scope and limitations

- The unsigned archive verifies a device-slice Release compile, not installation on physical hardware or distribution signing. No App Store submission, release, or external service was used.
- UIKit security behavior beyond the tested secure-field accessibility state and reveal/hide, physical keyboard and paste handling, VoiceOver, Dynamic Type, dark-mode visuals, iPad and physical-device behavior remain manual acceptance checks. No claim of production security or accessibility certification is made.
- The demonstration intentionally has no identity provider, network calls, real credentials, tokens, keychain, account registration, persistent auth state, or third-party dependencies. The public sample code is a fixture, not a secret.

## Technical baseline (migration context)

The prior dependency-backed workspace could not build locally: CocoaPods base configuration and framework input/output file lists were missing, and its iOS 12 deployment target was below Xcode 27's supported range. No dependency installation or service access was attempted. AuthFlow is a standalone newly implemented exercise; no previous implementation, configuration or assets are required to build it.


## Native accessibility update — December 30, 2026

All 23 local tracked blobs were confirmed byte-identical (Git blob IDs) to
published baseline 22e1ca3a448458287607b5452a9c1c100f1311c5 before edits.
Xcode 27.0, Apple Swift 6.4 toolchain, iPhone 18 Pro simulator / iOS 27.0.
Build/test execution was low priority with two jobs and parallel testing
disabled. No global accessibility setting was changed.

**Final** Debug generic arm64 iOS simulator build-for-testing succeeded.
Actual complete simulator suite: **11 passed, 0 failed, 0 skipped**
(8 app-hosted XCTest + 3 XCUITest), verified against the final xcresult.
The dedicated simulator was shut down afterward.

- Added native UIKit unit test creates the actual bridge field and coordinator,
  verifies label/identifier/hint, preferred-font adjustment, zero/partial/full
  character-count accessibility value, editing-changed binding propagation,
  enabled state and disabled-value text, visibility toggle, preservation of
  actual synthetic content, and replacement binding ownership.
- Added actual XCUITest queries the native SecureTextField/TextField role
  transition, label, empty and filled character-count values, and explicit
  unavailable value while working. It verifies the synthetic code is not
  returned as the queried accessibility value, checks the named working element
  and cancels the request. Both prior UI cases also passed unchanged in purpose
  (the revealed value assertion now expects the count, not raw code).
- The first UI run exposed a mismatch: a natively disabled UITextField still
  appeared enabled via XCUI. An attempted explicit trait assignment caused
  stale secure/plain role classification in the next run. That change was
  reverted; the final implementation preserves native traits and verifies
  explicit unavailable status in the value instead. Native isEnabled remains
  checked in the hosted test; final XCUI isEnabled classification is not claimed.

Local ignored evidence:
`.build/AccessibilityVerifiedBuild.log`,
`.build/AccessibilityVerifiedTests.log`,
`.build/AuthFlow-AccessibilityVerifiedTests.xcresult`.
Initial diagnostic iterations are also retained locally. Simulator logs include
routine launch-metrics and runtime accessibility-bundle warnings; the final
test result is successful, not a warning-free run.

The actual tests query accessibility metadata and use normal UI automation,
not VoiceOver. Focus requests, spoken announcements, large Dynamic Type
layout, hardware keyboard/paste, iPad/physical device and accessibility
certification remain unverified. No new archive or reviewed/replaced public
screenshots were produced. No real accounts, credentials or network were used.


## Optional synthetic Keychain lab — December 30, 2026

Verified all 23 local tracked blobs against published baseline
ceb272f16997dfc8afcf97d0c75718425d98cb93 before editing; the seven prior
published accessibility edits remained intact. Xcode 27.0, Apple Swift 6.4,
iPhone 18 Pro/iOS 27.0, one headless simulator, low-priority jobs=2.
No signing, access-group entitlement, sync or system-setting change.

- Debug generic arm64 iOS simulator build-for-testing succeeded.
- Complete actual suite: **13 passed, 0 failed, 1 skipped** (9 hosted unit
  tests passed, 4 actual XCUITest passed, one real integration skip),
  confirmed from xcresulttool.
- A fake in-memory MarkerStorage verifies serialized MarkerVault CRUD, explicit
  duplicate/missing errors and fixed marker values, including mapping of
  Security status codes. It is not a Keychain substitute or production fallback.
- The new UI case opens the lab, checks its initial no-operation status and
  four explicit controls, and closes it without pressing any storage action.
  Existing auth/session/accessibility cases also passed.
- The actual simulator-only integration test attempted SecItemAdd for a unique
  synthetic service/account. It received **OSStatus -34018 (errSecMissingEntitlement)**
  in the unsigned simulator build and explicitly skipped before any successful
  insertion. No actual read/update/delete or cleanup of a created item was
  needed or verified. The test code includes a deferred exact-item cleanup and
  absent-item assertion for environments in which creation succeeds. We did not
  add entitlements, change signing, circumvent restrictions or access host
  Keychain. Real Security.framework CRUD remains unverified.

Ignored evidence: `.build/KeychainBuild.log`, `.build/KeychainTests.log`,
`.build/AuthFlow-KeychainTests.xcresult`. The simulator was shut down and
verified no booted simulators. No physical-device lock protection, persistence
across app restart/uninstall, biometric behavior, real credentials, external
authentication, new archive or reviewed/replaced public screenshots were tested.
