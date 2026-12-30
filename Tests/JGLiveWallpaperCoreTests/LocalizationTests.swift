import XCTest
@testable import JGLiveWallpaperCore

/// 確認每種語言都有 App 用到的所有文字，且沒有多餘或重複的項目。
final class LocalizationTests: XCTestCase {
    private let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private func matches(_ pattern: String, in text: String) throws -> [[String]] {
        let regex = try NSRegularExpression(pattern: pattern, options: .anchorsMatchLines)
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).map { match in
            (0..<match.numberOfRanges).map { String(text[Range(match.range(at: $0), in: text)!]) }
        }
    }

    func testEveryLanguageIsComplete() throws {
        let files = FileManager.default
        let sources = root.appendingPathComponent("Sources/JGLiveWallpaper")
        var used = Set(WallpaperScene.all.map(\.name))
        for name in try files.contentsOfDirectory(atPath: sources.path) where name.hasSuffix(".swift") {
            let text = try String(contentsOf: sources.appendingPathComponent(name), encoding: .utf8)
            used.formUnion(try matches(#"\bL\("([^"]*)""#, in: text).map { $0[1] })
        }

        let resources = root.appendingPathComponent("Resources")
        let languages = try files.contentsOfDirectory(atPath: resources.path).filter { $0.hasSuffix(".lproj") }
        XCTAssertEqual(languages.count, 8)
        for language in languages {
            let url = resources.appendingPathComponent(language).appendingPathComponent("Localizable.strings")
            let text = try String(contentsOf: url, encoding: .utf8)
            let entries = try matches(#"^"([^"]*)" = "([^"]+)";$"#, in: text)
            XCTAssertEqual(entries.count, text.split(separator: "\n").count, "\(language) 有格式錯誤的行")
            XCTAssertEqual(Set(entries.map { $0[1] }).count, entries.count, "\(language) 有重複的鍵")
            XCTAssertEqual(Set(entries.map { $0[1] }).symmetricDifference(used), [], language)
            for entry in entries {
                XCTAssertEqual(entry[1].components(separatedBy: "%@").count,
                               entry[2].components(separatedBy: "%@").count, "\(language)：\(entry[1])")
            }
        }
    }
}
