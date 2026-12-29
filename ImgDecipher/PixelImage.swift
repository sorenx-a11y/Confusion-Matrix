import UIKit

/// 以 sRGB、非预乘 RGBA8 存储的位图，所有图像算法都在这个结构上工作。
struct PixelImage {
    var width: Int
    var height: Int
    /// 行优先 RGBA，每像素 4 字节，长度为 width * height * 4。
    var data: [UInt8]

    /// 将 UIImage 的像素拷贝为 PixelImage（sRGB、非预乘）。
    static func from(image: UIImage) -> PixelImage? {
        guard let cg = image.cgImage else { return nil }
        let width = cg.width
        let height = cg.height
        guard width > 0, height > 0 else { return nil }

        var data = [UInt8](repeating: 0, count: width * height * 4)
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue

        var ok = false
        data.withUnsafeMutableBufferPointer { buffer in
            guard let base = buffer.baseAddress else { return }
            guard let context = CGContext(
                data: base,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: colorSpace,
                bitmapInfo: bitmapInfo
            ) else { return }
            context.interpolationQuality = .none
            context.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
            ok = true
        }
        guard ok else { return nil }

        // CGContext 输出的是预乘 alpha，这里反预乘成直观的 straight alpha。
        var i = 0
        while i < data.count {
            let a = Int(data[i + 3])
            if a > 0 && a < 255 {
                let r = Int(data[i]) * 255 + a / 2
                let g = Int(data[i + 1]) * 255 + a / 2
                let b = Int(data[i + 2]) * 255 + a / 2
                data[i] = UInt8(min(255, r / a))
                data[i + 1] = UInt8(min(255, g / a))
                data[i + 2] = UInt8(min(255, b / a))
            }
            i += 4
        }
        return PixelImage(width: width, height: height, data: data)
    }

    /// 将 PixelImage 转回可显示的 UIImage（使用 sRGB 色彩空间）。
    func toUIImage() -> UIImage? {
        // 生成 CGImage 需要预乘 alpha。
        var premultiplied = data
        var i = 0
        while i < premultiplied.count {
            let a = Int(premultiplied[i + 3])
            if a < 255 {
                premultiplied[i] = UInt8((Int(premultiplied[i]) * a + 127) / 255)
                premultiplied[i + 1] = UInt8((Int(premultiplied[i + 1]) * a + 127) / 255)
                premultiplied[i + 2] = UInt8((Int(premultiplied[i + 2]) * a + 127) / 255)
            }
            i += 4
        }
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        guard let provider = CGDataProvider(data: Data(premultiplied) as CFData) else { return nil }
        guard let cg = CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: CGBitmapInfo(rawValue: bitmapInfo),
            provider: provider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        ) else { return nil }
        return UIImage(cgImage: cg, scale: 1, orientation: .up)
    }
}

extension UIImage {
    /// 将带 EXIF 方向的图片重绘为 `imageOrientation == .up`，且保持原始像素尺寸。
    func normalizedOrientation() -> UIImage {
        guard imageOrientation != .up, let cg = cgImage else { return self }
        let orientedSize: CGSize
        switch imageOrientation {
        case .left, .right, .leftMirrored, .rightMirrored:
            orientedSize = CGSize(width: cg.height, height: cg.width)
        default:
            orientedSize = CGSize(width: cg.width, height: cg.height)
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: orientedSize, format: format)
        return renderer.image { _ in
            self.draw(in: CGRect(origin: .zero, size: orientedSize))
        }
    }
}
