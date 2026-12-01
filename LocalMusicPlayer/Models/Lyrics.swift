import Foundation

struct LyricLine: Identifiable, Hashable {
    let id = UUID()
    let time: TimeInterval
    let text: String
}

/// 支持标准 LRC（[mm:ss.xx]）、增强 LRC（带 <mm:ss.xx> 字级标签）以及纯文本歌词。
enum LyricParser {
    static func parse(_ raw: String?, duration: TimeInterval) -> [LyricLine] {
        guard let raw, !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }

        let tagPattern = #"\[(\d{1,3}):(\d{1,2}(?:\.\d+)?)\]"#
        let regex = try? NSRegularExpression(pattern: tagPattern)
        var result: [LyricLine] = []

        for line in raw.split(whereSeparator: \.isNewline) {
            let text = String(line)
            let ns = text as NSString
            let matches = regex?.matches(in: text, range: NSRange(location: 0, length: ns.length)) ?? []

            // 去掉所有时间标签和元信息标签，留下纯歌词
            var clean = text
            for match in matches.reversed() {
                let r = match.range
                if r.location != NSNotFound { clean = (clean as NSString).replacingCharacters(in: r, with: "") }
            }
            if clean.trimmingCharacters(in: .whitespaces).hasPrefix("[") { continue }
            clean = clean.trimmingCharacters(in: .whitespaces)
            // 去掉字级标签
            clean = clean.replacingOccurrences(of: #"<[^>]+>"#, with: "", options: .regularExpression)
            if clean.isEmpty { continue }

            if matches.isEmpty { continue }

            for match in matches {
                guard match.numberOfRanges >= 3,
                      let mRange = Range(match.range(at: 1), in: text),
                      let sRange = Range(match.range(at: 2), in: text),
                      let m = Double(text[mRange]),
                      let s = Double(text[sRange]) else { continue }
                let t = m * 60 + s
                result.append(LyricLine(time: t, text: clean))
            }
        }

        if !result.isEmpty {
            return result.sorted { $0.time < $1.time }
        }

        // 纯文本歌词：按歌曲时长均匀铺开
        let plain = raw
            .split(whereSeparator: \.isNewline)
            .map { String($0).trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.hasPrefix("[") }
        guard !plain.isEmpty else { return [] }
        let total = duration > 0 ? duration : TimeInterval(plain.count * 3)
        let step = total / TimeInterval(plain.count)
        return plain.enumerated().map { LyricLine(time: Double($0.offset) * step, text: $0.element) }
    }

    /// 当前时间对应的歌词行索引。
    static func index(at time: TimeInterval, in lines: [LyricLine]) -> Int {
        guard !lines.isEmpty else { return 0 }
        var low = 0, high = lines.count - 1, ans = 0
        while low <= high {
            let mid = (low + high) / 2
            if lines[mid].time <= time + 0.08 {
                ans = mid
                low = mid + 1
            } else {
                high = mid - 1
            }
        }
        return ans
    }
}
