import SwiftUI
import UIKit

/// 软件图库里的一张图片。
struct GalleryPhoto: Identifiable {
    let id: UUID
    let url: URL
    let createdAt: Date
    let image: UIImage
    /// 图片内容哈希（PNG 数据的 MD5），用于去重。
    let contentHash: String
}

/// 保存到软件图库的结果。
enum GallerySaveResult {
    case saved
    case duplicate
    case failed
}

/// 软件图库：保存在 App 自己的沙盒目录（Application Support/SoftwareGallery/*.png），
/// 与系统相册互不影响。内容相同的图片不会重复保存。
final class GalleryStore: ObservableObject {
    static let shared = GalleryStore()

    @Published private(set) var photos: [GalleryPhoto] = []

    private let directory: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("SoftwareGallery", isDirectory: true)
    }()

    private init() {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        load()
    }

    /// 用纯 Swift MD5 对 PNG 字节求哈希。
    private static func hash(of data: Data) -> String {
        ImageProcessor.md5([UInt8](data)).map { String(format: "%02x", $0) }.joined()
    }

    /// 从目录加载（App 启动时调用）；按创建时间从新到旧排列，并清理历史遗留的重复文件。
    func load() {
        let fm = FileManager.default
        guard let urls = try? fm.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.creationDateKey],
            options: [.skipsHiddenFiles]
        ) else {
            photos = []
            return
        }
        var items: [GalleryPhoto] = []
        for url in urls where url.pathExtension.lowercased() == "png" {
            guard let data = try? Data(contentsOf: url), let image = UIImage(data: data) else { continue }
            let createdAt = (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? Date.distantPast
            let id = UUID(uuidString: url.deletingPathExtension().lastPathComponent) ?? UUID()
            items.append(GalleryPhoto(
                id: id,
                url: url,
                createdAt: createdAt,
                image: image,
                contentHash: Self.hash(of: data)
            ))
        }
        // 新的在前；同内容只保留最新的一张，旧的重复文件直接删掉
        items.sort { $0.createdAt > $1.createdAt }
        var seen = Set<String>()
        var unique: [GalleryPhoto] = []
        for item in items {
            if seen.contains(item.contentHash) {
                try? fm.removeItem(at: item.url)
                continue
            }
            seen.insert(item.contentHash)
            unique.append(item)
        }
        photos = unique
    }

    /// 一键保存到软件图库：内容相同的图片会被跳过（不重复保存）。
    @discardableResult
    func save(_ image: UIImage) -> GallerySaveResult {
        guard let data = image.pngData() else { return .failed }
        let hash = Self.hash(of: data)
        if photos.contains(where: { $0.contentHash == hash }) {
            return .duplicate
        }
        let id = UUID()
        let url = directory.appendingPathComponent("\(id.uuidString).png")
        do {
            try data.write(to: url, options: .atomic)
        } catch {
            return .failed
        }
        let photo = GalleryPhoto(id: id, url: url, createdAt: Date(), image: image, contentHash: hash)
        photos.insert(photo, at: 0)
        return .saved
    }

    /// 删除一张图片（同时删除沙盒里的文件）。
    func delete(_ photo: GalleryPhoto) {
        try? FileManager.default.removeItem(at: photo.url)
        photos.removeAll { $0.id == photo.id }
    }
}
