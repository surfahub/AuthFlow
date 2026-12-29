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

## 4. Scope and tradeoffs

An actual auth adapter would require a verified identity provider, secure transport, backend policy, token refresh/storage and revocation, error mapping, threat modeling, rate-limiting and production telemetry. Those are intentionally out of scope. A `DemoProfile` holds only the sample address, and is not an authorization credential. No secure token storage, account management, analytics, real authentication, server or networking is present. Local UI state is cleared on session transitions; the code does not claim cryptographic erasure of Swift strings. The app is a portfolio exercise, not an auth provider or real security product.
