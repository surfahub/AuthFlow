import Foundation
import Security

/// These are public, fictional labels, not credentials or authentication state.
enum DemoMarker: String, Equatable, Sendable {
    case initial = "sample-marker-v1"
    case revised = "sample-marker-v2"

    var data: Data { Data(rawValue.utf8) }
    var displayName: String { self == .initial ? "Sample A" : "Sample B" }
}

enum MarkerStorageError: LocalizedError, Equatable, Sendable {
    case duplicate, missing, unexpectedData
    case status(OSStatus)

    var errorDescription: String? {
        switch self {
        case .duplicate: "The sample marker already exists. Read, update or remove it."
        case .missing: "No sample marker exists. Create it first."
        case .unexpectedData: "The marker has an unexpected format."
        case .status(let status): "The Keychain operation did not succeed (status \(status))."
        }
    }

    static func check(_ status: OSStatus) throws {
        switch status {
        case errSecSuccess: return
        case errSecDuplicateItem: throw MarkerStorageError.duplicate
        case errSecItemNotFound: throw MarkerStorageError.missing
        default: throw MarkerStorageError.status(status)
        }
    }
}

protocol MarkerStorage: Sendable {
    mutating func create(_ marker: DemoMarker) throws
    mutating func read() throws -> DemoMarker?
    mutating func update(_ marker: DemoMarker) throws
    mutating func delete() throws
}

/// Exact service/account query only. No group sharing or synchronizable items.
/// The application constructs this with its fixed defaults; tests use unique
/// synthetic pairs inside the iPhone simulator.
struct SecurityMarkerStorage: MarkerStorage {
    private let service: String
    private let account: String

    init(service: String = "com.surfahub.authflow.sample-marker.v1",
         account: String = "synthetic-marker") {
        precondition(!service.isEmpty && !account.isEmpty)
        self.service = service
        self.account = account
    }

    private var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrSynchronizable as String: false
        ]
    }

    func create(_ marker: DemoMarker) throws {
        var attributes = query
        attributes[kSecValueData as String] = marker.data
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        try MarkerStorageError.check(SecItemAdd(attributes as CFDictionary, nil))
    }

    func read() throws -> DemoMarker? {
        var attributes = query
        attributes[kSecReturnData as String] = true
        attributes[kSecMatchLimit as String] = kSecMatchLimitOne
        var value: CFTypeRef?
        let status = SecItemCopyMatching(attributes as CFDictionary, &value)
        if status == errSecItemNotFound { return nil }
        try MarkerStorageError.check(status)
        guard let data = value as? Data, let text = String(data: data, encoding: .utf8),
              let marker = DemoMarker(rawValue: text) else {
            throw MarkerStorageError.unexpectedData
        }
        return marker
    }

    func update(_ marker: DemoMarker) throws {
        try MarkerStorageError.check(SecItemUpdate(
            query as CFDictionary,
            [kSecValueData as String: marker.data] as CFDictionary
        ))
    }

    func delete() throws {
        try MarkerStorageError.check(SecItemDelete(query as CFDictionary))
    }
}

enum MarkerAction: String, CaseIterable, Identifiable, Sendable {
    case create = "Create sample", read = "Read sample", update = "Update to sample B", delete = "Remove sample"
    var id: Self { self }
}

enum MarkerResult: Equatable, Sendable {
    case created, read(DemoMarker?), updated, deleted

    var message: String {
        switch self {
        case .created: "Created Sample A."
        case .read(let marker): marker.map { "Found \($0.displayName)." } ?? "No sample marker exists."
        case .updated: "Updated to Sample B."
        case .deleted: "Removed the sample marker."
        }
    }
}

/// Serialize operations off the main actor. Storage is independent of AuthSession.
actor MarkerVault {
    private var storage: any MarkerStorage
    init(storage: any MarkerStorage = SecurityMarkerStorage()) { self.storage = storage }

    func perform(_ action: MarkerAction) throws -> MarkerResult {
        switch action {
        case .create:
            try storage.create(.initial); return .created
        case .read:
            return .read(try storage.read())
        case .update:
            try storage.update(.revised); return .updated
        case .delete:
            try storage.delete(); return .deleted
        }
    }
}
