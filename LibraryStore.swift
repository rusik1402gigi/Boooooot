import Foundation
import Combine

@MainActor
final class LibraryStore: ObservableObject {
    @Published private(set) var playlists: [Playlist] = [] {
        didSet { persist(playlists, key: Keys.playlists) }
    }
    @Published private(set) var importedTracks: [Track] = [] {
        didSet { persist(importedTracks, key: Keys.importedTracks) }
    }
    @Published private(set) var favoriteIDs: Set<String> = [] {
        didSet { persist(favoriteIDs, key: Keys.favorites) }
    }
    @Published private(set) var historyIDs: [String] = [] {
        didSet { persist(historyIDs, key: Keys.history) }
    }
    @Published private(set) var savedQueueIDs: [String] = [] {
        didSet { persist(savedQueueIDs, key: Keys.queue) }
    }
    @Published private(set) var savedCurrentTrackID: String? {
        didSet { persist(savedCurrentTrackID, key: Keys.currentTrack) }
    }

    private enum Keys {
        static let playlists = "liquid.playlists.v1"
        static let importedTracks = "liquid.importedTracks.v1"
        static let favorites = "liquid.favorites.v1"
        static let history = "liquid.history.v1"
        static let queue = "liquid.queue.v1"
        static let currentTrack = "liquid.currentTrack.v1"
    }

    init() {
        playlists = Self.restore([Playlist].self, key: Keys.playlists) ?? []
        importedTracks = Self.restore([Track].self, key: Keys.importedTracks) ?? []
        favoriteIDs = Self.restore(Set<String>.self, key: Keys.favorites) ?? []
        historyIDs = Self.restore([String].self, key: Keys.history) ?? []
        savedQueueIDs = Self.restore([String].self, key: Keys.queue) ?? []
        savedCurrentTrackID = Self.restore(String.self, key: Keys.currentTrack)
    }

    func addImportedTrack(_ track: Track) {
        guard !importedTracks.contains(where: { $0.id == track.id }) else { return }
        importedTracks.insert(track, at: 0)
    }

    func removeImportedTrack(_ track: Track) {
        importedTracks.removeAll { $0.id == track.id }
        if let filename = track.importedFilename {
            let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let url = documents.appendingPathComponent("Imported", isDirectory: true).appendingPathComponent(filename)
            try? FileManager.default.removeItem(at: url)
        }
        favoriteIDs.remove(track.id)
        historyIDs.removeAll { $0 == track.id }
        for index in playlists.indices {
            playlists[index].trackIDs.removeAll { $0 == track.id }
        }
        savedQueueIDs.removeAll { $0 == track.id }
        if savedCurrentTrackID == track.id { savedCurrentTrackID = nil }
    }

    func toggleFavorite(_ track: Track) {
        if favoriteIDs.contains(track.id) {
            favoriteIDs.remove(track.id)
        } else {
            favoriteIDs.insert(track.id)
        }
    }

    func isFavorite(_ track: Track) -> Bool {
        favoriteIDs.contains(track.id)
    }

    func recordPlayback(_ track: Track) {
        historyIDs.removeAll { $0 == track.id }
        historyIDs.insert(track.id, at: 0)
        if historyIDs.count > 100 { historyIDs = Array(historyIDs.prefix(100)) }
    }

    func createPlaylist(name: String, description: String = "") {
        let cleanedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanedName.isEmpty else { return }
        playlists.insert(Playlist(name: cleanedName, description: description), at: 0)
    }

    func updatePlaylist(_ playlist: Playlist) {
        guard let index = playlists.firstIndex(where: { $0.id == playlist.id }) else { return }
        playlists[index] = playlist
    }

    func deletePlaylist(_ playlist: Playlist) {
        playlists.removeAll { $0.id == playlist.id }
    }

    func add(_ track: Track, to playlist: Playlist) {
        guard let index = playlists.firstIndex(where: { $0.id == playlist.id }),
              !playlists[index].trackIDs.contains(track.id) else { return }
        playlists[index].trackIDs.append(track.id)
    }

    func removeTrack(id: String, from playlist: Playlist) {
        guard let index = playlists.firstIndex(where: { $0.id == playlist.id }) else { return }
        playlists[index].trackIDs.removeAll { $0 == id }
    }

    func movePlaylistTrack(from source: IndexSet, to destination: Int, playlist: Playlist) {
        guard let index = playlists.firstIndex(where: { $0.id == playlist.id }) else { return }
        var ordered = playlists[index].trackIDs
        let moving = source.sorted().compactMap { ordered.indices.contains($0) ? ordered[$0] : nil }
        for itemIndex in source.sorted(by: >) where ordered.indices.contains(itemIndex) {
            ordered.remove(at: itemIndex)
        }
        let adjustedDestination = max(0, destination - source.filter { $0 < destination }.count)
        ordered.insert(contentsOf: moving, at: min(adjustedDestination, ordered.count))
        playlists[index].trackIDs = ordered
    }

    func savePlaybackState(queueIDs: [String], currentTrackID: String?) {
        savedQueueIDs = queueIDs
        savedCurrentTrackID = currentTrackID
    }

    private func persist<T: Encodable>(_ value: T, key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    private static func restore<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
