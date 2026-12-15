import SwiftUI
import UIKit

struct PlayerView: View {
    @EnvironmentObject private var playback: PlaybackManager
    @EnvironmentObject private var store: LibraryStore
    @Environment(\.dismiss) private var dismiss
    @State private var showQueue = false
    @State private var showPlaylistPicker = false
    @State private var showError = false

    var body: some View {
        ZStack {
            Color.graphite.ignoresSafeArea()
            RadialGradient(
                colors: [Color.white.opacity(0.075), Color.graphite.opacity(0)],
                center: .top,
                startRadius: 20,
                endRadius: 470
            )
            .ignoresSafeArea()

            if let track = playback.currentTrack {
                playerContent(track: track)
            } else {
                ContentUnavailableView("Ничего не воспроизводится", systemImage: "waveform", description: Text("Выбери композицию в медиатеке."))
                    .foregroundStyle(Color.silverText)
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showQueue) { QueueView().presentationDetents([.medium, .large]) }
        .sheet(isPresented: $showPlaylistPicker) { AddCurrentTrackToPlaylistView() }
        .alert("Проблема воспроизведения", isPresented: $showError) {
            Button("Понятно", role: .cancel) { playback.errorMessage = nil }
        } message: {
            Text(playback.errorMessage ?? "Не удалось воспроизвести композицию.")
        }
        .onChange(of: playback.errorMessage) { _, value in showError = value != nil }
    }

    private func playerContent(track: Track) -> some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.silverText)
                        .frame(width: 42, height: 42)
                        .liquidGlass(cornerRadius: 15)
                }
                .buttonStyle(SilverButtonStyle())
                Spacer()
                VStack(spacing: 3) {
                    Text("СЕЙЧАС ИГРАЕТ")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.7)
                        .foregroundStyle(Color.mutedSilver)
                    Text(track.album)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.silverText)
                        .lineLimit(1)
                }
                Spacer()
                Menu {
                    Button("Добавить в плейлист", systemImage: "text.badge.plus") { showPlaylistPicker = true }
                    Button("Открыть очередь", systemImage: "list.bullet") { showQueue = true }
                    Button("Воспроизвести следующим", systemImage: "text.line.first.and.arrowtriangle.forward") {
                        if let current = playback.currentTrack { playback.playNext(current) }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.silverText)
                        .frame(width: 42, height: 42)
                        .liquidGlass(cornerRadius: 15)
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 14)

            Spacer(minLength: 20)

            GeometryReader { proxy in
                TrackArtwork(track: track, cornerRadius: 28)
                    .shadow(color: Color.white.opacity(0.08), radius: 25, y: 12)
                    .frame(width: min(proxy.size.width, proxy.size.height, 370), height: min(proxy.size.width, proxy.size.height, 370))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .scaleEffect(playback.isPlaying ? 1 : 0.975)
                    .animation(.spring(response: 0.5, dampingFraction: 0.78), value: playback.isPlaying)
            }
            .frame(maxHeight: 370)
            .padding(.horizontal, 28)

            Spacer(minLength: 25)

            VStack(spacing: 6) {
                Text(track.title)
                    .font(.system(size: 23, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.silverText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(track.artist)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color.mutedSilver)
                    .lineLimit(1)
            }
            .padding(.horizontal, 28)

            VStack(spacing: 8) {
                Slider(
                    value: Binding(
                        get: { playback.currentTime },
                        set: { playback.seek(to: $0) }
                    ),
                    in: 0...max(playback.duration, 1)
                )
                .tint(Color.silver)
                .disabled(playback.duration <= 0)
                HStack {
                    Text(timeString(playback.currentTime))
                    Spacer()
                    Text("−\(timeString(max(0, playback.duration - playback.currentTime)))")
                }
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(Color.mutedSilver)
            }
            .padding(.horizontal, 28)
            .padding(.top, 25)

            HStack(spacing: 0) {
                Button {
                    playback.toggleShuffle()
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    Image(systemName: "shuffle")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(playback.isShuffleEnabled ? Color.silverText : Color.mutedSilver)
                        .frame(maxWidth: .infinity)
                }
                Button { playback.previous() } label: {
                    Image(systemName: "backward.end.fill")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(Color.silverText)
                        .frame(maxWidth: .infinity)
                }
                Button {
                    playback.togglePlayback()
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                } label: {
                    Image(systemName: playback.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(Color.graphite)
                        .frame(width: 68, height: 68)
                        .background(Color.silver, in: Circle())
                        .shadow(color: Color.white.opacity(0.1), radius: 14, y: 5)
                }
                .buttonStyle(SilverButtonStyle())
                Button { playback.next() } label: {
                    Image(systemName: "forward.end.fill")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(Color.silverText)
                        .frame(maxWidth: .infinity)
                }
                Button { playback.cycleRepeatMode() } label: {
                    Image(systemName: playback.repeatMode.symbol)
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(playback.repeatMode == .off ? Color.mutedSilver : Color.silverText)
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(SilverButtonStyle())
            .padding(.horizontal, 18)
            .padding(.top, 22)

            HStack {
                Button { store.toggleFavorite(track) } label: {
                    Label(store.isFavorite(track) ? "В избранном" : "В избранное", systemImage: store.isFavorite(track) ? "heart.fill" : "heart")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.mutedSilver)
                }
                Spacer()
                Button { showQueue = true } label: {
                    Label("Очередь", systemImage: "list.bullet")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.mutedSilver)
                }
            }
            .padding(.horizontal, 30)
            .padding(.top, 22)
            .padding(.bottom, 28)
        }
    }

    private func timeString(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite else { return "0:00" }
        let total = max(0, Int(seconds))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

struct AddCurrentTrackToPlaylistView: View {
    @EnvironmentObject private var store: LibraryStore
    @EnvironmentObject private var playback: PlaybackManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.playlists) { playlist in
                    Button {
                        if let track = playback.currentTrack { store.add(track, to: playlist) }
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(playlist.name).foregroundStyle(Color.silverText)
                                Text("\(playlist.trackIDs.count) треков").font(.system(size: 11)).foregroundStyle(Color.mutedSilver)
                            }
                            Spacer()
                            Image(systemName: "plus.circle").foregroundStyle(Color.silver)
                        }
                    }
                    .listRowBackground(Color.graphiteElevated)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.graphite)
            .navigationTitle("Добавить в плейлист")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Готово") { dismiss() }.tint(Color.silver) } }
            .overlay {
                if store.playlists.isEmpty {
                    ContentUnavailableView("Нет плейлистов", systemImage: "text.badge.plus", description: Text("Сначала создай плейлист в разделе «Медиатека»."))
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct QueueView: View {
    @EnvironmentObject private var playback: PlaybackManager

    private var upcomingTracks: [Track] {
        playback.queue.filter { $0.id != playback.currentTrack?.id }
    }

    var body: some View {
        NavigationStack {
            List {
                if let current = playback.currentTrack {
                    Section("Сейчас играет") {
                        HStack(spacing: 12) {
                            TrackArtwork(track: current, cornerRadius: 10).frame(width: 42, height: 42)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(current.title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.silverText)
                                Text(current.artist).font(.system(size: 11)).foregroundStyle(Color.mutedSilver)
                            }
                            Spacer()
                            Image(systemName: "waveform").foregroundStyle(Color.silver)
                        }
                        .listRowBackground(Color.graphiteElevated)
                    }
                }
                Section("Далее") {
                    ForEach(upcomingTracks) { track in
                        HStack(spacing: 11) {
                            TrackArtwork(track: track, cornerRadius: 9).frame(width: 40, height: 40)
                            Button {
                                playback.play(playback.queue, startingAt: track)
                            } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(track.title).font(.system(size: 13, weight: .medium)).foregroundStyle(Color.silverText).lineLimit(1)
                                    Text(track.artist).font(.system(size: 11)).foregroundStyle(Color.mutedSilver).lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(.plain)
                        }
                        .listRowBackground(Color.graphiteElevated)
                    }
                    .onMove(perform: moveUpcoming)
                    .onDelete(perform: deleteUpcoming)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.graphite)
            .navigationTitle("Очередь")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { EditButton().tint(Color.silver) } }
            .overlay {
                if playback.queue.isEmpty {
                    ContentUnavailableView("Очередь пуста", systemImage: "list.bullet", description: Text("Запусти композицию из медиатеки, чтобы добавить её сюда."))
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func moveUpcoming(from source: IndexSet, to destination: Int) {
        var reordered = upcomingTracks
        let moving = source.sorted().compactMap { reordered.indices.contains($0) ? reordered[$0] : nil }
        for itemIndex in source.sorted(by: >) where reordered.indices.contains(itemIndex) {
            reordered.remove(at: itemIndex)
        }
        let adjustedDestination = max(0, destination - source.filter { $0 < destination }.count)
        reordered.insert(contentsOf: moving, at: min(adjustedDestination, reordered.count))
        playback.setUpcomingOrder(reordered)
    }

    private func deleteUpcoming(at offsets: IndexSet) {
        let selected = offsets.compactMap { upcomingTracks.indices.contains($0) ? upcomingTracks[$0] : nil }
        selected.forEach { playback.removeFromQueue($0) }
    }
}
