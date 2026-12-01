import SwiftUI

struct NowPlayingView: View {
    @EnvironmentObject var player: PlayerManager
    @EnvironmentObject var library: MusicLibrary
    @Environment(\.dismiss) private var dismiss

    @State private var showQueue = false
    @State private var lyricsMode = true

    // 控制区暖色配色
    private let trackColor = Color(red: 0.53, green: 0.33, blue: 0.26)
    private let fillColor = Color(red: 0.92, green: 0.66, blue: 0.52)
    private let warmText = Color(red: 0.86, green: 0.65, blue: 0.55)
    private let actionColor = Color(red: 0.78, green: 0.54, blue: 0.43)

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
                Color.black.opacity(0.10)

                VStack(spacing: 0) {
                    header
                        .frame(height: 58)
                        .padding(.horizontal, 22)

                    contentArea(in: geo.size)

                    controlsArea
                        .frame(height: 224)
                        .padding(.horizontal, 24)
                        .padding(.bottom, 10)
                }
            }
        }
        .ignoresSafeArea()
        .sheet(isPresented: $showQueue) {
            QueueView()
        }
    }

    // MARK: - 背景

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

    // MARK: - 顶部

    private var header: some View {
        HStack(spacing: 11) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
            }
            ArtworkView(data: song?.artworkData, size: 46, cornerRadius: 6)
            VStack(alignment: .leading, spacing: 2) {
                Text(song?.title ?? "未播放")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(song?.artist ?? "")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.72))
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            if let song {
                Button { library.toggleFavorite(song) } label: {
                    Image(systemName: library.isFavorite(song) ? "star.fill" : "star")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(Color.white.opacity(0.20))
                        .clipShape(Circle())
                }
                Menu {
                    Button {
                        dismiss()
                    } label: {
                        Label("前往艺人", systemImage: "mic.fill")
                    }
                    Button {
                        dismiss()
                    } label: {
                        Label("前往专辑", systemImage: "square.stack")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(Color.white.opacity(0.20))
                        .clipShape(Circle())
                }
            }
        }
    }

    // MARK: - 歌词 / 封面（明确尺寸，避免无限拉伸）

    private func contentArea(in size: CGSize) -> some View {
        ZStack {
            if lyricsMode {
                lyricsArea
            } else {
                artworkArea(side: min(size.width - 88, size.height * 0.46))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var lyricsArea: some View {
        Group {
            if lyricLines.isEmpty {
                VStack(spacing: 18) {
                    artworkArea(side: 180)
                    Text("暂无歌词")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.55))
                }
            } else {
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVStack(spacing: 22) {
                            ForEach(lyricLines.indices, id: \.self) { index in
                                Text(lyricLines[index].text)
                                    .font(.system(size: index == activeLine ? 28 : 21,
                                                  weight: index == activeLine ? .bold : .semibold))
                                    .foregroundStyle(.white.opacity(index == activeLine ? 1 : 0.38))
                                    .blur(radius: index == activeLine ? 0 : 0.6)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.horizontal, 28)
                                    .id(index)
                            }
                        }
                        .padding(.vertical, 160)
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
    }

    /// 封面使用固定边长，绝不使用 maxWidth/maxHeight = infinity 包裹可缩放图片
    private func artworkArea(side: CGFloat) -> some View {
        Group {
            if let image = backgroundImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: side, height: side)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .shadow(radius: 18)
            } else {
                ArtworkView(data: nil, size: side, cornerRadius: 14)
            }
        }
    }

    // MARK: - 控制区（固定高度 + Spacer 分配，避免元素错位）

    private var controlsArea: some View {
        VStack(spacing: 0) {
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
            .padding(.top, 7)

            Spacer(minLength: 10)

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

            Spacer(minLength: 10)

            HStack(spacing: 9) {
                Image(systemName: "speaker.fill").font(.system(size: 11))
                volumeBar.frame(height: 4)
                Image(systemName: "speaker.wave.3.fill").font(.system(size: 12))
            }
            .foregroundStyle(warmText)

            Spacer(minLength: 10)

            HStack(alignment: .center) {
                Button { lyricsMode.toggle() } label: {
                    lyricsGlyph.frame(width: 44, height: 36).contentShape(Rectangle())
                }
                Spacer()
                Button { } label: {
                    airplayGlyph.frame(width: 44, height: 36).contentShape(Rectangle())
                }
                Spacer()
                Button { showQueue = true } label: {
                    queueGlyph.frame(width: 44, height: 36).contentShape(Rectangle())
                }
            }
            .buttonStyle(.plain)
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
    }
}
