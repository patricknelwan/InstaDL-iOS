import SwiftUI

struct DownloadProgressCard: View {
    let progress: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Downloading")
                .font(.headline)
            ProgressView(value: progress)
            Text("\(Int(progress * 100))%")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityLabel("Download progress \(Int(progress * 100)) percent")
    }
}
