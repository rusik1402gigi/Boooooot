import Foundation
import MediaPlayer
import UIKit
import Combine

@MainActor
final class AudioLibraryService: ObservableObject {
    @Published private(set) var tracks: [Track] = []
    @Published private(set) var authorizationStatus: MPMediaLibraryAuthorizationStatus = MPMediaLibrary.authorizationStatus()
    @Published private(set) var isLoading = false

    var hasAccess: Bool { authorizationStatus == .authorized }

    func requestAccess() {
        isLoading = true
        MPMediaLibrary.requestAuthorization { [weak self] status in
            Task { @MainActor in
                self?.authorizationStatus = status
                self?.isLoading = false
                if status == .authorized { self?.loadTracks() }
            }
        }
    }

    func refresh() {
        authorizationStatus = MPMediaLibrary.authorizationStatus()
        if hasAccess { loadTracks() }
    }

    func loadTracks() {
        guard hasAccess else {
            tracks = []
            return
        }
        isLoading = true
        let items = MPMediaQuery.songs().items ?? []
        tracks = items.compactMap { item in
            guard !item.hasProtectedAsset else { return nil }
            let persistentID = item.persistentID
            let artworkData = item.artwork?.image(at: CGSize(width: 320, height: 320))?.jpegData(compressionQuality: 0.88)
            return Track(
                id: "library-\(persistentID)",
                title: item.title ?? "Без названия",
                artist: item.artist ?? "Неизвестный исполнитель",
                album: item.albumTitle ?? "Без альбома",
                duration: item.playbackDuration,
                artworkData: artworkData,
                source: .library(persistentID: persistentID),
                dateAdded: (item.value(forProperty: MPMediaItemPropertyDateAdded) as? Date) ?? .distantPast
            )
        }.sorted { $0.dateAdded > $1.dateAdded }
        isLoading = false
    }

    func mediaItem(for track: Track) -> MPMediaItem? {
        guard let persistentID = track.persistentLibraryID else { return nil }
        let query = MPMediaQuery.songs()
        let predicate = MPMediaPropertyPredicate(
            value: NSNumber(value: persistentID),
            forProperty: MPMediaItemPropertyPersistentID
        )
        query.addFilterPredicate(predicate)
        return query.items?.first
    }
}
