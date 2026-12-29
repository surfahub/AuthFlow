import SwiftUI

@main
struct AuthFlowApp: App {
    @State private var session: AuthSession
    init() {
        // Debug-only deterministic UI-test affordance: same local service, longer wait.
        #if DEBUG
        let slow = ProcessInfo.processInfo.environment["AUTHFLOW_UI_TEST_SLOW"] == "1"
        _session = State(initialValue: AuthSession(service: LocalDemoAuthService(latency: slow ? .seconds(8) : .milliseconds(1600))))
        #else
        _session = State(initialValue: AuthSession(service: LocalDemoAuthService()))
        #endif
    }
    var body: some Scene {
        WindowGroup { AuthScreen(session: session) }
    }
}
