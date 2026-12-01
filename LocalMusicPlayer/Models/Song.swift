import Foundation
import AVFoundation

/// 一首本地歌曲。所有信息来自文件元数据或同名 .lrc 文件，不依赖系统音乐库。
struct Song: Identifiable, Hashable {
    let id: UUID
    var title: String
    var artist: String
    var album: String
    var url: URL
    var duration: TimeInterval
    var artworkData: Data?
    var lyrics: String?
    var dateAdded: Date

    var fileName: String { url.lastPathComponent }

    /// 从本地文件读取元数据。AVFoundation 原生支持 MP3/AAC/M4A/WAV/AIFF/ALAC/FLAC/CAF 等常见格式。
    static func load(from url: URL, fallbackLyrics: String? = nil) async -> Song {
        let asset = AVAsset(url: url)
        var title = url.deletingPathExtension().lastPathComponent
        var artist = "未知艺人"
        var album = "未知专辑"
        var artwork: Data?
        var lyrics = fallbackLyrics
        var duration: TimeInterval = 0

        do {
            duration = try await asset.load(.duration).seconds
            let metadata = try await asset.load(.metadata)
            for item in metadata {
                if let key = item.commonKey {
                    switch key {
                    case AVMetadataKey.commonKeyTitle:
                        if let v = item.stringValue, !v.isEmpty { title = v }
                    case AVMetadataKey.commonKeyArtist:
                        if let v = item.stringValue, !v.isEmpty { artist = v }
                    case AVMetadataKey.commonKeyAlbumName:
                        if let v = item.stringValue, !v.isEmpty { album = v }
                    case AVMetadataKey.commonKeyArtwork:
                        if let data = item.dataValue as? Data { artwork = data }
                    default:
                        break
                    }
                }
                // ID3 USLT / 内嵌歌词等
                if lyrics == nil,
                   let v = item.stringValue,
                   let ident = item.identifier?.rawValue.lowercased(),
                   ident.contains("lyric") {
                    lyrics = v
                }
            }
        } catch {
            duration = 0
        }

        if !duration.isFinite { duration = 0 }

        return Song(
            id: UUID(),
            title: title,
            artist: artist,
            album: album,
            url: url,
            duration: duration,
            artworkData: artwork,
            lyrics: lyrics,
            dateAdded: Date()
        )
    }
}
