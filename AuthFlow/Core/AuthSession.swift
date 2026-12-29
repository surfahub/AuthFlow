import Foundation
import Observation

/// State transitions and publication share one actor. The current request ID, not
/// task cancellation alone, authorizes a response to mutate session state.
@MainActor @Observable
final class AuthSession {
    private let service: any AuthService
    private(set) var state: SessionState = .signedOut(message: nil)
    @ObservationIgnored private var task: Task<Void, Never>?

    init(service: any AuthService) { self.service = service }

    /// Returns the owned operation so tests can explicitly await its completion.
    /// Repeated submit while working, or while already signed in, is ignored.
    @discardableResult
    func submit(address: String, code: String) -> Task<Void, Never>? {
        guard case .signedOut = state else { return nil }
        let input: DemoInput
        do { input = try DemoInput.validated(address: address, code: code) }
        catch let validation as DemoInput.ValidationError {
            state = .signedOut(message: validation.rawValue)
            return nil
        } catch {
            state = .signedOut(message: AuthFailure.unavailable.rawValue)
            return nil
        }
        let requestID = UUID()
        let service = service
        state = .working(requestID: requestID)
        let operation = Task { [weak self, service, input] in
            do {
                let profile = try await service.authenticate(input)
                self?.finish(requestID, result: .success(profile))
            } catch is CancellationError {
                self?.finish(requestID, result: .cancelled)
            } catch let failure as AuthFailure {
                self?.finish(requestID, result: .failure(failure))
            } catch {
                self?.finish(requestID, result: .failure(.unavailable))
            }
        }
        task = operation
        return operation
    }

    func cancel() {
        guard case .working = state else { return }
        invalidate()
    }

    func signOut() { invalidate() }

    func clearMessage() {
        guard case .signedOut = state else { return }
        state = .signedOut(message: nil)
    }

    private func invalidate() {
        // Revoke authority before requesting cooperative cancellation.
        let oldTask = task
        state = .signedOut(message: nil)
        task = nil
        oldTask?.cancel()
    }

    private enum Completion {
        case success(DemoProfile), failure(AuthFailure), cancelled
    }

    private func finish(_ requestID: UUID, result: Completion) {
        // An uncooperative or late service response must never commit after cancel,
        // sign-out or a replacement attempt, nor clear the replacement task handle.
        guard case .working(let current) = state, current == requestID else { return }
        task = nil
        switch result {
        case .success(let profile): state = .authenticated(profile: profile)
        case .failure(let failure): state = .signedOut(message: failure.rawValue)
        case .cancelled: state = .signedOut(message: nil)
        }
    }

    deinit { task?.cancel() }
}
