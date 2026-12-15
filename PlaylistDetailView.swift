import SwiftUI

struct PlaylistDetailView: View {
    let playlist: Playlist
    @EnvironmentObject private var store: LibraryStore
    @EnvironmentObject private var library: AudioLibraryService
    @EnvironmentObject private var playback: PlaybackManager
    @Environment(\.dismiss) private var dismiss
    @State private var showPicker = false
    @State private var showEditor = false
    @State private var showDeleteConfirmation = false

    private var currentPlaylist: Playlist {
        store.playlists.first(where: { $0.id == playlist.id }) ?? playlist
    }

    private var allTracks: [Track] { store.importedTracks + library.tracks }
    private var playlistTracks: [Track] {
        currentPlaylist.trackIDs.compactMap { id in allTracks.first(where: { $0.id == id }) }
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 13) {
                    TrackArtwork(track: playlistTracks.first, cornerRadius: 22)
                        .frame(maxWidth: .infinity)
                        .frame(height: 190)
                    Text(currentPlaylist.name)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.silverText)
                    if !currentPlaylist.description.isEmpty {
                        Text(currentPlaylist.description)
                            .font(.system(size: 12))
                            .foregroundStyle(Color.mutedSilver)
                    }
                    Text("\(playlistTracks.count) композиций")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.mutedSilver)
                    HStack(spacing: 10) {
                        Button {
                            if let first = playlistTracks.first { playback.play(playlistTracks, startingAt: first) }
                        } label: {
                            Label("Слушать", systemImage: "play.fill")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.graphite)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 11)
                                .background(Color.silver, in: Capsule())
                        }
                        .disabled(playlistTracks.isEmpty)
                        .buttonStyle(SilverButtonStyle())
                        Button { showPicker = true } label: {
                            Image(systemName: "plus")
                                .foregroundStyle(Color.silverText)
                                .frame(width: 40, height: 40)
                                .liquidGlass(cornerRadius: 14)
                        }
                        .buttonStyle(SilverButtonStyle())
                    }
                }
                .padding(.vertical, 8)
                .listRowBackground(Color.graphite)
            }
            Section("Композиции") {
                ForEach(playlistTracks) { track in
                    TrackRow(track: track, tracks: playlistTracks)
                        .listRowBackground(Color.graphiteElevated)
                        .swipeActions {
                            Button(role: .destructive) {
                                store.removeTrack(id: track.id, from: currentPlaylist)
                            } label: {
                                Label("Удалить", systemImage: "minus.circle")
                            }
                        }
                }
                .onMove { source, destination in
                    store.movePlaylistTrack(from: source, to: destination, playlist: currentPlaylist)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color.graphite)
        .navigationTitle("Плейлист")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Изменить", systemImage: "pencil") { showEditor = true }
                    Button("Удалить плейлист", systemImage: "trash", role: .destructive) { showDeleteConfirmation = true }
                } label: {
                    Image(systemName: "ellipsis.circle").foregroundStyle(Color.silver)
                }
            }
            ToolbarItem(placement: .topBarTrailing) { EditButton().tint(Color.silver) }
        }
        .sheet(isPresented: $showPicker) {
            TrackPickerView(tracks: allTracks, playlist: currentPlaylist)
        }
        .sheet(isPresented: $showEditor) {
            EditPlaylistView(playlist: currentPlaylist)
        }
        .confirmationDialog("Удалить плейлист «\(currentPlaylist.name)»?", isPresented: $showDeleteConfirmation, titleVisibility: .visible) {
            Button("Удалить", role: .destructive) {
                store.deletePlaylist(currentPlaylist)
                dismiss()
            }
            Button("Отмена", role: .cancel) {}
        }
    }
}

struct TrackPickerView: View {
    let tracks: [Track]
    let playlist: Playlist
    @EnvironmentObject private var store: LibraryStore
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var filteredTracks: [Track] {
        guard !query.isEmpty else { return tracks }
        return tracks.filter {
            $0.title.localizedCaseInsensitiveContains(query) ||
            $0.artist.localizedCaseInsensitiveContains(query) ||
            $0.album.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredTracks) { track in
                    HStack {
                        TrackRow(track: track)
                        Button {
                            store.add(track, to: playlist)
                        } label: {
                            Image(systemName: playlist.trackIDs.contains(track.id) ? "checkmark.circle.fill" : "plus.circle")
                                .font(.system(size: 21))
                                .foregroundStyle(playlist.trackIDs.contains(track.id) ? Color.mutedSilver : Color.silver)
                        }
                        .disabled(playlist.trackIDs.contains(track.id))
                    }
                    .listRowBackground(Color.graphiteElevated)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color.graphite)
            .navigationTitle("Добавить композиции")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, prompt: "Песня, артист или альбом")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Готово") { dismiss() }.tint(Color.silver) }
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct EditPlaylistView: View {
    let playlist: Playlist
    @EnvironmentObject private var store: LibraryStore
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var description: String

    init(playlist: Playlist) {
        self.playlist = playlist
        _name = State(initialValue: playlist.name)
        _description = State(initialValue: playlist.description)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Данные плейлиста") {
                    TextField("Название", text: $name)
                    TextField("Описание", text: $description, axis: .vertical).lineLimit(2...4)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.graphite)
            .foregroundStyle(Color.silverText)
            .navigationTitle("Изменить плейлист")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() }.tint(Color.mutedSilver) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        var updated = playlist
                        updated.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        updated.description = description
                        store.updatePlaylist(updated)
                        dismiss()
                    }
                    .tint(Color.silver)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
