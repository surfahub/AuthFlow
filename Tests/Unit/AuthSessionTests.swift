import XCTest
import SwiftUI
import UIKit
@testable import AuthFlow

/// Intentionally ignores task cancellation. Tests decide exactly when each request
/// starts and completes, including completion after the owner revoked its authority.
private actor ControlledAuthService: AuthService {
    private var pending: [String: CheckedContinuation<DemoProfile, any Error>] = [:]
    private var startWaiters: [String: [CheckedContinuation<Void, Never>]] = [:]
    private(set) var received: [String] = []

    func authenticate(_ input: DemoInput) async throws -> DemoProfile {
        try await withCheckedThrowingContinuation { continuation in
            precondition(pending[input.address] == nil)
            pending[input.address] = continuation
            received.append(input.address)
            for waiter in startWaiters.removeValue(forKey: input.address) ?? [] { waiter.resume() }
        }
    }
    func waitForStart(_ address: String) async {
        guard pending[address] == nil else { return }
        await withCheckedContinuation { startWaiters[address, default: []].append($0) }
    }
    func succeed(_ address: String) {
        guard let continuation = pending.removeValue(forKey: address) else { preconditionFailure("No request to complete") }
        continuation.resume(returning: .init(address: address))
    }
    func fail(_ address: String) {
        guard let continuation = pending.removeValue(forKey: address) else { preconditionFailure("No request to fail") }
        continuation.resume(throwing: AuthFailure.rejected)
    }
}

@MainActor
final class AuthSessionTests: XCTestCase {
    func testNativeSecureFieldAccessibilityAndCoordinatorNeverExposeCodeAsValue() {
        var code = ""
        let binding = Binding(get: { code }, set: { code = $0 })
        let hidden = SecureCodeField(code: binding, revealed: false, enabled: true)
        let coordinator = hidden.makeCoordinator()
        let field = hidden.makeField(coordinator: coordinator)
        XCTAssertTrue(field.isSecureTextEntry)
        XCTAssertTrue(field.adjustsFontForContentSizeCategory)
        XCTAssertEqual(field.accessibilityLabel, "Demo access code")
        XCTAssertEqual(field.accessibilityIdentifier, "accessCode")
        XCTAssertEqual(field.accessibilityHint, "Enter the six-digit synthetic access code.")
        XCTAssertEqual(field.accessibilityValue, "0 of 6 characters entered")

        field.text = "482619"
        field.sendActions(for: .editingChanged)
        XCTAssertEqual(code, "482619")
        XCTAssertEqual(field.accessibilityValue, "6 of 6 characters entered")
        let revealed = SecureCodeField(code: binding, revealed: true, enabled: false)
        revealed.configure(field, coordinator: coordinator)
        XCTAssertFalse(field.isSecureTextEntry)
        XCTAssertFalse(field.isEnabled)
        XCTAssertEqual(field.text, "482619")
        XCTAssertEqual(field.accessibilityValue, "6 of 6 characters entered. Unavailable while signing in.")

        var replacement = "12"
        let newBinding = Binding(get: { replacement }, set: { replacement = $0 })
        let updated = SecureCodeField(code: newBinding, revealed: false, enabled: true)
        updated.configure(field, coordinator: coordinator)
        XCTAssertTrue(field.isSecureTextEntry)
        XCTAssertTrue(field.isEnabled)
        XCTAssertEqual(field.accessibilityValue, "2 of 6 characters entered")
        field.text = "123"
        field.sendActions(for: .editingChanged)
        XCTAssertEqual(replacement, "123")
        XCTAssertEqual(code, "482619")
        XCTAssertEqual(field.accessibilityValue, "3 of 6 characters entered")
    }

    func testValidationRejectsRealAddressAndMalformedCodeBeforeServiceCall() async {
        let service = ControlledAuthService()
        let session = AuthSession(service: service)
        XCTAssertNil(session.submit(address: "person@invalid.com", code: "482619"))
        XCTAssertEqual(session.state, .signedOut(message: DemoInput.ValidationError.invalidAddress.rawValue))
        XCTAssertNil(session.submit(address: "alex@example.test", code: "猫23456"))
        XCTAssertEqual(session.state, .signedOut(message: DemoInput.ValidationError.invalidCode.rawValue))
        let calls = await service.received
        XCTAssertTrue(calls.isEmpty)
        XCTAssertEqual(try DemoInput.validated(address: " Alex@EXAMPLE.TEST ", code: "482619").address, "alex@example.test")
    }

