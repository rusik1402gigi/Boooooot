import SwiftUI

private enum AppTab: String, CaseIterable {
    case library, search, favorites, settings

    var title: String {
        switch self {
        case .library: return "Медиатека"
        case .search: return "Поиск"
        case .favorites: return "Избранное"
        case .settings: return "Настройки"
        }
    }

    var symbol: String {
        switch self {
        case .library: return "square.stack.3d.up"
        case .search: return "magnifyingglass"
        case .favorites: return "heart"
        case .settings: return "slider.horizontal.3"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject private var playback: PlaybackManager
    @EnvironmentObject private var libraryStore: LibraryStore
    @EnvironmentObject private var libraryService: AudioLibraryService
    @State private var selectedTab: AppTab = .library
    @State private var showPlayer = false

    var body: some View {
        ZStack {
            Color.graphite.ignoresSafeArea()
            Group {
                switch selectedTab {
                case .library: LibraryView()
                case .search: SearchView()
                case .favorites: FavoritesView()
                case .settings: SettingsView()
                }
            }
            .id(selectedTab)
            .transition(.opacity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 9) {
                MiniPlayer { showPlayer = true }
                HStack(spacing: 0) {
                    ForEach(AppTab.allCases, id: \.self) { tab in
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) { selectedTab = tab }
                        } label: {
                            VStack(spacing: 5) {
                                Image(systemName: tab.symbol)
                                    .font(.system(size: 17, weight: selectedTab == tab ? .semibold : .regular))
                                Text(tab.title)
                                    .font(.system(size: 9, weight: selectedTab == tab ? .semibold : .medium))
                            }
                            .foregroundStyle(selectedTab == tab ? Color.silverText : Color.mutedSilver)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 10)
                            .padding(.bottom, 6)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(SilverButtonStyle())
                    }
                }
                .padding(.horizontal, 6)
                .liquidGlass(cornerRadius: 22)
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 4)
        }
        .onAppear {
            libraryService.refresh()
            restoreSavedQueue()
        }
        .onChange(of: libraryService.tracks) { _, _ in restoreSavedQueue() }
        .onChange(of: libraryStore.importedTracks) { _, _ in restoreSavedQueue() }
        .sheet(isPresented: $showPlayer) {
            PlayerView()
                .presentationDetents([.large])
                .presentationDragIndicator(.hidden)
        }
        .preferredColorScheme(.dark)
    }

    private func restoreSavedQueue() {
        guard playback.queue.isEmpty, !libraryStore.savedQueueIDs.isEmpty else { return }
        let availableTracks = libraryStore.importedTracks + libraryService.tracks
        let byID = Dictionary(uniqueKeysWithValues: availableTracks.map { ($0.id, $0) })
        let missingLibraryItems = libraryStore.savedQueueIDs.contains { id in
            id.hasPrefix("library-") && byID[id] == nil
        }
        if missingLibraryItems && !libraryService.hasAccess { return }
        let restored = libraryStore.savedQueueIDs.compactMap { byID[$0] }
        playback.restoreQueue(restored, currentTrackID: libraryStore.savedCurrentTrackID)
    }
}
