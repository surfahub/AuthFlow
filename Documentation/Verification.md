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
