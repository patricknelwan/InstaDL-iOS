import Foundation

protocol HistoryRepositoryProtocol {
    func save(record: DownloadRecord) throws
    func fetchAll() throws -> [DownloadRecord]
    func delete(id: UUID) throws
}