    func testRejectionRetrySuccessAndSignOut() async throws {
        let service = ControlledAuthService()
        let session = AuthSession(service: service)
        let first = try XCTUnwrap(session.submit(address: "alex@example.test", code: "000000"))
        await service.waitForStart("alex@example.test")
        guard case .working = session.state else { return XCTFail("Expected working state") }
        XCTAssertNil(session.submit(address: "duplicate@example.test", code: "482619"))
        await service.fail("alex@example.test")
        await first.value
        XCTAssertEqual(session.state, .signedOut(message: AuthFailure.rejected.rawValue))
        let retry = try XCTUnwrap(session.submit(address: "alex@example.test", code: "482619"))
        await service.waitForStart("alex@example.test")
        await service.succeed("alex@example.test")
        await retry.value
        XCTAssertEqual(session.state, .authenticated(profile: .init(address: "alex@example.test")))
        XCTAssertNil(session.submit(address: "duplicate@example.test", code: "482619"))
        session.signOut()
        XCTAssertEqual(session.state, .signedOut(message: nil))
        let calls = await service.received
        XCTAssertEqual(calls, ["alex@example.test", "alex@example.test"])
    }

    func testCancelledACompletesSuccessfullyAfterBAndCannotReplaceB() async throws {
        let service = ControlledAuthService()
        let session = AuthSession(service: service)
        let a = try XCTUnwrap(session.submit(address: "a@example.test", code: "482619"))
        await service.waitForStart("a@example.test")
        session.cancel()
        XCTAssertTrue(a.isCancelled)
        XCTAssertEqual(session.state, .signedOut(message: nil))
        let b = try XCTUnwrap(session.submit(address: "b@example.test", code: "482619"))
        await service.waitForStart("b@example.test")
        await service.succeed("b@example.test")
        await b.value
        let expected: SessionState = .authenticated(profile: .init(address: "b@example.test"))
        XCTAssertEqual(session.state, expected)
        await service.succeed("a@example.test")
        await a.value
        XCTAssertEqual(session.state, expected)
    }

    func testCancelledFailureCannotOverwriteReplacementOrClearItsTask() async throws {
        let service = ControlledAuthService()
        let session = AuthSession(service: service)
        let a = try XCTUnwrap(session.submit(address: "a@example.test", code: "000000"))
        await service.waitForStart("a@example.test")
        session.cancel()
        let b = try XCTUnwrap(session.submit(address: "b@example.test", code: "482619"))
        await service.waitForStart("b@example.test")
        let expectedWorking = session.state
        await service.fail("a@example.test")
        await a.value
        XCTAssertEqual(session.state, expectedWorking)
        session.cancel()
        XCTAssertTrue(b.isCancelled, "A's failure must not clear B's task handle")
        await service.succeed("b@example.test")
        await b.value
        XCTAssertEqual(session.state, .signedOut(message: nil))
    }

    func testCancelledFailureArrivingAfterSuccessfulReplacementCannotShowStaleError() async throws {
        let service = ControlledAuthService()
        let session = AuthSession(service: service)
        let a = try XCTUnwrap(session.submit(address: "a@example.test", code: "000000"))
        await service.waitForStart("a@example.test")
        session.cancel()
        let b = try XCTUnwrap(session.submit(address: "b@example.test", code: "482619"))
        await service.waitForStart("b@example.test")
        await service.succeed("b@example.test"); await b.value
        await service.fail("a@example.test"); await a.value
        XCTAssertEqual(session.state, .authenticated(profile: .init(address: "b@example.test")))
    }

    func testSignOutRevokesPendingRequest() async throws {
        let service = ControlledAuthService()
        let session = AuthSession(service: service)
        let a = try XCTUnwrap(session.submit(address: "a@example.test", code: "482619"))
        await service.waitForStart("a@example.test")
        session.signOut()
        await service.succeed("a@example.test"); await a.value
        XCTAssertTrue(a.isCancelled)
        XCTAssertEqual(session.state, .signedOut(message: nil))
    }

    func testActualLocalServiceUsesSyntheticIdentity() async throws {
        // No timing assertion; exercise the concrete service used by the app.
        let service = LocalDemoAuthService()
        let profile = try await service.authenticate(DemoInput.validated(address: "alex@example.test", code: "482619"))
        XCTAssertEqual(profile.address, "alex@example.test")
        do {
            _ = try await service.authenticate(DemoInput.validated(address: "alex@example.test", code: "000000"))
            XCTFail("Rejected code should fail")
        } catch let failure as AuthFailure {
            XCTAssertEqual(failure, .rejected)
        }
    }
}
