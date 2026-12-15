import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @EnvironmentObject private var store: LibraryStore
    @EnvironmentObject private var library: AudioLibraryService
    @EnvironmentObject private var playback: PlaybackManager
    @State private var showImporter = false
    @State private var showCreatePlaylist = false
    @State private var importError: String?

    private var allTracks: [Track] {
        (store.importedTracks + library.tracks).sorted { $0.dateAdded > $1.dateAdded }
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 29) {
                    header
                    if !library.hasAccess { accessCard }
                    recentlyAddedSection
                    historySection
                    shortcutsSection
                    playlistsSection
                    importSection
                }
                .padding(.horizontal, 22)
                .padding(.top, 22)
                .padding(.bottom, 28)
            }
            .background(Color.graphite)
            .toolbar(.hidden, for: .navigationBar)
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.audio],
                allowsMultipleSelection: true,
                onCompletion: handleImport
            )
            .sheet(isPresented: $showCreatePlaylist) {
                NewPlaylistView()
            }
            .alert("Не удалось импортировать файл", isPresented: Binding(
                get: { importError != nil },
                set: { if !$0 { importError = nil } }
            )) {
                Button("Закрыть", role: .cancel) { importError = nil }
            } message: {
                Text(importError ?? "Попробуйте выбрать другой аудиофайл.")
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 7) {
                Text("LIQUID PLAYER")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(2.4)
                    .foregroundStyle(Color.mutedSilver)
                Text("Медиатека")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.silverText)
                Text("Музыка в своём ритме.")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.mutedSilver)
            }
            Spacer()
            Button { showImporter = true } label: {
                Image(systemName: "plus")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.silverText)
                    .frame(width: 46, height: 46)
                    .liquidGlass(cornerRadius: 16)
            }
            .buttonStyle(SilverButtonStyle())
            .accessibilityLabel("Импортировать музыку")
        }
    }

    private var accessCard: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(spacing: 10) {
                Image(systemName: "music.note.list")
                    .font(.system(size: 19))
                    .foregroundStyle(Color.silver)
                Text("Доступ к медиатеке")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.silverText)
            }
            Text(accessDescription)
                .font(.system(size: 13))
                .foregroundStyle(Color.mutedSilver)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                if library.authorizationStatus == .authorized {
                    library.refresh()
                } else {
                    library.requestAccess()
                }
            } label: {
                HStack(spacing: 8) {
                    if library.isLoading { ProgressView().tint(Color.graphite) }
                    Text(library.isLoading ? "Загрузка…" : accessButtonTitle)
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(Color.graphite)
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(Color.silver, in: Capsule())
            }
            .buttonStyle(SilverButtonStyle())
            .disabled(library.isLoading || library.authorizationStatus == .denied || library.authorizationStatus == .restricted)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(cornerRadius: 22)
    }

    private var accessDescription: String {
        switch library.authorizationStatus {
        case .notDetermined:
            return "Разрешение позволит показывать песни, уже доступные в медиатеке этого iPhone. Можно пользоваться приложением и без него, импортируя свои аудиофайлы."
        case .denied:
            return "Доступ запрещён в настройках iPhone. Вы всё ещё можете добавлять аудиофайлы через кнопку «+»."
        case .restricted:
            return "Доступ к медиатеке ограничен системными настройками устройства. Импорт аудиофайлов остаётся доступен."
        case .authorized:
            return "Медиатека доступна."
        @unknown default:
            return "Статус доступа к медиатеке неизвестен."
        }
    }

    private var accessButtonTitle: String {
        switch library.authorizationStatus {
        case .notDetermined: return "Разрешить доступ"
        case .authorized: return "Обновить медиатеку"
        default: return "Доступ ограничен"
        }
    }

    private var recentlyAddedSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            SectionHeading(title: "Недавно добавленные", trailing: "\(allTracks.count) треков")
            if allTracks.isEmpty {
                EmptyLibraryCard {
                    showImporter = true
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(Array(allTracks.prefix(8))) { track in
                            Button {
                                playback.play(allTracks, startingAt: track)
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    TrackArtwork(track: track, cornerRadius: 17)
                                        .frame(width: 142, height: 142)
                                    Text(track.title)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(Color.silverText)
                                        .lineLimit(1)
                                    Text(track.artist)
                                        .font(.system(size: 11))
                                        .foregroundStyle(Color.mutedSilver)
                                        .lineLimit(1)
                                }
                                .frame(width: 142, alignment: .leading)
                            }
                            .buttonStyle(SilverButtonStyle())
                        }
                    }
                }
                .contentMargins(.trailing, 2)
            }
        }
    }

    private var historySection: some View {
        let historyTracks = store.historyIDs.compactMap { id in allTracks.first(where: { $0.id == id }) }
        return Group {
            if !historyTracks.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeading(title: "Недавно воспроизведено", trailing: "ИСТОРИЯ")
                    ForEach(Array(historyTracks.prefix(3))) { track in
                        TrackRow(track: track, tracks: historyTracks)
                    }
                }
            }
        }
    }

    private var shortcutsSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            SectionHeading(title: "Коллекция")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 11) {
                NavigationLink {
                    TrackListView(title: "Все песни", tracks: allTracks)
                } label: {
                    ShortcutTile(title: "Песни", subtitle: "\(allTracks.count) композиций", symbol: "music.note.list")
                }
                NavigationLink {
                    GroupedTracksView(title: "Альбомы", tracks: allTracks, grouping: .album)
                } label: {
                    ShortcutTile(title: "Альбомы", subtitle: "По альбомам", symbol: "square.stack")
                }
                NavigationLink {
                    GroupedTracksView(title: "Исполнители", tracks: allTracks, grouping: .artist)
                } label: {
                    ShortcutTile(title: "Исполнители", subtitle: "По артистам", symbol: "person.2")
                }
                NavigationLink {
                    PlaylistsView()
                } label: {
                    ShortcutTile(title: "Плейлисты", subtitle: "Твои подборки", symbol: "text.badge.star")
                }
            }
        }
    }

    private var playlistsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                SectionHeading(title: "Плейлисты")
                Spacer()
                Button { showCreatePlaylist = true } label: {
                    Image(systemName: "plus.circle")
                        .font(.system(size: 20))
                        .foregroundStyle(Color.silver)
                }
                .buttonStyle(SilverButtonStyle())
            }
            if store.playlists.isEmpty {
                Text("Создай подборку для своих любимых композиций.")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.mutedSilver)
                    .padding(.vertical, 4)
            } else {
                ForEach(store.playlists.prefix(4)) { playlist in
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

    private var importSection: some View {
        Button { showImporter = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "square.and.arrow.down")
                    .font(.system(size: 17))
                Text("Добавить аудиофайлы")
                    .font(.system(size: 14, weight: .semibold))
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(Color.silverText)
            .padding(17)
            .liquidGlass(cornerRadius: 18)
        }
        .buttonStyle(SilverButtonStyle())
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case let .success(urls):
            do {
                let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                let folder = documents.appendingPathComponent("Imported", isDirectory: true)
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                for url in urls {
                    let hasAccess = url.startAccessingSecurityScopedResource()
                    defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
                    let filename = "\(UUID().uuidString).\(url.pathExtension.isEmpty ? "audio" : url.pathExtension)"
                    let destination = folder.appendingPathComponent(filename)
                    try FileManager.default.copyItem(at: url, to: destination)
                    let track = Track(
                        id: "file-\(UUID().uuidString)",
                        title: url.deletingPathExtension().lastPathComponent,
                        artist: "Импортированный файл",
                        album: "Локальная музыка",
                        source: .imported(filename: filename)
                    )
                    store.addImportedTrack(track)
                }
            } catch {
                importError = error.localizedDescription
            }
        case let .failure(error):
            importError = error.localizedDescription
        }
    }
}

