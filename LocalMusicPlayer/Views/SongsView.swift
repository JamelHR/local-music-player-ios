import SwiftUI

struct SongsView: View {
    let category: LibraryCategory
    @EnvironmentObject var library: MusicLibrary
    @EnvironmentObject var player: PlayerManager
    @State private var query = ""
    @State private var songToDelete: Song?

    private var baseSongs: [Song] {
        switch category {
        case .songs: return library.songs
        case .albums: return library.songs.sorted { $0.album.localizedStandardCompare($1.album) == .orderedAscending }
        case .artists: return library.songs.sorted { $0.artist.localizedStandardCompare($1.artist) == .orderedAscending }
        case .playlists: return library.favoriteSongs
        case .compilations: return library.songs.filter { $0.album.lowercased().contains("mix") || $0.album.lowercased().contains("合集") }
        case .downloaded: return library.songs
        }
    }

    private var filtered: [Song] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return baseSongs }
        return baseSongs.filter {
            $0.title.localizedCaseInsensitiveContains(q)
                || $0.artist.localizedCaseInsensitiveContains(q)
                || $0.album.localizedCaseInsensitiveContains(q)
        }
    }

    private var sorted: [Song] {
        filtered.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    /// 播放列表/专辑/合辑/艺人按歌手分组；歌曲按标题首字母分组。
    private var groupByArtist: Bool {
        switch category {
        case .artists, .albums, .playlists, .compilations: return true
        case .songs, .downloaded: return false
        }
    }

    private func sectionKey(_ song: Song) -> String {
        if groupByArtist {
            let name = song.artist.trimmingCharacters(in: .whitespaces)
            return name.isEmpty ? "未知艺人" : name
        }
        let c = song.title.prefix(1).uppercased()
        let first = c.unicodeScalars.first?.value ?? 0
        return c.count == 1 && first >= 65 && first <= 90 ? c : "#"
    }

    private var grouped: [(key: String, songs: [Song])] {
        if groupByArtist {
            let keys = Array(Set(sorted.map(sectionKey))).sorted {
                $0.localizedStandardCompare($1) == .orderedAscending
            }
            return keys.map { key in (key, sorted.filter { sectionKey($0) == key }) }
        }
        let keys = Array(Set(sorted.map(sectionKey))).sorted {
            if $0 == "#" { return false }
            if $1 == "#" { return true }
            return $0 < $1
        }
        return keys.map { key in (key, sorted.filter { sectionKey($0) == key }) }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button {
                    player.play(sorted)
                } label: {
                    HStack { Image(systemName: "play.fill"); Text("播放") }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(Color(.systemGray5))
                        .foregroundStyle(.red)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                Button {
                    player.setShuffle(true)
                    player.play(sorted)
                } label: {
                    HStack { Image(systemName: "shuffle"); Text("随机播放") }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(Color(.systemGray5))
                        .foregroundStyle(.red)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)

            if sorted.isEmpty {
                Spacer()
                VStack(spacing: 10) {
                    Image(systemName: "music.note.list").font(.system(size: 40)).foregroundStyle(.secondary)
                    Text("这里还没有歌曲").foregroundStyle(.secondary)
                }
                Spacer()
            } else {
                ScrollViewReader { proxy in
                    ZStack(alignment: .trailing) {
                        ScrollView(.vertical, showsIndicators: false) {
                            LazyVStack(spacing: 0) {
                                ForEach(grouped, id: \.key) { group in
                                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                                        Text(group.key)
                                            .font(groupByArtist ? .title3.bold() : .footnote.weight(.bold))
                                            .foregroundStyle(groupByArtist ? Color.primary : Color.red)
                                        if groupByArtist {
                                            Text("\(group.songs.count) 首")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                    }
                                    .padding(.horizontal, 22)
                                    .padding(.top, groupByArtist ? 14 : 4)
                                    .padding(.bottom, 4)
                                    .id("section-\(group.key)")

                                    ForEach(group.songs) { song in
                                        songRow(song)
                                        Divider().padding(.leading, 82)
                                    }
                                }
                            }
                            .padding(.bottom, 12)
                        }

                        if !groupByArtist {
                            VStack(spacing: 0) {
                                ForEach(["#", "A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M",
                                         "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z"], id: \.self) { letter in
                                    Button {
                                        if grouped.contains(where: { $0.key == letter }) {
                                            withAnimation { proxy.scrollTo("section-\(letter)", anchor: .top) }
                                        }
                                    } label: {
                                        Text(letter)
                                            .font(.system(size: 9, weight: .bold))
                                            .foregroundStyle(.red)
                                            .frame(width: 16, height: 15)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.trailing, 2)
                        }
                    }
                }
            }
        }
        .navigationTitle(category.title)
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $query, prompt: "在歌曲中查找")
        .alert("删除歌曲", isPresented: Binding(
            get: { songToDelete != nil },
            set: { if !$0 { songToDelete = nil } }
        )) {
            Button("取消", role: .cancel) { songToDelete = nil }
            Button("删除", role: .destructive) {
                if let song = songToDelete { library.delete(song) }
                songToDelete = nil
            }
        } message: {
            Text("确定要从资料库中删除「\(songToDelete?.title ?? "")」吗？此操作会删除本地音乐文件，无法恢复。")
        }
    }

    @ViewBuilder
    private func songRow(_ song: Song) -> some View {
        HStack(spacing: 12) {
            ArtworkView(data: song.artworkData, size: 52, cornerRadius: 5)

            VStack(alignment: .leading, spacing: 3) {
                Text(song.title).font(.body).lineLimit(1)
                Text(song.artist).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
            }

            Spacer(minLength: 4)

            Image(systemName: "arrow.down.circle.fill")
                .foregroundStyle(Color(.systemGray3))
                .font(.system(size: 17))

            Menu {
                Button { player.playSong(song, from: library.songs) } label: {
                    Label("播放", systemImage: "play.fill")
                }
                Button { player.enqueue([song]) } label: {
                    Label("加入播放队列", systemImage: "text.badge.plus")
                }
                Button { library.toggleFavorite(song) } label: {
                    Label(library.isFavorite(song) ? "取消收藏" : "收藏", systemImage: library.isFavorite(song) ? "star.slash" : "star")
                }
                Divider()
                Button(role: .destructive) {
                    songToDelete = song
                } label: {
                    Label("删除", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 32)
                    .contentShape(Rectangle())
            }
        }
        .contentShape(Rectangle())
        .padding(.horizontal, 18)
        .padding(.vertical, 7)
        .onTapGesture { player.playSong(song, from: library.songs) }
    }
}
