import SwiftUI

struct URLInputCard: View {
    @Binding var urlText: String
    let isLoading: Bool
    let onFetch: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Instagram URL")
                .font(.headline)

            TextField("https://www.instagram.com/reel/...", text: $urlText)
                .textInputAutocapitalization(.never)
                .keyboardType(.URL)
                .autocorrectionDisabled(true)
                .padding(12)
                .background(.gray.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                .accessibilityLabel("Instagram URL input")

            Button(action: onFetch) {
                HStack {
                    if isLoading {
                        ProgressView()
                            .tint(.white)
                    }
                    Text(isLoading ? "Fetching..." : "Fetch Media")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .disabled(isLoading || urlText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityLabel("Fetch media")
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}
