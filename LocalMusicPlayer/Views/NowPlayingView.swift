import SwiftUI

struct NowPlayingView: View {
    @EnvironmentObject var player: PlayerManager
    @EnvironmentObject var library: MusicLibrary
    @Environment(\.dismiss) private var dismiss

    @State private var showQueue = false
    @State private var lyricsMode = false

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
        ZStack {
            backgroundLayer
            Color.black.opacity(0.08)

            GeometryReader { geo in
                VStack(spacing: 0) {
                    dragHandle

                    Group {
                        if lyricsMode {
                            lyricsArea
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else {
                            VStack(spacing: 0) {
                                coverArea(side: coverSide(in: geo.size))
                                    .padding(.top, 70)
                                Spacer(minLength: 0)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }

                    controlsArea
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 26)
            }
        }
        .sheet(isPresented: $showQueue) {
            QueueView()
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
        .animation(.easeInOut(duration: 0.6), value: song?.id)
    }

    private var dragHandle: some View {
        Button { dismiss() } label: {
            Capsule()
                .fill(Color.white.opacity(0.62))
                .frame(width: 38, height: 5)
                .frame(height: 16)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.top, 2)
    }

    private func coverSide(in size: CGSize) -> CGFloat {
        min(min(size.width * 0.65, size.height * 0.30), 280)
    }

    // MARK: - 封面（严格正方形，按屏宽自适应，绝不拉伸变形）

    private func coverArea(side: CGFloat) -> some View {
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
    }

    // MARK: - 歌词模式

    private var lyricsArea: some View {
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
            } else {
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVStack(spacing: 24) {
                            ForEach(lyricLines.indices, id: \.self) { index in
                                Text(lyricLines[index].text)
                                    .font(.system(size: index == activeLine ? 27 : 20,
                                                  weight: index == activeLine ? .bold : .semibold))
                                    .foregroundStyle(.white.opacity(index == activeLine ? 1 : 0.38))
                                    .blur(radius: index == activeLine ? 0 : 0.6)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.horizontal, 18)
                                    .id(index)
                            }
                        }
                        .padding(.vertical, 150)
                    }
                    .mask(
                        LinearGradient(
                            colors: [Color.clear, Color.white.opacity(0.45), Color.white, Color.white, Color.clear],
                            startPoint: .top, endPoint: .bottom
                        )
                    )
                    .onAppear {
                        withAnimation { proxy.scrollTo(activeLine, anchor: .center) }
                    }
                    .onChange(of: activeLine) { new in
                        withAnimation(.easeInOut(duration: 0.4)) { proxy.scrollTo(new, anchor: .center) }
                    }
                }
            }
        }
        .padding(.top, 36)
    }

    // MARK: - 底部信息 / 进度 / 控制

    private var controlsArea: some View {
        VStack(spacing: 0) {
            titleRow

            progressBar
                .frame(height: 6)
                .padding(.top, 30)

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
            .padding(.top, 34)

            HStack(spacing: 9) {
                Image(systemName: "speaker.fill").font(.system(size: 11))
                volumeBar.frame(height: 4)
                Image(systemName: "speaker.wave.3.fill").font(.system(size: 12))
            }
            .foregroundStyle(warmText)
            .padding(.top, 52)

            HStack(alignment: .center) {
                Button { lyricsMode.toggle() } label: {
                    lyricsGlyph
                }
                .frame(width: 60, height: 44)
                Spacer()
                Button { } label: {
                    airplayGlyph
                }
                .frame(width: 60, height: 44)
                Spacer()
                Button { showQueue = true } label: {
                    queueGlyph
                }
                .frame(width: 60, height: 44)
            }
            .buttonStyle(.plain)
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
                Menu {
                    Button {
                        lyricsMode.toggle()
                    } label: {
                        Label(lyricsMode ? "显示封面" : "显示歌词", systemImage: "text.bubble")
                    }
                } label: {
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

    // MARK: - 底部一体化实心图标（颜色即图标本体）

    private var lyricsGlyph: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 7)
                .fill(actionColor)
                .frame(width: 29, height: 23)
            Path { p in
                p.move(to: CGPoint(x: 5, y: 21))
                p.addLine(to: CGPoint(x: 2, y: 28))
                p.addLine(to: CGPoint(x: 13, y: 21))
                p.closeSubpath()
            }
            .fill(actionColor)
            HStack(spacing: 3) {
                Circle().fill(trackColor).frame(width: 3.5, height: 3.5)
                Circle().fill(trackColor).frame(width: 3.5, height: 3.5)
            }
            .offset(x: 9, y: -13)
        }
        .frame(width: 34, height: 32)
    }

    private var airplayGlyph: some View {
        ZStack {
            Path { p in
                p.move(to: CGPoint(x: 8, y: 26))
                p.addLine(to: CGPoint(x: 26, y: 26))
                p.addLine(to: CGPoint(x: 17, y: 16))
                p.closeSubpath()
            }
            .fill(actionColor)
            ForEach(0..<3) { i in
                Path { p in
                    p.addArc(
                        center: CGPoint(x: 17, y: 18),
                        radius: CGFloat(5 + i * 4),
                        startAngle: .degrees(205),
                        endAngle: .degrees(335),
                        clockwise: false
                    )
                }
                .stroke(actionColor, lineWidth: 2.6)
            }
        }
        .frame(width: 34, height: 32)
    }

    private var queueGlyph: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7)
                .fill(actionColor)
                .frame(width: 29, height: 26)
            VStack(alignment: .leading, spacing: 4) {
                ForEach(0..<3) { _ in
                    HStack(spacing: 4) {
                        Circle().fill(trackColor).frame(width: 3, height: 3)
                        RoundedRectangle(cornerRadius: 1)
                            .fill(trackColor)
                            .frame(width: 13, height: 2)
                    }
                }
            }
        }
        .frame(width: 34, height: 32)
    }

    // MARK: - 进度条与音量条

    private var progressBar: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let ratio = player.duration > 0 ? CGFloat(min(max(player.progress / player.duration, 0), 1)) : 0
            ZStack(alignment: .leading) {
                Capsule().fill(trackColor)
                Capsule().fill(fillColor).frame(width: width * ratio)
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
