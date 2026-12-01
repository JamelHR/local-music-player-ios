import SwiftUI

enum LibraryCategory: Hashable {
    case songs, albums, artists, playlists, compilations, downloaded

    var title: String {
        switch self {
        case .songs: return "歌曲"
        case .albums: return "专辑"
        case .artists: return "艺人"
        case .playlists: return "播放列表"
        case .compilations: return "合辑"
        case .downloaded: return "已下载"
        }
    }

    var icon: String {
        switch self {
        case .songs: return "music.note"
        case .albums: return "square.stack"
        case .artists: return "mic.fill"
        case .playlists: return "text.lines.fill"
        case .compilations: return "rectangle.stack.person.crop"
        case .downloaded: return "arrow.down.circle"
        }
    }
}

func formatTime(_ seconds: TimeInterval) -> String {
    guard seconds.isFinite, seconds >= 0 else { return "0:00" }
    let total = Int(seconds)
    return String(format: "%d:%02d", total / 60, total % 60)
}

struct ArtworkView: View {
    let data: Data?
    let size: CGFloat
    var cornerRadius: CGFloat = 6

    var body: some View {
        Group {
            if let data, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    LinearGradient(
                        colors: [Color(red: 0.32, green: 0.18, blue: 0.24),
                                 Color(red: 0.12, green: 0.34, blue: 0.32)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                    Image(systemName: "music.note")
                        .font(.system(size: size * 0.34, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.82))
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
    }
}

struct MiniPlayer: View {
    @EnvironmentObject var player: PlayerManager
    let onOpen: () -> Void

    var body: some View {
        Group {
            if let song = player.currentSong {
                HStack(spacing: 10) {
                    ArtworkView(data: song.artworkData, size: 40, cornerRadius: 5)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(song.title).font(.subheadline.weight(.semibold)).lineLimit(1)
                        Text(song.artist).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    Button { player.toggle() } label: {
                        Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                            .font(.title3)
                            .frame(width: 34, height: 34)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Button { player.next() } label: {
                        Image(systemName: "forward.fill")
                            .font(.title3)
                            .frame(width: 34, height: 34)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(.ultraThinMaterial)
                .overlay(alignment: .top) {
                    Rectangle().fill(Color.secondary.opacity(0.25)).frame(height: 0.5)
                }
                .contentShape(Rectangle())
                .onTapGesture(perform: onOpen)
            }
        }
    }
}
