import SwiftUI

struct NowPlayingView: View {
    @EnvironmentObject var player: PlayerManager
    @EnvironmentObject var library: MusicLibrary
    @Environment(\.dismiss) private var dismiss

    @State private var showQueue = false
    @State private var lyricsMode = false
    @State private var appeared = false

    // 控制区暖色配色
    private let trackColor = Color(red: 0.53, green: 0.33, blue: 0.26)
    private let fillColor = Color(red: 0.92, green: 0.66, blue: 0.52)
    private let warmText = Color(red: 0.86, green: 0.65, blue: 0.55)
    private let actionColor = Color(red: 0.92, green: 0.68, blue: 0.54)

    private var song: Song? { player.currentSong }

    private var backgroundImage: UIImage? {
        if let data = song?.artworkData, let image = UIImage(data: data) { return image }
        if let url = Bundle.main.url(forResource: "cover1", withExtension: "png") ??
                     Bundle.main.url(forResource: "cover1", withExtension: "png", subdirectory: "DemoMusic"),
           let image = UIImage(contentsOfFile: url.path) {
            return image
        }
        return nil
    }

    private var lyricLines: [LyricLine] {
        LyricParser.parse(song?.lyrics, duration: player.duration)
    }

    private var activeLine: Int {
        LyricParser.index(at: player.progress, in: lyricLines)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                backgroundLayer
                Color.black.opacity(0.08)

                VStack(spacing: 0) {
                    if lyricsMode {
                        lyricsHeader
                            .transition(.opacity)
                        lyricsView
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .transition(.opacity)
                    } else {
                        dragHandle
                        coverView(side: coverSide(in: geo.size))
                            .padding(.top, coverTopPadding(in: geo.size))
                            .transition(
                                .asymmetric(
                                    insertion: .scale(scale: 0.92).combined(with: .opacity),
                                    removal: .scale(scale: 0.90).combined(with: .opacity)
                                )
                            )
                        Spacer(minLength: 12)
                    }

                    bottomPanel(showTitle: !lyricsMode)
                        .fixedSize(horizontal: false, vertical: true)
                        .layoutPriority(2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 24)
                .padding(.bottom, 6)
            }
        }
        .sheet(isPresented: $showQueue) {
            QueueView()
        }
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.86)) {
                appeared = true
            }
        }
    }

    // 背景单独忽略安全区，内容区正常避开状态栏与灵动岛
    private var backgroundLayer: some View {
        ZStack {
            if let image = backgroundImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .blur(radius: 90)
                    .scaleEffect(1.25)
                    .opacity(0.85)
            } else {
                Color(red: 0.42, green: 0.22, blue: 0.16)
            }
            LinearGradient(
                colors: [
                    Color(red: 0.52, green: 0.27, blue: 0.17).opacity(0.76),
                    Color(red: 0.31, green: 0.16, blue: 0.12).opacity(0.88),
                    Color.black.opacity(0.66)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.55), value: song?.id)
    }

    // MARK: - 顶部

    private var dragHandle: some View {
        Button { dismiss() } label: {
            Capsule()
                .fill(Color.white.opacity(0.62))
                .frame(width: 38, height: 5)
                .frame(height: 22)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var lyricsHeader: some View {
        HStack(spacing: 10) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 34)
            }

            ArtworkView(data: song?.artworkData, size: 38, cornerRadius: 5)

            VStack(alignment: .leading, spacing: 1) {
                Text(song?.title ?? "未播放")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(song?.artist ?? "")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.62))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let song {
                Button { library.toggleFavorite(song) } label: {
                    Image(systemName: library.isFavorite(song) ? "star.fill" : "star")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(Color.white.opacity(0.18))
                        .clipShape(Circle())
                }
                Button { showQueue = true } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(Color.white.opacity(0.18))
                        .clipShape(Circle())
                }
            }
        }
        .frame(height: 50)
        .padding(.top, 2)
    }

    // MARK: - 封面

    private func coverSide(in size: CGSize) -> CGFloat {
        min(min(size.width * 0.65, size.height * 0.34), 280)
    }

    private func coverTopPadding(in size: CGSize) -> CGFloat {
        max(34, min(64, size.height * 0.09))
    }

    private func coverView(side: CGFloat) -> some View {
        Group {
            if let image = backgroundImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: side, height: side)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(color: Color.black.opacity(0.35), radius: 18, x: 0, y: 10)
            } else {
                ArtworkView(data: nil, size: side, cornerRadius: 12)
                    .shadow(color: Color.black.opacity(0.35), radius: 18, x: 0, y: 10)
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .scaleEffect(appeared ? 1 : 0.94)
        .opacity(appeared ? 1 : 0)
        .contentShape(Rectangle())
        .onTapGesture { toggleLyrics() }
    }

    // MARK: - 歌词

    private var lyricsView: some View {
        Group {
            if lyricLines.isEmpty {
                VStack(spacing: 14) {
                    Text("暂无歌词")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.72))
                    Text("轻点左下角图标返回封面")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.42))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVStack(spacing: 26) {
                            ForEach(lyricLines.indices, id: \.self) { index in
                                Text(lyricLines[index].text)
                                    .font(.system(size: index == activeLine ? 28 : 20,
                                                  weight: index == activeLine ? .bold : .semibold))
                                    .foregroundStyle(.white.opacity(index == activeLine ? 1 : 0.36))
                                    .blur(radius: index == activeLine ? 0 : 0.8)
                                    .scaleEffect(index == activeLine ? 1 : 0.97, anchor: .leading)
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 8)
                                    .id(index)
                                    .animation(.easeInOut(duration: 0.28), value: activeLine)
                            }
                        }
                        .padding(.vertical, 150)
                    }
                    .mask(
                        LinearGradient(
                            colors: [Color.clear, Color.white.opacity(0.35), Color.white, Color.white, Color.clear],
                            startPoint: .top, endPoint: .bottom
                        )
                    )
                    .onAppear {
                        withAnimation { proxy.scrollTo(activeLine, anchor: .center) }
                    }
                    .onChange(of: activeLine) { new in
                        withAnimation(.easeInOut(duration: 0.42)) {
                            proxy.scrollTo(new, anchor: .center)
                        }
                    }
                }
            }
        }
        .padding(.top, 8)
    }

    // MARK: - 底部信息 / 进度 / 控制

    private func bottomPanel(showTitle: Bool) -> some View {
        VStack(spacing: 0) {
            if showTitle {
                titleRow
                    .frame(minHeight: 46, alignment: .leading)
                    .padding(.bottom, 30)
                    .transition(.opacity)
            }

            progressBar
                .frame(height: 6)

            HStack {
                Text(formatTime(player.progress))
                Spacer()
                Text("-" + formatTime(max(0, player.duration - player.progress)))
            }
            .font(.system(size: 12, weight: .semibold))
            .monospacedDigit()
            .foregroundStyle(warmText)
            .padding(.top, 8)

            HStack(alignment: .center, spacing: 44) {
                Button { player.previous() } label: {
                    Image(systemName: "backward.fill").font(.system(size: 27))
                }
                Button { player.toggle() } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 40))
                        .frame(width: 64)
                }
                Button { player.next() } label: {
                    Image(systemName: "forward.fill").font(.system(size: 27))
                }
            }
            .foregroundStyle(.white)
            .buttonStyle(.plain)
            .frame(maxWidth: 260)
            .padding(.top, 40)

            HStack(spacing: 9) {
                Image(systemName: "speaker.fill").font(.system(size: 11))
                volumeBar.frame(height: 4)
                Image(systemName: "speaker.wave.3.fill").font(.system(size: 12))
            }
            .foregroundStyle(warmText)
            .padding(.top, 52)

            HStack(alignment: .center) {
                Button { toggleLyrics() } label: {
                    Image(systemName: "text.bubble.fill")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(actionColor)
                        .frame(width: 44, height: 36)
                        .contentShape(Rectangle())
                }
                Spacer()
                Button { } label: {
                    Image(systemName: "airplayaudio")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(actionColor)
                        .frame(width: 44, height: 36)
                        .contentShape(Rectangle())
                }
                Spacer()
                Button { showQueue = true } label: {
                    Image(systemName: "list.bullet")
                        .font(.system(size: 25, weight: .bold))
                        .foregroundStyle(actionColor)
                        .frame(width: 44, height: 36)
                        .contentShape(Rectangle())
                }
            }
            .buttonStyle(.plain)
            .frame(maxWidth: 260)
            .padding(.top, 24)
        }
        .padding(.bottom, 10)
    }

    private var titleRow: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(song?.title ?? "未播放")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(song?.artist ?? "")
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.66))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let song {
                Button { library.toggleFavorite(song) } label: {
                    Image(systemName: library.isFavorite(song) ? "star.fill" : "star")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .background(Color.white.opacity(0.20))
                        .clipShape(Circle())
                }
                Button { toggleLyrics() } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .background(Color.white.opacity(0.20))
                        .clipShape(Circle())
                }
            }
        }
    }

    private func toggleLyrics() {
        withAnimation(.spring(response: 0.55, dampingFraction: 0.86)) {
            lyricsMode.toggle()
        }
    }

    // MARK: - 进度条与音量条

    private var progressBar: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let ratio = player.duration > 0 ? CGFloat(min(max(player.progress / player.duration, 0), 1)) : 0
            ZStack(alignment: .leading) {
                Capsule().fill(trackColor)
                Capsule()
                    .fill(fillColor)
                    .frame(width: width * ratio)
                    .animation(.linear(duration: 0.2), value: player.progress)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let r = min(max(value.location.x / width, 0), 1)
                        player.seek(to: Double(r) * player.duration)
                    }
            )
        }
        .frame(height: 6)
    }

    private var volumeBar: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let ratio = CGFloat(player.volume)
            ZStack(alignment: .leading) {
                Capsule().fill(trackColor)
                Capsule().fill(fillColor.opacity(0.72)).frame(width: width * ratio)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        player.volume = Float(min(max(value.location.x / width, 0), 1))
                    }
            )
        }
        .frame(height: 4)
    }
}
