import Foundation
import AVFoundation
import SwiftUI
import UIKit
import MediaPlayer

enum RepeatMode: String, CaseIterable {
    case off, all, one

    var icon: String {
        switch self {
        case .off: return "repeat"
        case .all: return "repeat"
        case .one: return "repeat.1"
        }
    }
}

/// 基于 AVPlayer 的本地播放引擎。支持 MP3 / AAC / M4A / WAV / AIFF / ALAC / FLAC / CAF 等。
@MainActor
final class PlayerManager: ObservableObject {
    static let shared = PlayerManager()

    @Published var queue: [Song] = []
    @Published var currentIndex = 0
    @Published var isPlaying = false
    @Published var progress: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var volume: Float = 0.75 {
        didSet { player.volume = volume }
    }
    @Published var shuffle = false
    @Published var repeatMode: RepeatMode = .off

    var currentSong: Song? {
        guard queue.indices.contains(currentIndex) else { return nil }
        return queue[currentIndex]
    }

    var upcoming: [Song] {
        guard queue.indices.contains(currentIndex) else { return queue }
        return Array(queue[(currentIndex + 1)...])
    }

    private let player = AVPlayer()
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?

    init() {
        configureAudioSession()
        setupObservers()
        player.volume = volume
    }

    private func configureAudioSession() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [])
        try? AVAudioSession.sharedInstance().setActive(true)
        UIApplication.shared.beginReceivingRemoteControlEvents()
        setupRemoteCommands()
    }

    // MARK: - 灵动岛 / 控制中心 / 锁屏 媒体信息

    private func setupRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.isEnabled = true
        center.pauseCommand.isEnabled = true
        center.togglePlayPauseCommand.isEnabled = true
        center.nextTrackCommand.isEnabled = true
        center.previousTrackCommand.isEnabled = true
        center.changePlaybackPositionCommand.isEnabled = true

        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.toggle() }
            return .success
        }
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let event = event as? MPChangePlaybackPositionCommandEvent else {
                return .commandFailed
            }
            Task { @MainActor in self?.seek(to: event.positionTime) }
            return .success
        }
        center.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                guard let self, !self.isPlaying else { return }
                self.toggle()
            }
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                guard let self, self.isPlaying else { return }
                self.pause()
            }
            return .success
        }
        center.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.next() }
            return .success
        }
        center.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.previous() }
            return .success
        }
    }

    /// 仅更新播放速率与进度，避免每次都重建封面。
    private func refreshPlaybackRateAndTime() {
        guard var info = MPNowPlayingInfoCenter.default().nowPlayingInfo else { return }
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = progress
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        MPNowPlayingInfoCenter.default().playbackState = isPlaying ? .playing : .paused
    }

    /// 把当前歌曲信息推送到系统媒体中心，灵动岛/控制中心/锁屏即可显示播放信息。
    private func updateNowPlayingInfo() {
        guard let song = currentSong else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: song.title,
            MPMediaItemPropertyArtist: song.artist,
            MPMediaItemPropertyAlbumTitle: song.album,
            MPMediaItemPropertyPlaybackDuration: max(duration, song.duration),
            MPNowPlayingInfoPropertyElapsedPlaybackTime: progress,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
            MPNowPlayingInfoPropertyDefaultPlaybackRate: 1.0,
            MPNowPlayingInfoPropertyMediaType: MPNowPlayingInfoMediaType.audio.rawValue,
            MPNowPlayingInfoPropertyIsLiveStream: false
        ]
        if let data = song.artworkData, let image = UIImage(data: data) {
            let artwork = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
            info[MPMediaItemPropertyArtwork] = artwork
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        MPNowPlayingInfoCenter.default().playbackState = isPlaying ? .playing : .paused
    }

    private func setupObservers() {
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(value: 1, timescale: 10),
            queue: .main
        ) { [weak self] time in
            guard let self else { return }
            self.progress = time.seconds
            if let d = self.player.currentItem?.duration.seconds, d.isFinite, d > 0 {
                self.duration = d
            }
            self.refreshPlaybackRateAndTime()
        }

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in self.advanceAfterEnd() }
        }
    }

    /// 从指定列表开始播放。
    func play(_ songs: [Song], at index: Int = 0) {
        guard !songs.isEmpty else { return }
        queue = shuffle ? songs.shuffled() : songs
        let safe = max(0, min(index, queue.count - 1))
        currentIndex = safe
        loadCurrentAndPlay()
    }

    /// 仅把歌曲加入播放队列而不立即播放。
    func enqueue(_ songs: [Song]) {
        queue.append(contentsOf: songs)
    }

    func playSong(_ song: Song, from library: [Song]) {
        if let idx = queue.firstIndex(where: { $0.id == song.id }), queue.indices.contains(idx) {
            currentIndex = idx
            loadCurrentAndPlay()
        } else {
            play(library, at: max(0, library.firstIndex(where: { $0.id == song.id }) ?? 0))
        }
    }

    func toggle() {
        if isPlaying {
            player.pause()
            isPlaying = false
        } else {
            if player.currentItem == nil, let song = currentSong {
                load(item: song)
            }
            player.play()
            isPlaying = true
        }
        updateNowPlayingInfo()
    }

    func pause() {
        player.pause()
        isPlaying = false
        updateNowPlayingInfo()
    }

    func next() { move(to: currentIndex + 1, wrap: true) }

    func previous() {
        if progress > 3 {
            seek(to: 0)
            return
        }
        move(to: currentIndex - 1, wrap: true)
    }

    func seek(to seconds: TimeInterval) {
        let target = max(0, min(seconds, duration))
        player.seek(to: CMTime(seconds: target, preferredTimescale: 600))
        progress = target
        refreshPlaybackRateAndTime()
    }

    func setShuffle(_ on: Bool) {
        shuffle = on
        guard let current = currentSong else { return }
        var rest = queue.filter { $0.id != current.id }
        if on { rest.shuffle() }
        queue = [current] + rest
        currentIndex = 0
    }

    func cycleRepeat() {
        let all = RepeatMode.allCases
        let idx = all.firstIndex(of: repeatMode) ?? 0
        repeatMode = all[(idx + 1) % all.count]
    }

    // MARK: - 内部

    private func loadCurrentAndPlay() {
        guard let song = currentSong else { return }
        load(item: song)
        player.play()
        isPlaying = true
        updateNowPlayingInfo()
    }

    private func load(item song: Song) {
        let item = AVPlayerItem(url: song.url)
        player.replaceCurrentItem(with: item)
        progress = 0
        duration = song.duration > 0 ? song.duration : 0
        updateNowPlayingInfo()
    }

    private func move(to index: Int, wrap: Bool) {
        guard !queue.isEmpty else { return }
        var target = index
        if target >= queue.count {
            if wrap { target = 0 } else { return }
        }
        if target < 0 { target = queue.count - 1 }
        currentIndex = target
        loadCurrentAndPlay()
    }

    private func advanceAfterEnd() {
        switch repeatMode {
        case .one:
            seek(to: 0)
            player.play()
            isPlaying = true
        case .all:
            move(to: currentIndex + 1, wrap: true)
        case .off:
            if currentIndex + 1 < queue.count {
                move(to: currentIndex + 1, wrap: false)
            } else {
                player.pause()
                isPlaying = false
                progress = duration
                updateNowPlayingInfo()
            }
        }
    }

    deinit {
        if let timeObserver { player.removeTimeObserver(timeObserver) }
        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
    }
}
