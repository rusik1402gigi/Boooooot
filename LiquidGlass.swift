import SwiftUI
import UIKit

extension Color {
    static let graphite = Color(red: 16 / 255, green: 17 / 255, blue: 18 / 255)
    static let graphiteElevated = Color(red: 25 / 255, green: 27 / 255, blue: 30 / 255)
    static let silver = Color(red: 200 / 255, green: 205 / 255, blue: 210 / 255)
    static let silverText = Color(red: 240 / 255, green: 240 / 255, blue: 240 / 255)
    static let mutedSilver = Color(red: 146 / 255, green: 150 / 255, blue: 156 / 255)
}

extension View {
    @ViewBuilder
    func liquidGlass(cornerRadius: CGFloat = 24) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        } else {
            self
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(Color.white.opacity(0.13), lineWidth: 0.8)
                }
        }
    }
}

struct SilverButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .opacity(configuration.isPressed ? 0.78 : 1)
            .animation(.spring(response: 0.24, dampingFraction: 0.68), value: configuration.isPressed)
    }
}

struct TrackArtwork: View {
    let track: Track?
    var cornerRadius: CGFloat = 22

    var body: some View {
        Group {
            if let data = track?.artworkData, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    LinearGradient(
                        colors: [Color.graphiteElevated, Color(red: 0.30, green: 0.32, blue: 0.34), Color.graphite],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Circle()
                        .stroke(Color.white.opacity(0.15), lineWidth: 1)
                        .padding(18)
                    Image(systemName: "waveform")
                        .font(.system(size: 38, weight: .light))
                        .foregroundStyle(Color.silver)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(Color.white.opacity(0.13), lineWidth: 0.8)
        }
    }
}

struct SectionHeading: View {
    let title: String
    var trailing: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 21, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.silverText)
            Spacer()
            if let trailing {
                Text(trailing.uppercased())
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .tracking(1.3)
                    .foregroundStyle(Color.mutedSilver)
            }
        }
    }
}

struct TrackRow: View {
    let track: Track
    var tracks: [Track]? = nil
    var subtitle: String? = nil
    @EnvironmentObject private var playback: PlaybackManager
    @EnvironmentObject private var store: LibraryStore

    var body: some View {
        HStack(spacing: 13) {
            TrackArtwork(track: track, cornerRadius: 12)
                .frame(width: 52, height: 52)
            Button {
                playback.play(tracks ?? [track], startingAt: track)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(track.title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Color.silverText)
                        .lineLimit(1)
                    Text(subtitle ?? "\(track.artist) · \(track.album)")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.mutedSilver)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Button {
                store.toggleFavorite(track)
            } label: {
                Image(systemName: store.isFavorite(track) ? "heart.fill" : "heart")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(store.isFavorite(track) ? Color.silverText : Color.mutedSilver)
                    .frame(width: 34, height: 40)
            }
            .buttonStyle(SilverButtonStyle())
            Menu {
                Button("Воспроизвести следующим", systemImage: "text.line.first.and.arrowtriangle.forward") {
                    playback.playNext(track)
                }
                Button("Добавить в очередь", systemImage: "text.badge.plus") {
                    playback.appendToQueue(track)
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.mutedSilver)
                    .frame(width: 30, height: 40)
            }
        }
        .padding(.vertical, 5)
    }
}

struct MiniPlayer: View {
    @EnvironmentObject private var playback: PlaybackManager
    var openPlayer: () -> Void

    var body: some View {
        if let track = playback.currentTrack {
            HStack(spacing: 11) {
                Button(action: openPlayer) {
                    HStack(spacing: 11) {
                        TrackArtwork(track: track, cornerRadius: 10)
                            .frame(width: 42, height: 42)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(track.title)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.silverText)
                                .lineLimit(1)
                            Text(track.artist)
                                .font(.system(size: 11))
                                .foregroundStyle(Color.mutedSilver)
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Button { playback.togglePlayback() } label: {
                    Image(systemName: playback.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(Color.silverText)
                        .frame(width: 36, height: 42)
                }
                .buttonStyle(SilverButtonStyle())
                Button { playback.next() } label: {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.mutedSilver)
                        .frame(width: 30, height: 42)
                }
                .buttonStyle(SilverButtonStyle())
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .liquidGlass(cornerRadius: 18)
            .overlay(alignment: .bottomLeading) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(Color.silver.opacity(0.85))
                        .frame(width: proxy.size.width * progress, height: 2)
                        .animation(.linear(duration: 0.25), value: progress)
                }
                .frame(height: 2)
                .padding(.horizontal, 12)
            }
        }
    }

    private var progress: CGFloat {
        guard playback.duration > 0 else { return 0 }
        return CGFloat(min(1, max(0, playback.currentTime / playback.duration)))
    }
}
