import Foundation
import Combine

@MainActor
final class HistoryViewModel: ObservableObject {
    @Published private(set) var records: [DownloadRecord] = []
    @Published var errorMessage: String?

    private let historyRepository: HistoryRepositoryProtocol

    init(historyRepository: HistoryRepositoryProtocol) {
        self.historyRepository = historyRepository
    }

    func reload() {
        do {
            records = try historyRepository.fetchAll()
            errorMessage = nil
        } catch {
            errorMessage = "Failed to load history."
        }
    }

    func delete(at offsets: IndexSet) {
        for index in offsets {
            let record = records[index]
            try? historyRepository.delete(id: record.id)
        }
        reload()
    }
}
