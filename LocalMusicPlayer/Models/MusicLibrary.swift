import Foundation
import UIKit

@MainActor
final class MusicLibrary: ObservableObject {
    static let shared = MusicLibrary()

    @Published var songs: [Song] = []
    @Published var isScanning = false
    @Published var favorites: Set<UUID> = []
    @Published var lastImportMessage: String?

    private let fileManager = FileManager.default
    private let defaults = UserDefaults.standard

    /// App 自己的音乐文件夹：Documents/我的音乐。不读取 Apple Music 资料库。
    var musicDirectory: URL {
        let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("我的音乐", isDirectory: true)
    }

    private let audioExtensions: Set<String> = [
        "mp3", "m4a", "m4b", "aac", "wav", "aiff", "aif", "aifc",
        "alac", "flac", "caf", "ogg", "oga", "wma", "ape", "mp2",
        "mp1", "au", "snd", "amr", "mid", "midi"
    ]

    init() {
        prepareDirectory()
        if let saved = defaults.stringArray(forKey: "lmp.favorites") {
            favorites = Set(saved.compactMap { UUID(uuidString: $0) })
        }
        Task { await loadAll() }
    }

    private func prepareDirectory() {
        if !fileManager.fileExists(atPath: musicDirectory.path) {
            try? fileManager.createDirectory(at: musicDirectory, withIntermediateDirectories: true)
        }
    }

    /// 首次启动时把内置演示曲目复制到“我的音乐”，方便立刻试听。
    private func seedDemoIfNeeded() {
        guard !defaults.bool(forKey: "lmp.didSeedDemo") else { return }
        let names = [
            ("demo1", "wav"), ("demo2", "wav"), ("demo3", "wav"),
            ("demo1", "lrc"), ("demo2", "lrc"), ("demo3", "lrc"),
            ("cover1", "png"), ("cover2", "png"), ("cover3", "png")
        ]
        for (name, ext) in names {
            guard let src = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "DemoMusic") else { continue }
            let dst = musicDirectory.appendingPathComponent("\(name).\(ext)")
            if !fileManager.fileExists(atPath: dst.path) {
                try? fileManager.copyItem(at: src, to: dst)
            }
        }
        defaults.set(true, forKey: "lmp.didSeedDemo")
    }

    func loadAll() async {
        isScanning = true
        defer { isScanning = false }
        prepareDirectory()
        seedDemoIfNeeded()

        guard let enumerator = fileManager.enumerator(
            at: musicDirectory,
            includingPropertiesForKeys: [.creationDateKey],
            options: [.skipsHiddenFiles]
        ) else {
            songs = []
            return
        }

        var found: [Song] = []
        for case let url as URL in enumerator {
            guard !url.hasDirectoryPath else { continue }
            let ext = url.pathExtension.lowercased()
            guard audioExtensions.contains(ext) else { continue }

            var sidecarLyrics: String?
            let lrc = url.deletingPathExtension().appendingPathExtension("lrc")
            if fileManager.fileExists(atPath: lrc.path) {
                sidecarLyrics = try? String(contentsOf: lrc, encoding: .utf8)
            }

            let song = await Song.load(from: url, fallbackLyrics: sidecarLyrics)
            found.append(song)
        }

        found.sort { $0.dateAdded > $1.dateAdded }
        songs = found
    }

    /// 从文件 App / 分享菜单导入文件或文件夹。
    func importExternalFiles(_ urls: [URL]) async {
        isScanning = true
        defer { isScanning = false }

        var count = 0
        for url in urls {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }

            var isDir: ObjCBool = false
            if fileManager.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue {
                if let e = fileManager.enumerator(at: url, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) {
                    while let child = e.nextObject() as? URL {
                        if !child.hasDirectoryPath, copyIntoMusicFolder(child) { count += 1 }
                    }
                }
            } else if copyIntoMusicFolder(url) {
                count += 1
            }
        }

        await loadAll()
        lastImportMessage = count > 0 ? "已导入 \(count) 个文件" : "没有可导入的音乐文件"
    }

    @discardableResult
    private func copyIntoMusicFolder(_ source: URL) -> Bool {
        let ext = source.pathExtension.lowercased()
        guard audioExtensions.contains(ext) || ext == "lrc" || ["png", "jpg", "jpeg"].contains(ext) else { return false }
        let destination = musicDirectory.appendingPathComponent(source.lastPathComponent)
        if fileManager.fileExists(atPath: destination.path) {
            try? fileManager.removeItem(at: destination)
        }
        do {
            try fileManager.copyItem(at: source, to: destination)
            return true
        } catch {
            return false
        }
    }

    func toggleFavorite(_ song: Song) {
        if favorites.contains(song.id) { favorites.remove(song.id) }
        else { favorites.insert(song.id) }
        defaults.set(favorites.map(\.uuidString), forKey: "lmp.favorites")
    }

    /// 从资料库中删除歌曲：删除音频源文件及同名歌词/封面副作用文件，并刷新列表。
    func delete(_ song: Song) {
        let url = song.url
        // 移除可能的配套文件（歌词、封面）
        let base = url.deletingPathExtension()
        let sidecars = [
            base.appendingPathExtension("lrc"),
            base.appendingPathExtension("png"),
            base.appendingPathExtension("jpg")
        ]
        for file in [url] + sidecars {
            if fileManager.fileExists(atPath: file.path) {
                try? fileManager.removeItem(at: file)
            }
        }
        favorites.remove(song.id)
        defaults.set(favorites.map(\.uuidString), forKey: "lmp.favorites")
        Task { await loadAll() }
    }

    func isFavorite(_ song: Song) -> Bool { favorites.contains(song.id) }

    // MARK: - 资料库分组

    var artists: [String] {
        Array(Set(songs.map(\.artist))).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    var albums: [String] {
        Array(Set(songs.map(\.album))).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    var recent: [Song] {
        Array(songs.sorted { $0.dateAdded > $1.dateAdded }.prefix(10))
    }

    var favoriteSongs: [Song] { songs.filter { favorites.contains($0.id) } }

    func songs(forArtist artist: String) -> [Song] { songs.filter { $0.artist == artist } }
    func songs(forAlbum album: String) -> [Song] { songs.filter { $0.album == album } }
}
