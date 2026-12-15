import Foundation
import AVFoundation
import MediaPlayer
import Combine
import UIKit

@MainActor
final class PlaybackManager: NSObject, ObservableObject {
    @Published private(set) var queue: [Track] = []
    @Published private(set) var currentIndex: Int = 0
    @Published private(set) var isPlaying = false
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var duration: TimeInterval = 0
    @Published var isShuffleEnabled = false
    @Published var repeatMode: RepeatMode = .off
    @Published var errorMessage: String?

    var onTrackChange: ((Track) -> Void)?
    var onQueueChange: (([Track], Track?) -> Void)?
    var currentTrack: Track? {
        queue.indices.contains(currentIndex) ? queue[currentIndex] : nil
    }

    private let libraryService: AudioLibraryService
    private let mediaPlayer = MPMusicPlayerController.applicationMusicPlayer
    private var filePlayer: AVPlayer?
    private var timeObserver: Any?
    private var completionObserver: NSObjectProtocol?
    private var timer: Timer?
    private var enginePrepared = false
    private var unshuffledQueue: [Track] = []

    init(libraryService: AudioLibraryService) {
        self.libraryService = libraryService
        super.init()
        configureRemoteCommands()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAudioInterruption(_:)),
            name: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance()
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAudioRouteChange(_:)),
            name: AVAudioSession.routeChangeNotification,
            object: AVAudioSession.sharedInstance()
        )
    }

    deinit {
        timer?.invalidate()
        if let timeObserver { filePlayer?.removeTimeObserver(timeObserver) }
        if let completionObserver { NotificationCenter.default.removeObserver(completionObserver) }
        NotificationCenter.default.removeObserver(self)
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.removeTarget(self)
        center.pauseCommand.removeTarget(self)
        center.togglePlayPauseCommand.removeTarget(self)
        center.nextTrackCommand.removeTarget(self)
        center.previousTrackCommand.removeTarget(self)
        center.changePlaybackPositionCommand.removeTarget(self)
    }

    func play(_ tracks: [Track], startingAt track: Track) {
        guard !tracks.isEmpty else { return }
        queue = tracks
        unshuffledQueue = tracks
        currentIndex = tracks.firstIndex(where: { $0.id == track.id }) ?? 0
        playCurrentTrack()
    }

    func play(_ track: Track) {
        play([track], startingAt: track)
    }

    func appendToQueue(_ track: Track) {
        guard !queue.contains(where: { $0.id == track.id }) else { return }
        queue.append(track)
        if !unshuffledQueue.contains(where: { $0.id == track.id }) {
            unshuffledQueue.append(track)
        }
        notifyQueueChanged()
    }

    func playNext(_ track: Track) {
        if queue.isEmpty {
            play(track)
            return
        }
        queue.insert(track, at: min(currentIndex + 1, queue.count))
        unshuffledQueue.insert(track, at: min(currentIndex + 1, unshuffledQueue.count))
        notifyQueueChanged()
    }

    func togglePlayback() {
        if isPlaying {
            pause()
        } else {
            play()
        }
    }

    func play() {
        guard currentTrack != nil else { return }
        if !enginePrepared {
            playCurrentTrack()
            return
        }
        if let filePlayer {
            filePlayer.play()
        } else {
            mediaPlayer.play()
        }
        isPlaying = true
        refreshNowPlayingInfo()
    }

    func pause() {
        filePlayer?.pause()
        mediaPlayer.pause()
        isPlaying = false
        refreshNowPlayingInfo()
    }

    func next() {
        guard !queue.isEmpty else { return }
        if currentIndex + 1 < queue.count {
            currentIndex += 1
        } else if repeatMode == .all {
            currentIndex = 0
        } else {
            pause()
            seek(to: 0)
            notifyQueueChanged()
            return
        }
        playCurrentTrack()
    }

    func previous() {
        if currentTime > 3 {
            seek(to: 0)
        } else if currentIndex > 0 {
            currentIndex -= 1
            playCurrentTrack()
        } else {
            seek(to: 0)
        }
    }

    func seek(to time: TimeInterval) {
        let safeTime = max(0, min(time, duration > 0 ? duration : time))
        currentTime = safeTime
        if currentTrack?.importedFilename != nil {
            filePlayer?.seek(to: CMTime(seconds: safeTime, preferredTimescale: 600))
        } else {
            mediaPlayer.currentPlaybackTime = safeTime
        }
        refreshNowPlayingInfo()
    }

    func toggleShuffle() {
        isShuffleEnabled.toggle()
        guard let currentTrack else { return }
        if isShuffleEnabled {
            var remaining = queue.filter { $0.id != currentTrack.id }
            remaining.shuffle()
            queue = [currentTrack] + remaining
        } else {
            let remaining = unshuffledQueue.filter { $0.id != currentTrack.id }
            queue = [currentTrack] + remaining
        }
        currentIndex = 0
        notifyQueueChanged()
    }

    func cycleRepeatMode() {
        switch repeatMode {
        case .off: repeatMode = .all
        case .all: repeatMode = .one
        case .one: repeatMode = .off
        }
    }

    func moveQueue(from source: IndexSet, to destination: Int) {
        guard let currentID = currentTrack?.id else { return }
        let moving = source.sorted().compactMap { queue.indices.contains($0) ? queue[$0] : nil }
        for itemIndex in source.sorted(by: >) where queue.indices.contains(itemIndex) {
            queue.remove(at: itemIndex)
        }
        let adjustedDestination = max(0, destination - source.filter { $0 < destination }.count)
        queue.insert(contentsOf: moving, at: min(adjustedDestination, queue.count))
        currentIndex = queue.firstIndex(where: { $0.id == currentID }) ?? 0
        unshuffledQueue = queue
        notifyQueueChanged()
    }

    func removeFromQueue(at offsets: IndexSet) {
        let currentID = currentTrack?.id
        let removedIDs = offsets.compactMap { queue.indices.contains($0) ? queue[$0].id : nil }
        for itemIndex in offsets.sorted(by: >) where queue.indices.contains(itemIndex) {
            queue.remove(at: itemIndex)
        }
        unshuffledQueue.removeAll { removedIDs.contains($0.id) }
        guard !queue.isEmpty else {
            stopPlayback()
            return
        }
        if let currentID, let newIndex = queue.firstIndex(where: { $0.id == currentID }) {
            currentIndex = newIndex
        } else {
            currentIndex = min(currentIndex, queue.count - 1)
            playCurrentTrack()
        }
        notifyQueueChanged()
    }

    func setUpcomingOrder(_ tracks: [Track]) {
        guard let current = currentTrack else { return }
        queue = [current] + tracks.filter { $0.id != current.id }
        currentIndex = 0
        unshuffledQueue = queue
        notifyQueueChanged()
    }

    func removeFromQueue(_ track: Track) {
        guard let index = queue.firstIndex(where: { $0.id == track.id }) else { return }
        removeFromQueue(at: IndexSet(integer: index))
    }

    private func playCurrentTrack() {
        guard let track = currentTrack else { return }
        errorMessage = nil
        stopCurrentEngine()
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            errorMessage = "Не удалось настроить аудиосессию: \(error.localizedDescription)"
        }

        switch track.source {
        case .library(_):
            guard let item = libraryService.mediaItem(for: track) else {
                errorMessage = "Композиция больше недоступна в медиатеке устройства. Обновите медиатеку."
                isPlaying = false
                return
            }
            mediaPlayer.setQueue(with: MPMediaItemCollection(items: [item]))
            mediaPlayer.play()
            duration = track.duration
            isPlaying = true
            enginePrepared = true
        case let .imported(filename):
            let url = Self.importedFileURL(filename: filename)
            guard FileManager.default.fileExists(atPath: url.path) else {
                errorMessage = "Файл «\(track.title)» не найден. Возможно, он был удалён из приложения."
                isPlaying = false
                return
            }
            let player = AVPlayer(url: url)
            filePlayer = player
            duration = track.duration > 0 ? track.duration : 0
            installTimeObserver(for: player)
            installCompletionObserver(for: player.currentItem)
            player.play()
            isPlaying = true
            enginePrepared = true
        }

        currentTime = 0
        onTrackChange?(track)
        notifyQueueChanged()
        startProgressTimer()
        refreshNowPlayingInfo()
    }

    private func stopCurrentEngine() {
        timer?.invalidate()
        timer = nil
        if let timeObserver, let filePlayer { filePlayer.removeTimeObserver(timeObserver) }
        timeObserver = nil
        if let completionObserver { NotificationCenter.default.removeObserver(completionObserver) }
        completionObserver = nil
        filePlayer?.pause()
        filePlayer = nil
        mediaPlayer.stop()
        enginePrepared = false
        currentTime = 0
    }

    private func stopPlayback() {
        stopCurrentEngine()
        queue = []
        unshuffledQueue = []
        currentIndex = 0
        duration = 0
        isPlaying = false
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        notifyQueueChanged()
    }

    func restoreQueue(_ tracks: [Track], currentTrackID: String?) {
        guard queue.isEmpty, !tracks.isEmpty else { return }
        queue = tracks
        unshuffledQueue = tracks
        currentIndex = tracks.firstIndex(where: { $0.id == currentTrackID }) ?? 0
        duration = currentTrack?.duration ?? 0
        isPlaying = false
        notifyQueueChanged()
    }

    private func notifyQueueChanged() {
        onQueueChange?(queue, currentTrack)
    }

    private func installTimeObserver(for player: AVPlayer) {
        let interval = CMTime(seconds: 0.5, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            Task { @MainActor in
                guard let self else { return }
                let value = time.seconds
                if value.isFinite { self.currentTime = value }
                let itemDuration = player.currentItem?.duration.seconds ?? 0
                if itemDuration.isFinite && itemDuration > 0 { self.duration = itemDuration }
                self.isPlaying = player.timeControlStatus == .playing
                self.refreshNowPlayingInfo()
            }
        }
    }

    private func installCompletionObserver(for item: AVPlayerItem?) {
        guard let item else { return }
        completionObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.handleTrackFinished() }
        }
    }

    private func startProgressTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if self.currentTrack?.persistentLibraryID != nil {
                    let wasPlaying = self.isPlaying
                    let reportedTime = self.mediaPlayer.currentPlaybackTime
                    if reportedTime.isFinite, reportedTime >= 0 {
                        self.currentTime = reportedTime
                    }
                    let state = self.mediaPlayer.playbackState
                    if state == .playing {
                        self.isPlaying = true
                    } else if wasPlaying,
                              state == .stopped,
                              self.duration > 0,
                              self.currentTime >= self.duration - 1.0 {
                        // The system player stops at the end of the one-item queue
                        // we use for each library track. Advance our app-level queue.
                        self.handleTrackFinished()
                        return
                    } else {
                        self.isPlaying = false
                    }
                }
                self.refreshNowPlayingInfo()
            }
        }
    }

    private func handleTrackFinished() {
        if repeatMode == .one {
            playCurrentTrack()
        } else {
            next()
        }
    }

    private func refreshNowPlayingInfo() {
        guard let track = currentTrack else { return }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.artist,
            MPMediaItemPropertyAlbumTitle: track.album,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
            MPNowPlayingInfoPropertyPlaybackQueueIndex: currentIndex,
            MPNowPlayingInfoPropertyPlaybackQueueCount: queue.count
        ]
        if duration > 0 { info[MPMediaItemPropertyPlaybackDuration] = duration }
        if let data = track.artworkData, let image = UIImage(data: data) {
            let artwork = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
            info[MPMediaItemPropertyArtwork] = artwork
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    private func configureRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget(self, action: #selector(remotePlay(_:)))
        center.pauseCommand.addTarget(self, action: #selector(remotePause(_:)))
        center.togglePlayPauseCommand.addTarget(self, action: #selector(remoteToggle(_:)))
        center.nextTrackCommand.addTarget(self, action: #selector(remoteNext(_:)))
        center.previousTrackCommand.addTarget(self, action: #selector(remotePrevious(_:)))
        center.changePlaybackPositionCommand.addTarget(self, action: #selector(remoteSeek(_:)))
    }

    @objc private func remotePlay(_ event: MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus {
        play()
        return .success
    }

    @objc private func remotePause(_ event: MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus {
        pause()
        return .success
    }

    @objc private func remoteToggle(_ event: MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus {
        togglePlayback()
        return .success
    }

    @objc private func remoteNext(_ event: MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus {
        next()
        return .success
    }

    @objc private func remotePrevious(_ event: MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus {
        previous()
        return .success
    }

    @objc private func remoteSeek(_ event: MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus {
        guard let positionEvent = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
        seek(to: positionEvent.positionTime)
        return .success
    }

    @objc private func handleAudioRouteChange(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let rawReason = userInfo[AVAudioSessionRouteChangeReasonKey] as? UInt,
              let reason = AVAudioSession.RouteChangeReason(rawValue: rawReason) else { return }
        if reason == .oldDeviceUnavailable { pause() }
    }

    @objc private func handleAudioInterruption(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let rawType = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: rawType) else { return }
        if type == .began {
            pause()
        }
    }

    private static func importedFileURL(filename: String) -> URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documents.appendingPathComponent("Imported", isDirectory: true).appendingPathComponent(filename)
    }
}
