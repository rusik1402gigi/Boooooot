import SwiftUI

struct SearchView: View {
    @EnvironmentObject private var store: LibraryStore
    @EnvironmentObject private var library: AudioLibraryService
    @State private var query = ""

    private var allTracks: [Track] { store.importedTracks + library.tracks }
    private var filteredTracks: [Track] {
        guard !query.isEmpty else { return [] }
        return allTracks.filter {
            $0.title.localizedCaseInsensitiveContains(query) ||
            $0.artist.localizedCaseInsensitiveContains(query) ||
            $0.album.localizedCaseInsensitiveContains(query)
        }
    }
    private var filteredPlaylists: [Playlist] {
        guard !query.isEmpty else { return [] }
        return store.playlists.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 11) {
                        Image(systemName: "magnifyingglass").foregroundStyle(Color.mutedSilver)
                        TextField("Песня, артист, альбом…", text: $query)
                            .font(.system(size: 15))
                            .foregroundStyle(Color.silverText)
                            .autocorrectionDisabled()
                    }
                    .padding(15)
                    .liquidGlass(cornerRadius: 17)

                    if query.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Найди свой звук")
                                .font(.system(size: 24, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.silverText)
                            Text("Поиск работает по названиям песен, исполнителям, альбомам и плейлистам.")
                                .font(.system(size: 13))
                                .foregroundStyle(Color.mutedSilver)
                        }
                        .padding(.top, 12)
                    } else if filteredTracks.isEmpty && filteredPlaylists.isEmpty {
                        ContentUnavailableView.search(text: query)
                            .padding(.top, 40)
                    } else {
                        if !filteredTracks.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionHeading(title: "Композиции", trailing: "\(filteredTracks.count)")
                                ForEach(filteredTracks) { track in TrackRow(track: track, tracks: filteredTracks) }
                            }
                        }
                        if !filteredPlaylists.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionHeading(title: "Плейлисты")
                                ForEach(filteredPlaylists) { playlist in
                                    NavigationLink {
                                        PlaylistDetailView(playlist: playlist)
                                    } label: {
                                        PlaylistRow(playlist: playlist, tracks: allTracks)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 22)
                .padding(.bottom, 30)
            }
            .background(Color.graphite)
            .navigationTitle("Поиск")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct FavoritesView: View {
    @EnvironmentObject private var store: LibraryStore
    @EnvironmentObject private var library: AudioLibraryService
    @EnvironmentObject private var playback: PlaybackManager

    private var tracks: [Track] {
        (store.importedTracks + library.tracks).filter { store.favoriteIDs.contains($0.id) }
    }

    var body: some View {
        NavigationStack {
            List {
                if !tracks.isEmpty {
                    Button {
                        if let first = tracks.first { playback.play(tracks, startingAt: first) }
                    } label: {
                        Label("Воспроизвести избранное", systemImage: "play.fill")
                            .foregroundStyle(Color.silverText)
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .listRowBackground(Color.graphiteElevated)
                }
                ForEach(tracks) { track in
                    TrackRow(track: track, tracks: tracks)
                        .listRowBackground(Color.graphiteElevated)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color.graphite)
            .navigationTitle("Избранное")
            .overlay {
                if tracks.isEmpty {
                    ContentUnavailableView("Пока ничего нет", systemImage: "heart", description: Text("Отмечай композиции сердцем, и они появятся здесь."))
                }
            }
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject private var library: AudioLibraryService
    @EnvironmentObject private var store: LibraryStore

    var body: some View {
        NavigationStack {
            List {
                Section("Медиатека") {
                    HStack {
                        Label("Доступ к музыке", systemImage: "music.note.list")
                        Spacer()
                        Text(accessTitle)
                            .font(.system(size: 12))
                            .foregroundStyle(Color.mutedSilver)
                    }
                    Button {
                        library.refresh()
                        if library.authorizationStatus == .notDetermined { library.requestAccess() }
                    } label: {
                        Label("Обновить медиатеку", systemImage: "arrow.clockwise")
                            .foregroundStyle(Color.silverText)
                    }
                }
                Section("Данные") {
                    HStack {
                        Label("Импортированные файлы", systemImage: "folder")
                        Spacer()
                        Text("\(store.importedTracks.count)")
                            .foregroundStyle(Color.mutedSilver)
                    }
                    HStack {
                        Label("Плейлисты", systemImage: "text.badge.star")
                        Spacer()
                        Text("\(store.playlists.count)")
                            .foregroundStyle(Color.mutedSilver)
                    }
                }
                Section("О приложении") {
                    HStack {
                        Text("Liquid Player")
                        Spacer()
                        Text("Версия 1.0")
                            .foregroundStyle(Color.mutedSilver)
                    }
                    Text("Graphite Silver Liquid Glass. Личная музыкальная библиотека без сторонних музыкальных сервисов.")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.mutedSilver)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.graphite)
            .foregroundStyle(Color.silverText)
            .navigationTitle("Настройки")
        }
    }

    private var accessTitle: String {
        switch library.authorizationStatus {
        case .authorized: return "Разрешён"
        case .denied: return "Запрещён"
        case .restricted: return "Ограничен"
        case .notDetermined: return "Не запрошен"
        @unknown default: return "Неизвестно"
        }
    }
}
