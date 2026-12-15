import SwiftUI

@main
struct LiquidPlayerApp: App {
    @StateObject private var libraryStore: LibraryStore
    @StateObject private var libraryService: AudioLibraryService
    @StateObject private var playbackManager: PlaybackManager

    init() {
        let store = LibraryStore()
        let library = AudioLibraryService()
        let playback = PlaybackManager(libraryService: library)
        playback.onTrackChange = { track in store.recordPlayback(track) }
        playback.onQueueChange = { tracks, currentTrack in
            store.savePlaybackState(queueIDs: tracks.map(\.id), currentTrackID: currentTrack?.id)
        }
        _libraryStore = StateObject(wrappedValue: store)
        _libraryService = StateObject(wrappedValue: library)
        _playbackManager = StateObject(wrappedValue: playback)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(libraryStore)
                .environmentObject(libraryService)
                .environmentObject(playbackManager)
        }
    }
}
