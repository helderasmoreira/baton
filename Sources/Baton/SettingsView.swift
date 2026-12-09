import SwiftUI

struct SettingsView: View {
    @State private var apiKey = Keychain.apiKey ?? ""
    @State private var saved = false

    var body: some View {
        Form {
            SecureField("intervals.icu API key", text: $apiKey)
                .onChange(of: apiKey) { saved = false }
            Text("Find it on intervals.icu under Settings, Developer settings.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            HStack {
                Spacer()
                if saved {
                    Text("Saved").foregroundStyle(.secondary)
                }
                Button("Save") {
                    Keychain.save(apiKey: apiKey.trimmingCharacters(in: .whitespacesAndNewlines))
                    saved = true
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 420)
    }
}
