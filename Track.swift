import Foundation

struct Track: Identifiable, Codable, Hashable {
    enum Source: Codable, Hashable {
        case library(persistentID: UInt64)
        case imported(filename: String)
    }

    let id: String
    var title: String
    var artist: String
    var album: String
    var duration: TimeInterval
    var artworkData: Data?
    var source: Source
    var dateAdded: Date

    var persistentLibraryID: UInt64? {
        guard case let .library(persistentID) = source else { return nil }
        return persistentID
    }

    var importedFilename: String? {
        guard case let .imported(filename) = source else { return nil }
        return filename
    }

    init(
        id: String = UUID().uuidString,
        title: String,
        artist: String,
        album: String,
        duration: TimeInterval = 0,
        artworkData: Data? = nil,
        source: Source,
        dateAdded: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.artist = artist
        self.album = album
        self.duration = duration
        self.artworkData = artworkData
        self.source = source
        self.dateAdded = dateAdded
    }
}

struct Playlist: Identifiable, Codable, Hashable {
    var id: String = UUID().uuidString
    var name: String
    var description: String = ""
    var trackIDs: [String] = []
    var createdAt: Date = Date()
}

enum RepeatMode: String, CaseIterable, Identifiable {
    case off
    case all
    case one

    var id: String { rawValue }

    var title: String {
        switch self {
        case .off: return "Повтор выключен"
        case .all: return "Повтор очереди"
        case .one: return "Повтор трека"
        }
    }

    var symbol: String {
        self == .one ? "repeat.1" : "repeat"
    }
}
