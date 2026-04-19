import SwiftUI
import UIKit

struct HomeView: View {
    @ObservedObject var viewModel: HomeViewModel
    let onHistoryUpdated: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    URLInputCard(urlText: $viewModel.urlText, isLoading: viewModel.isLoading) {
                        Task { await viewModel.fetchMedia() }
                    }

                    if let mediaInfo = viewModel.mediaInfo {
                        MediaPreviewCard(mediaInfo: mediaInfo)

                        Button {
                            Task {
                                await viewModel.downloadAndSave(onHistorySaved: onHistoryUpdated)
                            }
                        } label: {
                            Text(viewModel.isDownloading ? "Downloading..." : "Download and Save")
                                .fontWeight(.bold)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(viewModel.isDownloading)
                        .accessibilityLabel("Download and save media")
                    }

                    if viewModel.isDownloading {
                        DownloadProgressCard(progress: viewModel.progress)
                    }

                    if let error = viewModel.errorMessage {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(error)
                                .foregroundStyle(.red)

                            if viewModel.shouldShowSettingsHint {
                                Button("Open Settings") {
                                    guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                                    UIApplication.shared.open(url)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
                    }

                    if let success = viewModel.successMessage {
                        Text(success)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                            .background(.green.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
                    }
                }
                .padding()
            }
            .navigationTitle("InstaDL")
        }
    }
}
