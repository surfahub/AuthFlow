# Architecture decisions

## Goal

A small, maintainable authentication flow with predictable state under overlapping asynchronous work, not a generic networking tutorial. All authentication is synthetic and offline.

## 1. State drives the root view

```mermaid
stateDiagram-v2
    [*] --> SignedOut
    SignedOut --> SignedOut: validation fails
    SignedOut --> Working: valid submission + unique ID
    Working --> SignedOut: current failure / cancel
    Working --> Authenticated: current success
    Authenticated --> SignedOut: sign out
```

`AuthSession` is an `@Observable @MainActor` owner. The app injects an `AuthService` at composition. The main view switches on its enum state: no independent is-loading flag, user value, or reactive navigation step can disagree. Duplicate submits while working or authenticated are ignored. Input validation runs before the service boundary; only ASCII six-digit demo codes and normalized `example.test` addresses are accepted. `DemoInput` has a private initializer, so callers cannot bypass this validator when constructing the service input. The screen clears its demo code after success and clears both form fields after sign-out. The demo intentionally does not preserve an authenticated session across app launch.

## 2. Cancellation is advisory; request identity is authoritative

Swift task cancellation is cooperative. A callback-style adapter, remote service or uncooperative fake can deliver a result even after cancellation. The request's identity is captured at submission, before the asynchronous service call. `cancel` and `signOut` revoke the ID by publishing signed-out state and clear the owned task handle **before** cancelling the old task. After the await, success or failure can mutate state only when the currently working ID matches the captured ID. This same guard also prevents an old request from clearing a newer task handle. Main-actor isolation serializes state publication but does not itself guarantee response ordering.

```mermaid
sequenceDiagram
    participant UI
    participant Session as MainActor session
    participant Service as Controlled service
    UI->>Session: Submit A
    Session->>Service: authenticate(A)
    UI->>Session: Cancel A (revoke first)
    UI->>Session: Submit B
    Session->>Service: authenticate(B)
    Service-->>Session: B succeeds
    Session-->>UI: Authenticated(B)
    Service-->>Session: A succeeds or fails late
    Note over Session: A is no longer current; ignore
```

Deterministic tests wait until each invocation has registered its continuation, explicitly resolve B first, await B's task, then resolve A and await A's task. Other tests force a stale A failure while B is still working and confirm cancelling B still cancels the correct task. A test exercising the concrete local service has no timing-based pass/fail assertion. Debug-only UI test configuration extends the local artificial latency to make the cancel button reliably testable without changing the production state logic.

## 3. Deliberate UIKit interoperation

Keep one platform text-input boundary. The UIKit field implements native secure-text entry and keyboard behavior; SwiftUI owns current input through the binding. The coordinator forwards editing-changed events. The update method applies external state and secure visibility, preserving the caret selection when the field toggles. The rest of the screen is SwiftUI. This is an example of selective interoperation, not a wholesale UIKit rewrite or a manual bullet-masking algorithm.

## 4. Accessibility and secure-input presentation

The native UITextField has a stable identifier/label and a synthetic-code hint.
Its explicit accessibility value reports how many characters are entered,
including when visual reveal is enabled; when working it additionally states
that the field is unavailable. The coordinator updates that value for UIKit
editing-changed events and SwiftUI updates. The actual input and selection
remain native. Visual reveal is intentional and does not turn this demo into
a security boundary: native editing or other platform text APIs may still
access the visually revealed text. The count does not claim cryptographic
erasure or production credential protection.

The bridge applies UIKit isEnabled and SwiftUI disabled environment, without
overriding UIKit's dynamic native accessibility traits. During testing,
manually assigning these traits made the secure/plain XCUI role stale; this
approach was abandoned. The disabled state is verified against native UIKit
properties, while the app's non-sensitive value explicitly communicates
unavailability in the accessibility tree. No promise is made about XCUI's
separate isEnabled classification.

The SwiftUI screen gives errors a descriptive label, combines the working
state into a single named element, hides decorative icons, and requests
VoiceOver focus on errors and the authenticated heading. Accessibility text
sizes use vertically arranged demo actions; the UIKit field uses the preferred
body font and content-size adjustment. Actual VoiceOver focus behavior,
spoken output, full keyboard interaction and large-text visual checks remain
manual verification tasks.

## 5. Optional Keychain storage exercise

The Keychain lab is independent of authentication. Opening or closing the sheet,
launching the app, signing in and signing out perform no Keychain operation.
Only an explicit button calls MarkerVault, an actor that serializes synchronous
Security.framework requests off the main actor. The UI disables its operation
buttons during a request.

The app uses one fixed generic-password-class item, with service
`com.surfahub.authflow.sample-marker.v1` and account `synthetic-marker`.
Only the fixed fictional Sample A and Sample B values are supported; neither is
a password, demo access code, profile, token or session. Each query contains the
exact service, account, class and nonsynchronizable flag. Create uses
WhenUnlockedThisDeviceOnly; update replaces only the marker data, not the
item identity. Read matches one item and accepts only known marker values.
Duplicate and missing-item errors are explicit; there is no implicit upsert,
enumeration, wildcard query, shared access group, cloud sync, or biometric
policy. Delete targets the exact item. No custom entitlements are added.

The sample can persist beyond the app process until explicitly removed;
sign-out has no effect on it, and no marker can create or restore a session.
Device-lock, backup, uninstall/reinstall, and physical-device protection
behavior are not asserted by simulator tests. A signed device build would
require normal application signing and validation.

## 6. Scope and tradeoffs

An actual auth adapter would require a verified identity provider, secure transport, backend policy, token refresh/storage and revocation, error mapping, threat modeling, rate-limiting and production telemetry. Those are intentionally out of scope. A `DemoProfile` holds only the sample address, and is not an authorization credential. No secure token storage, account management, analytics, real authentication, server or networking is present. The optional marker lab is not token storage. Local UI state is cleared on session transitions; the code does not claim cryptographic erasure of Swift strings. The app is a portfolio exercise, not an auth provider or real security product.
