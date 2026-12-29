import UIKit
import CoreTransferable
import UniformTypeIdentifiers

/// 让 ShareLink 可以把 UIImage 以 PNG 形式分享出去。
struct ShareableImage: Transferable {
    let image: UIImage

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { (item: ShareableImage) in
            if let data = item.image.pngData() {
                return data
            }
            return Data()
        }
        .suggestedFileName("deciphered.png")
    }
}
