import SwiftUI

/// Opening the lab performs no storage operation; each button is explicit.
struct KeychainDemoView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var vault = MarkerVault()
    @State private var working = false
    @State private var status = "Choose an action. No marker has been read or written."

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("A storage exercise").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    Text("Create, read, update and remove one fictional sample marker in this app's Keychain. It is not a password, access code, token or saved sign-in.")
                        .foregroundStyle(.secondary)
                    Text("The sample can remain after closing the app. Use Remove sample to delete it. Nothing is stored or read automatically.")
                        .font(.footnote).foregroundStyle(.secondary)
                    VStack(spacing: 12) {
                        ForEach(MarkerAction.allCases) { action in
                            Button(action.rawValue) { perform(action) }
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .buttonStyle(.bordered)
                        }
                    }
                    .disabled(working)
                    if working { ProgressView("Working…") }
                    Text(status)
                        .accessibilityIdentifier("markerStatus")
                        .font(.subheadline)
                }.padding(24).frame(maxWidth: 480, alignment: .leading)
            }
            .navigationTitle("Keychain lab")
            .toolbar { ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }.disabled(working)
            } }
        }
        .interactiveDismissDisabled(working)
    }

    private func perform(_ action: MarkerAction) {
        guard !working else { return }
        working = true
        Task {
            defer { working = false }
            do { status = try await vault.perform(action).message }
            catch { status = error.localizedDescription }
        }
    }
}
