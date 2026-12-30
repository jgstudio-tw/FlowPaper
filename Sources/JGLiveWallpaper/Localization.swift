import Foundation

/// 依使用者的語言取得文字。鍵為繁體中文原文，翻譯放在 Resources/*.lproj/Localizable.strings。
func L(_ key: String, _ arguments: CVarArg...) -> String {
    let format = NSLocalizedString(key, comment: "")
    return arguments.isEmpty ? format : String(format: format, arguments: arguments)
}