struct EmptyLibraryCard: View {
    var importAction: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: "waveform")
                .font(.system(size: 27, weight: .light))
                .foregroundStyle(Color.silver)
            Text("Здесь пока тихо")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.silverText)
            Text("Разреши доступ к медиатеке или добавь аудиофайлы с устройства.")
                .font(.system(size: 12))
                .foregroundStyle(Color.mutedSilver)
            Button("Импортировать музыку", action: importAction)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.silverText)
                .padding(.top, 3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .liquidGlass(cornerRadius: 22)
    }
}

struct ShortcutTile: View {
    let title: String
    let subtitle: String
    let symbol: String
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(Color.silver)
                .frame(width: 39, height: 39)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.silverText)
                Text(subtitle).font(.system(size: 10)).foregroundStyle(Color.mutedSilver)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(cornerRadius: 17)
    }
}

struct PlaylistRow: View {
    let playlist: Playlist
    let tracks: [Track]
    var body: some View {
        HStack(spacing: 13) {
            TrackArtwork(track: tracks.first(where: { playlist.trackIDs.contains($0.id) }), cornerRadius: 13)
                .frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 4) {
                Text(playlist.name).font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.silverText)
                Text("\(playlist.trackIDs.count) треков")
                    .font(.system(size: 11)).foregroundStyle(Color.mutedSilver)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.mutedSilver)
        }
        .padding(.vertical, 3)
    }
}

