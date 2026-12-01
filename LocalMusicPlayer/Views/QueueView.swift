import SwiftUI

struct QueueView: View {
    @EnvironmentObject var player: PlayerManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 18) {
                    Button { player.setShuffle(!player.shuffle) } label: {
                        Image(systemName: "shuffle")
                            .font(.title3)
                            .foregroundStyle(player.shuffle ? Color.red : Color.secondary)
                            .frame(width: 38, height: 34)
                            .background(Color(.systemGray5))
                            .clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                    Button { player.cycleRepeat() } label: {
                        Image(systemName: player.repeatMode.icon)
                            .font(.title3)
                            .foregroundStyle(player.repeatMode == .off ? Color.secondary : Color.red)
                            .frame(width: 38, height: 34)
                            .background(Color(.systemGray5))
                            .clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                    Spacer()
                    Text("循环模式：\(repeatName)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)

                List {
                    if let current = player.currentSong {
                        Section("正在播放") {
                            queueRow(current, highlighted: true)
                        }
                    }
                    Section("接下来") {
                        if player.upcoming.isEmpty {
                            Text("队列中没有其他歌曲").foregroundStyle(.secondary)
                        } else {
                            ForEach(player.upcoming) { song in
                                queueRow(song, highlighted: false)
                            }
                        }
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle("待播放清单")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var repeatName: String {
        switch player.repeatMode {
        case .off: return "关闭"
        case .all: return "列表循环"
        case .one: return "单曲循环"
        }
    }

    @ViewBuilder
    private func queueRow(_ song: Song, highlighted: Bool) -> some View {
        HStack(spacing: 12) {
            ArtworkView(data: song.artworkData, size: 44, cornerRadius: 5)
            VStack(alignment: .leading, spacing: 3) {
                Text(song.title)
                    .font(.subheadline.weight(highlighted ? .bold : .regular))
                    .foregroundStyle(highlighted ? Color.red : Color.primary)
                    .lineLimit(1)
                Text(song.artist).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            if highlighted {
                Image(systemName: "waveform")
                    .foregroundStyle(.red)
                    .font(.caption)
            }
        }
        .padding(.vertical, 3)
    }
}
