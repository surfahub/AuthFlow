import SwiftUI
import UIKit

/// Keep the platform's secure text input behavior instead of reproducing masking
/// ourselves. The binding owns value; UIKit owns editing and selection.
struct SecureCodeField: UIViewRepresentable {
    @Binding var code: String
    let revealed: Bool
    let enabled: Bool

    func makeUIView(context: Context) -> UITextField {
        makeField(coordinator: context.coordinator)
    }

    // Also used by hosted tests to exercise the real UIKit construction path.
    func makeField(coordinator: Coordinator) -> UITextField {
        let field = UITextField(frame: .zero)
        field.font = .preferredFont(forTextStyle: .body)
        field.adjustsFontForContentSizeCategory = true
        field.keyboardType = .asciiCapableNumberPad
        field.autocorrectionType = .no
        field.spellCheckingType = .no
        field.isSecureTextEntry = !revealed
        field.attributedPlaceholder = NSAttributedString(string: "Six-digit demo code", attributes: [
            .foregroundColor: UIColor { traits in
                traits.userInterfaceStyle == .dark
                    ? UIColor(red: 0.69, green: 0.76, blue: 0.71, alpha: 1)
                    : UIColor(red: 0.31, green: 0.40, blue: 0.34, alpha: 1)
            }
        ])
        field.accessibilityLabel = "Demo access code"
        field.accessibilityIdentifier = "accessCode"
        field.accessibilityHint = "Enter the six-digit synthetic access code."
        field.addTarget(coordinator, action: #selector(Coordinator.changed(_:)), for: .editingChanged)
        configure(field, coordinator: coordinator)
        return field
    }

    func updateUIView(_ field: UITextField, context: Context) {
        configure(field, coordinator: context.coordinator)
    }

    func configure(_ field: UITextField, coordinator: Coordinator) {
        coordinator.code = $code
        field.isEnabled = enabled
        if field.isSecureTextEntry == revealed {
            let text = field.text ?? ""
            let selection = field.selectedTextRange.map {
                (field.offset(from: field.beginningOfDocument, to: $0.start),
                 field.offset(from: field.beginningOfDocument, to: $0.end))
            }
            field.isSecureTextEntry = !revealed
            field.text = text
            if let selection, let start = field.position(from: field.beginningOfDocument, offset: selection.0),
               let end = field.position(from: field.beginningOfDocument, offset: selection.1) {
                field.selectedTextRange = field.textRange(from: start, to: end)
            }
        }
        if field.text != code { field.text = code }
        Self.updateAccessibilityValue(field)
    }

    // Keep the spoken value informative without returning the synthetic code
    // itself, even when the explicit visual reveal is enabled. This is an AX
    // presentation choice, not a data-protection boundary.
    private static func updateAccessibilityValue(_ field: UITextField) {
        let count = "\(field.text?.count ?? 0) of 6 characters entered"
        // UIKit's native role must remain dynamic across secure-entry toggles.
        // Explicit status text complements its enabled state without overriding traits.
        field.accessibilityValue = field.isEnabled ? count : count + ". Unavailable while signing in."
    }

    func makeCoordinator() -> Coordinator { Coordinator(code: $code) }

    @MainActor final class Coordinator: NSObject {
        var code: Binding<String>
        init(code: Binding<String>) { self.code = code }
        @objc func changed(_ field: UITextField) {
            code.wrappedValue = field.text ?? ""
            SecureCodeField.updateAccessibilityValue(field)
        }
    }
}
