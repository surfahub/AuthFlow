import Foundation

/// Synthetic credentials only. Never sent, logged, or persisted.
struct DemoInput: Equatable, Sendable {
    let address: String
    let code: String

    private init(address: String, code: String) {
        self.address = address
        self.code = code
    }

    enum ValidationError: String, Error, Equatable, Sendable {
        case invalidAddress = "Enter an example.test email address."
        case invalidCode = "Enter a six-digit demo access code."
    }

    static func validated(address: String, code: String) throws -> Self {
        let normalized = address.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let parts = normalized.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty, parts[1] == "example.test",
              parts[0].allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || ".-_".contains($0)) }) else {
            throw ValidationError.invalidAddress
        }
        guard code.count == 6, code.utf8.allSatisfy({ (48...57).contains($0) }) else {
            throw ValidationError.invalidCode
        }
        return .init(address: normalized, code: code)
    }
}

struct DemoProfile: Equatable, Sendable {
    let address: String
}

enum AuthFailure: String, Error, Equatable, Sendable {
    case rejected = "That demo access code was rejected. Try 482619."
    case unavailable = "The demo service is unavailable. Please try again."
}

enum SessionState: Equatable, Sendable {
    case signedOut(message: String?)
    case working(requestID: UUID)
    case authenticated(profile: DemoProfile)
}

protocol AuthService: Sendable {
    func authenticate(_ input: DemoInput) async throws -> DemoProfile
}

/// Simulates an asynchronous service boundary. No network, SDK, account or real identity.
struct LocalDemoAuthService: AuthService {
    let latency: Duration
    init(latency: Duration = .milliseconds(1600)) { self.latency = latency }
    func authenticate(_ input: DemoInput) async throws -> DemoProfile {
        try await Task.sleep(for: latency)
        guard input.code == "482619" else { throw AuthFailure.rejected }
        return .init(address: input.address)
    }
}
