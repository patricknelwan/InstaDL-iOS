import OSLog

enum AppLogger {
    static let networking = Logger(subsystem: "InstaDL-iOS", category: "networking")
    static let parsing = Logger(subsystem: "InstaDL-iOS", category: "parsing")
    static let download = Logger(subsystem: "InstaDL-iOS", category: "download")
    static let persistence = Logger(subsystem: "InstaDL-iOS", category: "persistence")
    static let ui = Logger(subsystem: "InstaDL-iOS", category: "ui")
}
