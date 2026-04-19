import SwiftUI

struct RootTabView: View {
    @StateObject private var homeViewModel: HomeViewModel
    @StateObject private var historyViewModel: HistoryViewModel

    init(container: AppContainer) {
        _homeViewModel = StateObject(
            wrappedValue: HomeViewModel(
                instagramRepository: container.instagramRepository,
                historyRepository: container.historyRepository,
                mediaDownloadService: container.mediaDownloadService,
                mediaSaveService: container.mediaSaveService
            )
        )
        _historyViewModel = StateObject(wrappedValue: HistoryViewModel(historyRepository: container.historyRepository))
    }

    var body: some View {
        TabView {
            HomeView(viewModel: homeViewModel, onHistoryUpdated: {
                historyViewModel.reload()
            })
            .tabItem {
                Label("Home", systemImage: "house.fill")
            }

            HistoryView(viewModel: historyViewModel)
                .tabItem {
                    Label("History", systemImage: "clock.fill")
                }
        }
        .onAppear {
            historyViewModel.reload()
        }
    }
}
