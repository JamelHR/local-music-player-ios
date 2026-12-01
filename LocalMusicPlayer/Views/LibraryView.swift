import SwiftUI

struct LibraryView: View {
    @EnvironmentObject var library: MusicLibrary
    @EnvironmentObject var player: PlayerManager
    @Binding var showNowPlaying: Bool
    @Binding var showImport: Bool

    private let categories: [LibraryCategory] = [
        .artists, .songs
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(categories, id: \.self) { category in
                    NavigationLink(value: category) {
                        HStack(spacing: 16) {
                            Image(systemName: category.icon)
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(.red)
                                .frame(width: 30, alignment: .leading)
                            Text(category.title)
                                .font(.title3)
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 13)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Divider().padding(.leading, 46)
                }

                HStack {
                    Text("最近添加")
                        .font(.title2.bold())
                    Spacer()
                }
                .padding(.top, 28)
                .padding(.bottom, 14)

                if library.recent.isEmpty {
                    Text("导入音乐后会显示在这里")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 120)
                } else {
                    LazyVGrid(
                        columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)],
                        spacing: 22
                    ) {
                        ForEach(Array(library.recent.prefix(6))) { song in
                            Button {
                                player.play(library.songs, at: max(0, library.songs.firstIndex(where: { $0.id == song.id }) ?? 0))
                                showNowPlaying = true
                            } label: {
                                VStack(alignment: .leading, spacing: 7) {
                                    ArtworkView(data: song.artworkData, size: 150, cornerRadius: 9)
                                        .frame(maxWidth: .infinity)
                                        .aspectRatio(1, contentMode: .fit)
                                    Text(song.title)
                                        .font(.subheadline.weight(.medium))
                                        .lineLimit(1)
                                    Text(song.artist)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .navigationTitle("资料库")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showImport = true } label: {
                    Image(systemName: "square.and.arrow.down")
                        .font(.system(size: 19, weight: .semibold))
                }
            }
        }
        .task {
            if library.songs.isEmpty { await library.loadAll() }
        }
    }
}