enum TrackGrouping: Equatable { case album, artist }

struct GroupedTracksView: View {
    let title: String
    let tracks: [Track]
    let grouping: TrackGrouping

    private var groups: [(String, [Track])] {
        let grouped = Dictionary(grouping: tracks) { track in
            grouping == .album ? track.album : track.artist
        }
        return grouped.keys.sorted().map { key in
            (key, (grouped[key] ?? []).sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending })
        }
    }

    var body: some View {
        List {
            ForEach(Array(groups.enumerated()), id: \.offset) { entry in
                let group = entry.element
                let name = group.0
                let items = group.1
                NavigationLink {
                    TrackListView(title: name, tracks: items)
                } label: {
                    HStack(spacing: 13) {
                        TrackArtwork(track: items.first, cornerRadius: 12).frame(width: 48, height: 48)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(name).foregroundStyle(Color.silverText).font(.system(size: 14, weight: .semibold))
                            Text("\(items.count) треков").foregroundStyle(Color.mutedSilver).font(.system(size: 11))
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(Color.graphiteElevated)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.graphite)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .foregroundStyle(Color.silverText)
        .overlay {
            if groups.isEmpty { ContentUnavailableView("Пока пусто", systemImage: "square.stack", description: Text("Добавленные композиции появятся здесь.")) }
        }
    }
}

struct TrackListView: View {
    let title: String
    let tracks: [Track]
    @EnvironmentObject private var playback: PlaybackManager

    var body: some View {
        List {
            if !tracks.isEmpty {
                Button {
                    playback.play(tracks, startingAt: tracks[0])
                } label: {
                    Label("Воспроизвести всё", systemImage: "play.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.silverText)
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
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .overlay {
            if tracks.isEmpty { ContentUnavailableView("Нет композиций", systemImage: "music.note", description: Text("Добавь музыку, чтобы наполнить этот раздел.")) }
        }
    }
}

struct PlaylistsView: View {
    @EnvironmentObject private var store: LibraryStore
    @EnvironmentObject private var library: AudioLibraryService
    @State private var showCreate = false
    private var allTracks: [Track] { store.importedTracks + library.tracks }

    var body: some View {
        List {
            ForEach(store.playlists) { playlist in
                NavigationLink {
                    PlaylistDetailView(playlist: playlist)
                } label: {
                    PlaylistRow(playlist: playlist, tracks: allTracks)
                }
                .listRowBackground(Color.graphiteElevated)
            }
            .onDelete { offsets in
                offsets.map { store.playlists[$0] }.forEach(store.deletePlaylist)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color.graphite)
        .navigationTitle("Плейлисты")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showCreate = true } label: { Image(systemName: "plus") }
                    .tint(Color.silver)
            }
        }
        .sheet(isPresented: $showCreate) { NewPlaylistView() }
        .overlay {
            if store.playlists.isEmpty {
                ContentUnavailableView("Нет плейлистов", systemImage: "text.badge.plus", description: Text("Создай свою первую музыкальную подборку."))
            }
        }
    }
}

struct NewPlaylistView: View {
    @EnvironmentObject private var store: LibraryStore
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var description = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Новая подборка") {
                    TextField("Название", text: $name)
                    TextField("Описание (необязательно)", text: $description, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.graphite)
            .foregroundStyle(Color.silverText)
            .navigationTitle("Новый плейлист")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() }.tint(Color.mutedSilver) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Создать") {
                        store.createPlaylist(name: name, description: description)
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
