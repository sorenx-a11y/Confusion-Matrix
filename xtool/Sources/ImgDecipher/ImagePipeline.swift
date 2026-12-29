import UIKit
import Combine

/// 一张已导入的图片：保留导入时的原图，当前图可被反复“混淆 / 解混淆”。
struct ImageDocument: Identifiable {
    let id = UUID()
    let original: UIImage
    var current: UIImage
    var isProcessing = false
    var generation = 0
}

/// 管理多张图片的当前状态。每次混淆 / 解混淆都在“当前图”上继续（与 PicEncrypt 一致），
/// “还原”把当前图恢复为导入时的原图。
final class ImagePipeline: ObservableObject {
    @Published private(set) var documents: [ImageDocument] = []
    @Published var selectedID: UUID?
    @Published var errorMessage: String?

    private let queue = DispatchQueue(label: "imgdecipher.pipeline", qos: .userInitiated)

    // MARK: - 当前选中项

    var hasImage: Bool { currentDocument != nil }

    var currentDocument: ImageDocument? {
        guard let index = selectedIndex else { return nil }
        return documents[index]
    }

    var currentImage: UIImage? { currentDocument?.current }
    var isProcessing: Bool { currentDocument?.isProcessing ?? false }

    private var selectedIndex: Int? {
        guard let selectedID = selectedID else { return nil }
        return documents.firstIndex { $0.id == selectedID }
    }

    // MARK: - 导入 / 选择 / 移除

    /// 追加一张或多张图片（自动归一化 EXIF 方向），并选中新导入的第一张。
    func addImages(_ images: [UIImage]) {
        guard !images.isEmpty else { return }
        let firstNewIndex = documents.count
        for image in images {
            let prepared = image.normalizedOrientation()
            documents.append(ImageDocument(original: prepared, current: prepared))
        }
        if documents.indices.contains(firstNewIndex) {
            selectedID = documents[firstNewIndex].id
        }
    }

    func select(_ id: UUID) {
        guard documents.contains(where: { $0.id == id }) else { return }
        selectedID = id
    }

    /// 移除一张图片；若移除的是当前选中项，则自动选中相邻图片。
    func remove(documentID: UUID) {
        guard let index = documents.firstIndex(where: { $0.id == documentID }) else { return }
        let wasSelected = selectedID == documentID
        documents.remove(at: index)
        if wasSelected {
            if documents.isEmpty {
                selectedID = nil
            } else {
                selectedID = documents[min(index, documents.count - 1)].id
            }
        }
    }

    // MARK: - 混淆 / 解混淆 / 还原

    /// 对当前选中图片的“当前图”执行一次混淆或解混淆，完成后替换当前图。
    func apply(method: ScrambleMethod, key: String, encrypt: Bool) {
        guard let index = selectedIndex else { return }
        let baseImage = documents[index].current
        let docID = documents[index].id
        documents[index].generation += 1
        let generation = documents[index].generation
        documents[index].isProcessing = true

        queue.async { [weak self] in
            var rendered: UIImage?
            if let basePixels = PixelImage.from(image: baseImage),
               let result = ImageProcessor.scramble(basePixels, method: method, key: key, encrypt: encrypt) {
                rendered = result.toUIImage()
            }
            DispatchQueue.main.async { [weak self] in
                guard let self = self,
                      let idx = self.documents.firstIndex(where: { $0.id == docID }),
                      self.documents[idx].generation == generation else { return }
                if let rendered = rendered {
                    self.documents[idx].current = rendered
                    self.errorMessage = nil
                } else {
                    self.errorMessage = L("error.processing")
                }
                self.documents[idx].isProcessing = false
            }
        }
    }

    /// 一键解密：用当前选定的方法与密钥，对所有已导入图片的“当前图”各做一次解混淆。
    func decryptAll(method: ScrambleMethod, key: String) {
        guard !documents.isEmpty else { return }
        var jobs: [(id: UUID, base: UIImage, generation: Int)] = []
        for i in documents.indices {
            documents[i].generation += 1
            documents[i].isProcessing = true
            jobs.append((documents[i].id, documents[i].current, documents[i].generation))
        }

        queue.async { [weak self] in
            for job in jobs {
                var rendered: UIImage?
                if let basePixels = PixelImage.from(image: job.base),
                   let result = ImageProcessor.scramble(basePixels, method: method, key: key, encrypt: false) {
                    rendered = result.toUIImage()
                }
                DispatchQueue.main.async { [weak self] in
                    guard let self = self,
                          let idx = self.documents.firstIndex(where: { $0.id == job.id }),
                          self.documents[idx].generation == job.generation else { return }
                    if let rendered = rendered {
                        self.documents[idx].current = rendered
                        self.documents[idx].isProcessing = false
                        self.errorMessage = nil
                    } else {
                        self.documents[idx].isProcessing = false
                        self.errorMessage = L("error.processing")
                    }
                }
            }
        }
    }

    /// 还原：把当前选中图片恢复为刚导入时的样子。
    func restore() {
        guard let index = selectedIndex else { return }
        documents[index].generation += 1
        documents[index].current = documents[index].original
        documents[index].isProcessing = false
    }

    /// 一键还原：把所有已导入图片一起恢复为刚导入时的原图。
    func restoreAll() {
        for i in documents.indices {
            documents[i].generation += 1
            documents[i].current = documents[i].original
            documents[i].isProcessing = false
        }
    }

    /// 旋转 180°：把当前选中图片的“当前图”旋转 180°（方向反转）。
    func rotate180() {
        guard let index = selectedIndex else { return }
        let baseImage = documents[index].current
        let docID = documents[index].id
        documents[index].generation += 1
        let generation = documents[index].generation
        documents[index].isProcessing = true

        queue.async { [weak self] in
            var rendered: UIImage?
            if let basePixels = PixelImage.from(image: baseImage) {
                rendered = ImageProcessor.rotate180(basePixels).toUIImage()
            }
            DispatchQueue.main.async { [weak self] in
                guard let self = self,
                      let idx = self.documents.firstIndex(where: { $0.id == docID }),
                      self.documents[idx].generation == generation else { return }
                if let rendered = rendered {
                    self.documents[idx].current = rendered
                    self.errorMessage = nil
                } else {
                    self.errorMessage = L("error.processing")
                }
                self.documents[idx].isProcessing = false
            }
        }
    }
}
