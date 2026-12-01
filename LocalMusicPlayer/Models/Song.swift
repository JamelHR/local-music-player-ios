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
        let stem = url.deletingPathExtension().lastPathComponent
        var title = stem
        var artist = "未知艺人"
        var album = "未知专辑"
        var artwork: Data?
        var lyrics = fallbackLyrics
        var duration: TimeInterval = 0

        do {
            duration = try await asset.load(.duration).seconds
        } catch {
            duration = 0
        }

        let metadata = (try? await asset.load(.metadata)) ?? []
        let commonMetadata = (try? await asset.load(.commonMetadata)) ?? []

        for item in metadata + commonMetadata {
            let identifier = item.identifier?.rawValue.lowercased() ?? ""
            let keyText = String(describing: item.key).lowercased()
            let extraText = item.extraAttributes?.description.lowercased() ?? ""
            let haystack = identifier + " " + keyText + " " + extraText

            // 封面：AVFoundation 的 artwork / picture 数据
            if artwork == nil {
                if item.commonKey == AVMetadataKey.commonKeyArtwork ||
                    haystack.contains("artwork") ||
                    haystack.contains("picture") ||
                    haystack.contains("cover") {
                    artwork = imageData(from: item)
                }
            }

            // 歌词：ID3 USLT / Vorbis LYRICS / 内嵌同步歌词
            if lyrics == nil, haystack.contains("lyric") || haystack.contains("uslt") {
                if let value = textValue(from: item), !value.isEmpty {
                    lyrics = value
                }
            }

            guard let value = textValue(from: item), !value.isEmpty else { continue }

            if haystack.contains("artist") {
                artist = value
            } else if haystack.contains("title") {
                title = value
            } else if haystack.contains("album") {
                album = value
            }
        }

        // FLAC 的内嵌 PICTURE 块，AVFoundation 有时不会暴露成 commonKey metadata。
        if artwork == nil, url.pathExtension.lowercased() == "flac" {
            artwork = await Task.detached(priority: .utility) {
                flacArtwork(from: url)
            }.value
        }

        // 同名封面文件兜底。
        if artwork == nil {
            artwork = sidecarArtwork(for: url)
        }

        // 文件名兜底：兼容「毛不易 - 一程山路」「毛不易-一程山路」等命名。
        let normalizedArtist = artist.trimmingCharacters(in: .whitespacesAndNewlines)
        let artistIsUnknown = normalizedArtist.isEmpty ||
            normalizedArtist == "未知艺人" ||
            normalizedArtist.lowercased() == "unknown" ||
            normalizedArtist.lowercased() == "unknown artist"
        if artistIsUnknown {
            let parts = stem.components(separatedBy: " - ")
            if parts.count >= 2 {
                let name = parts[0].trimmingCharacters(in: .whitespaces)
                if !name.isEmpty { artist = name }
                if title == stem {
                    let rest = parts.dropFirst().joined(separator: " - ").trimmingCharacters(in: .whitespaces)
                    if !rest.isEmpty { title = rest }
                }
            } else if let range = stem.range(of: "-") {
                let name = String(stem[..<range.lowerBound]).trimmingCharacters(in: .whitespaces)
                let rest = String(stem[range.upperBound...]).trimmingCharacters(in: .whitespaces)
                if !name.isEmpty { artist = name }
                if title == stem, !rest.isEmpty { title = rest }
            }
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

    // MARK: - 元数据辅助

    private static func textValue(from item: AVMetadataItem) -> String? {
        if let value = item.stringValue, !value.isEmpty { return value }
        if let value = item.value as? String, !value.isEmpty { return value }
        if let data = item.dataValue,
           let value = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .controlCharacters),
           !value.isEmpty {
            return value
        }
        return nil
    }

    private static func imageData(from item: AVMetadataItem) -> Data? {
        if let data = item.dataValue, !data.isEmpty { return data }
        if let data = item.value as? Data, !data.isEmpty { return data }
        if let dictionary = item.value as? [String: Any] {
            if let data = dictionary["data"] as? Data { return data }
            if let data = dictionary["value"] as? Data { return data }
        }
        return nil
    }

    private static func sidecarArtwork(for url: URL) -> Data? {
        let base = url.deletingPathExtension()
        for ext in ["jpg", "jpeg", "png"] {
            let candidate = base.appendingPathExtension(ext)
            if let data = try? Data(contentsOf: candidate), !data.isEmpty {
                return data
            }
        }
        return nil
    }

    /// 解析 FLAC 的 PICTURE 元数据块（type 6），优先返回 front cover。
    private static func flacArtwork(from url: URL) -> Data? {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe),
              data.count > 8,
              data[0] == 0x66, data[1] == 0x4C, data[2] == 0x61, data[3] == 0x43 else {
            return nil
        }

        var offset = 4
        var fallback: Data?

        while offset + 4 <= data.count {
            let header = data[offset]
            let isLast = (header & 0x80) != 0
            let blockType = header & 0x7F
            let length = (Int(data[offset + 1]) << 16) |
                         (Int(data[offset + 2]) << 8) |
                         Int(data[offset + 3])
            let bodyStart = offset + 4
            guard length >= 0, bodyStart + length <= data.count else { break }

            if blockType == 6,
               let picture = flacPicture(in: data, start: bodyStart, length: length) {
                if picture.type == 3 { return picture.data }
                if fallback == nil { fallback = picture.data }
            }

            offset = bodyStart + length
            if isLast { break }
        }

        return fallback
    }

    private static func flacPicture(in data: Data, start: Int, length: Int) -> (type: Int, data: Data)? {
        let end = start + length
        var cursor = start

        func readUInt32() -> Int? {
            guard cursor + 4 <= end else { return nil }
            let value = (Int(data[cursor]) << 24) |
                        (Int(data[cursor + 1]) << 16) |
                        (Int(data[cursor + 2]) << 8) |
                        Int(data[cursor + 3])
            cursor += 4
            return value
        }

        guard let type = readUInt32(),
              let mimeLength = readUInt32(),
              mimeLength >= 0, cursor + mimeLength <= end else { return nil }
        cursor += mimeLength

        guard let descriptionLength = readUInt32(),
              descriptionLength >= 0, cursor + descriptionLength <= end else { return nil }
        cursor += descriptionLength

        // width / height / depth / colors
        guard readUInt32() != nil, readUInt32() != nil,
              readUInt32() != nil, readUInt32() != nil else { return nil }

        guard let pictureLength = readUInt32(),
              pictureLength > 0, cursor + pictureLength <= end else { return nil }

        return (type, data.subdata(in: cursor..<(cursor + pictureLength)))
    }
}
