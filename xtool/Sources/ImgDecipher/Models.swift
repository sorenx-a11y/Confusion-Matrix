import Foundation

/// PicEncrypt 的 6 种图片混淆方法（与 jiarandiana0307/PicEncrypt 一一对应）。
enum ScrambleMethod: String, CaseIterable, Identifiable, Hashable {
    case tomato
    case block
    case rowPixel
    case perPixel
    case picEncryptRow
    case picEncryptRowColumn

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tomato: return L("method.tomato")
        case .block: return L("method.block")
        case .rowPixel: return L("method.rowPixel")
        case .perPixel: return L("method.perPixel")
        case .picEncryptRow: return L("method.picEncryptRow")
        case .picEncryptRowColumn: return L("method.picEncryptRowColumn")
        }
    }

    var keyHint: String {
        switch self {
        case .tomato:
            return L("hint.tomato")
        case .picEncryptRow, .picEncryptRowColumn:
            return L("hint.pic")
        case .block, .rowPixel, .perPixel:
            return L("hint.string")
        }
    }

    var defaultKey: String {
        switch self {
        case .tomato:
            return "1"
        case .picEncryptRow, .picEncryptRowColumn:
            return "0.5"
        case .block, .rowPixel, .perPixel:
            return "key"
        }
    }

    /// 校验密钥；返回 nil 表示合法，否则返回提示文案（按当前语言）。
    func validateKey(_ key: String) -> String? {
        switch self {
        case .tomato:
            guard let value = Double(key), value > 0, value < 1.618 else {
                return L("key.invalidTomato")
            }
            return nil
        case .picEncryptRow, .picEncryptRowColumn:
            guard let value = Double(key), value > 0, value < 1 else {
                return L("key.invalidPic")
            }
            return nil
        case .block, .rowPixel, .perPixel:
            return nil
        }
    }
}
