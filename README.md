# AuthFlow

**A native iOS authentication-flow exercise in request ownership and session safety.**

An intentionally local, synthetic sign-in experience built with Swift 6, SwiftUI and a small UIKit secure-text adapter. The interesting question is not how to display a login form. It's how to stop old asynchronous requests from changing the current session.

## Screenshots

<p>
  <img src="Documentation/Screenshots/signed-out.png" width="225" alt="Signed-out AuthFlow demo form">
  <img src="Documentation/Screenshots/working.png" width="225" alt="AuthFlow working state with Cancel request">
  <img src="Documentation/Screenshots/authenticated.png" width="225" alt="Authenticated synthetic identity and Sign out">
</p>

Actual iPhone simulator captures from the UI test suite. See also the [rejected-code state](Documentation/Screenshots/rejected.png).

## Try the demo

Open `AuthFlow.xcodeproj` in Xcode with Swift 6 support (verified with Xcode 27.0) and choose the **AuthFlow** scheme on an iPhone simulator (iOS 17+ deployment target). No dependency installation, backend, API keys or sign-in accounts are required.

- Tap **Fill demo** and **Sign in** to enter a synthetic session (`alex@example.test`, code `482619`).
- Tap **Fill rejected** and submit to see a rejection, then retry with the valid demo code.
- Cancel an active sign-in request, then start another one. Sign out to return to the form.

Use only `example.test` addresses and synthetic codes. This demo does not create an account, store credentials, issue tokens, or connect to an authentication provider.

## Design and engineering

- **Explicit state:** `signedOut(message:)`, `working(requestID:)`, `authenticated(profile:)`. The root SwiftUI view is derived from the session state, not a separate navigation flag.
- **Ownership:** `AuthSession` is main-actor isolated. It revokes a request ID before asking its task to cancel. An eventual response can commit only if it still owns that ID.
- **Dependency injection:** `AuthService` is a small `Sendable` protocol. The app uses `LocalDemoAuthService`; tests supply an actor-backed controllable fake that deliberately ignores cancellation.
- **UIKit interoperability:** `SecureCodeField` wraps a real `UITextField` with `UIViewRepresentable`, platform secure entry, selection preservation on visibility toggles and a SwiftUI binding rather than duplicating password state.
- **Privacy:** local in-memory input and session state; no account, analytics, network, persistence, real credentials or third-party dependencies. The built-in code is a public test fixture, **not a secret**.

See [architecture decisions](Documentation/Architecture.md) for transitions, cancellation invariants and production exclusions.

## Verification

**Verified:** 7 app-hosted unit tests and 2 UI tests passed on iPhone 18 Pro/iOS 27.0; unsigned generic iOS Release archive succeeded.

Run from the repository root using a compatible iPhone simulator installed in Xcode:

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcodebuild -project AuthFlow.xcodeproj -scheme AuthFlow \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=latest' \
  -derivedDataPath .build/Modern -parallel-testing-enabled NO \
  CODE_SIGNING_ALLOWED=NO test
```

Adjust the simulator model and OS to your installed runtime. The test suite includes deterministic, continuation-controlled reproduction of a cancelled request completing after a newer successful request. It awaits the actual operation completion instead of assuming a delay or task scheduling order, and checks the current profile and stale error behavior. UI tests exercise the actual app target, validation, visibility toggling, failure, retry, cancellation and sign-out.

The generated project is checked in; `Scripts/generate_project.py` and `Scripts/generate_icon.py` reproduce its structure and original icon using Python's standard library. See [executed checks and limitations](Documentation/Verification.md).

Created for demonstration by Vladislav Tugolukov. This is not a production authentication system or a shipped product.
