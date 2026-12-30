import Foundation

public enum VideoFiles {
    public static let extensions: Set<String> = ["mp4", "mov", "m4v"]

    public static func isSupported(_ fileName: String) -> Bool {
        extensions.contains((fileName as NSString).pathExtension.lowercased())
    }

    /// 檔名重複時加上序號：beach.mp4 → beach 2.mp4。比對不分大小寫，與 macOS 檔案系統一致。
    public static func uniqueName(for fileName: String, existing: [String]) -> String {
        let taken = Set(existing.map { $0.lowercased() })
        guard taken.contains(fileName.lowercased()) else { return fileName }
        let stem = (fileName as NSString).deletingPathExtension
        let ext = (fileName as NSString).pathExtension
        var n = 2
        while true {
            let candidate = ext.isEmpty ? "\(stem) \(n)" : "\(stem) \(n).\(ext)"
            if !taken.contains(candidate.lowercased()) { return candidate }
            n += 1
        }
    }
}
