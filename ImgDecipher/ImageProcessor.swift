import Foundation

/// 图片像素混淆算法，移植自 jiarandiana0307/PicEncrypt 的 Java 实现（6 种方法）。
/// 只对像素做置换（块混淆会补边改尺寸），不改变颜色数值。
enum ImageProcessor {

    // MARK: - 入口

    static func scramble(_ image: PixelImage, method: ScrambleMethod, key: String, encrypt: Bool) -> PixelImage? {
        switch method {
        case .tomato:
            guard let k = Double(key), k > 0, k < 1.618 else { return nil }
            return tomatoScramble(image, key: k, encrypt: encrypt)
        case .block:
            return blockScramble(image, key: key, encrypt: encrypt)
        case .rowPixel:
            return rowPixelScramble(image, key: key, encrypt: encrypt)
        case .perPixel:
            return perPixelScramble(image, key: key, encrypt: encrypt)
        case .picEncryptRow:
            guard let k = Double(key), k > 0, k < 1 else { return nil }
            return picEncryptRowScramble(image, key: k, encrypt: encrypt)
        case .picEncryptRowColumn:
            guard let k = Double(key), k > 0, k < 1 else { return nil }
            return picEncryptRowColumnScramble(image, key: k, encrypt: encrypt)
        }
    }

    // MARK: - 像素打包 / 解包

    static func toPixels(_ image: PixelImage) -> [UInt32] {
        let count = image.width * image.height
        var pixels = [UInt32](repeating: 0, count: count)
        let data = image.data
        for i in 0..<count {
            let o = i * 4
            pixels[i] = UInt32(data[o])
                | (UInt32(data[o + 1]) << 8)
                | (UInt32(data[o + 2]) << 16)
                | (UInt32(data[o + 3]) << 24)
        }
        return pixels
    }

    static func fromPixels(_ pixels: [UInt32], width: Int, height: Int) -> PixelImage {
        var data = [UInt8](repeating: 0, count: pixels.count * 4)
        for i in 0..<pixels.count {
            let p = pixels[i]
            let o = i * 4
            data[o] = UInt8(p & 0xff)
            data[o + 1] = UInt8((p >> 8) & 0xff)
            data[o + 2] = UInt8((p >> 16) & 0xff)
            data[o + 3] = UInt8((p >> 24) & 0xff)
        }
        return PixelImage(width: width, height: height, data: data)
    }

    // MARK: - 密钥置换（与 BasePixelScramble.shuffle 一致）

    /// 对 0..<length 做 Fisher–Yates；第 i 步的随机源为 MD5(key + i) 的十六进制前 7 位。
    static func shuffle(_ length: Int, key: String) -> [Int] {
        var arr = Array(0..<length)
        if length <= 1 { return arr }
        for i in stride(from: length - 1, through: 1, by: -1) {
            let digest = md5(Array((key + String(i)).utf8))
            let v = (UInt32(digest[0]) << 24)
                | (UInt32(digest[1]) << 16)
                | (UInt32(digest[2]) << 8)
                | UInt32(digest[3])
            let rand = Int(v >> 4) % (i + 1)
            arr.swapAt(rand, i)
        }
        return arr
    }

    // MARK: - MD5（RFC 1321，纯 Swift 实现，便于在 Linux 上做回归测试）

    private static let md5Shift: [UInt32] = [
        7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22,
        5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20,
        4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23,
        6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21,
    ]

    private static let md5Table: [UInt32] = [
        0xd76aa478, 0xe8c7b756, 0x242070db, 0xc1bdceee,
        0xf57c0faf, 0x4787c62a, 0xa8304613, 0xfd469501,
        0x698098d8, 0x8b44f7af, 0xffff5bb1, 0x895cd7be,
        0x6b901122, 0xfd987193, 0xa679438e, 0x49b40821,
        0xf61e2562, 0xc040b340, 0x265e5a51, 0xe9b6c7aa,
        0xd62f105d, 0x02441453, 0xd8a1e681, 0xe7d3fbc8,
        0x21e1cde6, 0xc33707d6, 0xf4d50d87, 0x455a14ed,
        0xa9e3e905, 0xfcefa3f8, 0x676f02d9, 0x8d2a4c8a,
        0xfffa3942, 0x8771f681, 0x6d9d6122, 0xfde5380c,
        0xa4beea44, 0x4bdecfa9, 0xf6bb4b60, 0xbebfbc70,
        0x289b7ec6, 0xeaa127fa, 0xd4ef3085, 0x04881d05,
        0xd9d4d039, 0xe6db99e5, 0x1fa27cf8, 0xc4ac5665,
        0xf4292244, 0x432aff97, 0xab9423a7, 0xfc93a039,
        0x655b59c3, 0x8f0ccc92, 0xffeff47d, 0x85845dd1,
        0x6fa87e4f, 0xfe2ce6e0, 0xa3014314, 0x4e0811a1,
        0xf7537e82, 0xbd3af235, 0x2ad7d2bb, 0xeb86d391,
    ]

    static func md5(_ bytes: [UInt8]) -> [UInt8] {
        var message = bytes
        let bitLength = UInt64(bytes.count) * 8
        message.append(0x80)
        while message.count % 64 != 56 {
            message.append(0)
        }
        for i in 0..<8 {
            message.append(UInt8((bitLength >> (8 * UInt64(i))) & 0xff))
        }

        var a0: UInt32 = 0x67452301
        var b0: UInt32 = 0xefcdab89
        var c0: UInt32 = 0x98badcfe
        var d0: UInt32 = 0x10325476

        for chunkStart in stride(from: 0, to: message.count, by: 64) {
            var m = [UInt32](repeating: 0, count: 16)
            for j in 0..<16 {
                let o = chunkStart + j * 4
                m[j] = UInt32(message[o])
                    | (UInt32(message[o + 1]) << 8)
                    | (UInt32(message[o + 2]) << 16)
                    | (UInt32(message[o + 3]) << 24)
            }
            var a = a0
            var b = b0
            var c = c0
            var d = d0
            for i in 0..<64 {
                var f: UInt32
                var g: Int
                if i < 16 {
                    f = (b & c) | (~b & d)
                    g = i
                } else if i < 32 {
                    f = (d & b) | (~d & c)
                    g = (5 * i + 1) % 16
                } else if i < 48 {
                    f = b ^ c ^ d
                    g = (3 * i + 5) % 16
                } else {
                    f = c ^ (b | ~d)
                    g = (7 * i) % 16
                }
                f = f &+ md5Table[i] &+ m[g] &+ a
                let shifted = (f << md5Shift[i]) | (f >> (32 - md5Shift[i]))
                a = d
                d = c
                c = b
                b = b &+ shifted
            }
            a0 = a0 &+ a
            b0 = b0 &+ b
            c0 = c0 &+ c
            d0 = d0 &+ d
        }

        var out = [UInt8](repeating: 0, count: 16)
        let words = [a0, b0, c0, d0]
        for (index, value) in words.enumerated() {
            out[index * 4] = UInt8(value & 0xff)
            out[index * 4 + 1] = UInt8((value >> 8) & 0xff)
            out[index * 4 + 2] = UInt8((value >> 16) & 0xff)
            out[index * 4 + 3] = UInt8((value >> 24) & 0xff)
        }
        return out
    }

    // MARK: - 小番茄图片混淆（TomatoScramble：Gilbert 曲线 + 偏移）

    static func tomatoScramble(_ image: PixelImage, key: Double, encrypt: Bool) -> PixelImage {
        let width = image.width
        let height = image.height
        let count = width * height
        let pixels = toPixels(image)

        let offset = Int((((5.0).squareRoot() - 1) / 2 * Double(count) * key).rounded())
        let safeOffset = max(0, min(count - 1, offset))
        let loopPosition = count - safeOffset

        var positions = [Int](repeating: 0, count: count)
        var pos = 0
        if width >= height {
            gilbert2d(&positions, &pos, 0, 0, width, 0, 0, height, width)
        } else {
            gilbert2d(&positions, &pos, 0, 0, 0, height, width, 0, width)
        }

        var newPixels = [UInt32](repeating: 0, count: count)
        if encrypt {
            for i in 0..<loopPosition {
                newPixels[positions[i + safeOffset]] = pixels[positions[i]]
            }
            for i in loopPosition..<count {
                newPixels[positions[i - loopPosition]] = pixels[positions[i]]
            }
        } else {
            for i in 0..<loopPosition {
                newPixels[positions[i]] = pixels[positions[i + safeOffset]]
            }
            for i in loopPosition..<count {
                newPixels[positions[i]] = pixels[positions[i - loopPosition]]
            }
        }
        return fromPixels(newPixels, width: width, height: height)
    }

    @inline(__always)
    private static func signum(_ v: Int) -> Int {
        if v > 0 { return 1 }
        if v < 0 { return -1 }
        return 0
    }

    @inline(__always)
    private static func floorDiv2(_ v: Int) -> Int {
        if v >= 0 { return v / 2 }
        return -((-v + 1) / 2)
    }

    private static func gilbert2d(_ positions: inout [Int], _ pos: inout Int,
                                  _ x: Int, _ y: Int, _ ax: Int, _ ay: Int, _ bx: Int, _ by: Int,
                                  _ width: Int) {
        let w = abs(ax + ay)
        let h = abs(bx + by)
        let dax = signum(ax)
        let day = signum(ay)
        let dbx = signum(bx)
        let dby = signum(by)

        if h == 1 {
            var px = x
            var py = y
            for _ in 0..<w {
                positions[pos] = px + py * width
                pos += 1
                px += dax
                py += day
            }
            return
        }
        if w == 1 {
            var px = x
            var py = y
            for _ in 0..<h {
                positions[pos] = px + py * width
                pos += 1
                px += dbx
                py += dby
            }
            return
        }

        var ax2 = floorDiv2(ax)
        var ay2 = floorDiv2(ay)
        var bx2 = floorDiv2(bx)
        var by2 = floorDiv2(by)
        let w2 = abs(ax2 + ay2)
        let h2 = abs(bx2 + by2)

        if 2 * w > 3 * h {
            if (w2 & 1) == 1 && w > 2 {
                ax2 += dax
                ay2 += day
            }
            gilbert2d(&positions, &pos, x, y, ax2, ay2, bx, by, width)
            gilbert2d(&positions, &pos, x + ax2, y + ay2, ax - ax2, ay - ay2, bx, by, width)
        } else {
            if (h2 & 1) == 1 && h > 2 {
                bx2 += dbx
                by2 += dby
            }
            gilbert2d(&positions, &pos, x, y, bx2, by2, ax2, ay2, width)
            gilbert2d(&positions, &pos, x + bx2, y + by2, ax, ay, bx - bx2, by - by2, width)
            gilbert2d(&positions, &pos,
                      x + (ax - dax) + (bx2 - dbx),
                      y + (ay - day) + (by2 - dby),
                      -bx2, -by2, -(ax - ax2), -(ay - ay2), width)
        }
    }

    // MARK: - 块混淆（BlockScramble，32×32 块，输出会补边到 32 的倍数）

    static func blockScramble(_ image: PixelImage, key: String, encrypt: Bool) -> PixelImage {
        let xBlockCount = 32
        let yBlockCount = 32
        let xArray = shuffle(xBlockCount, key: key)
        let yArray = shuffle(yBlockCount, key: key)

        let width = image.width
        let height = image.height
        let newWidth = width % xBlockCount > 0 ? width + xBlockCount - width % xBlockCount : width
        let newHeight = height % yBlockCount > 0 ? height + yBlockCount - height % yBlockCount : height
        let blockWidth = newWidth / xBlockCount
        let blockHeight = newHeight / yBlockCount
        let pixels = toPixels(image)
        var newPixels = [UInt32](repeating: 0, count: newWidth * newHeight)

        for i in 0..<newWidth {
            for j in 0..<newHeight {
                var n = j
                var m = (xArray[(n / blockHeight) % xBlockCount] * blockWidth + i) % newWidth
                m = xArray[m / blockWidth] * blockWidth + m % blockWidth
                n = (yArray[(m / blockWidth) % yBlockCount] * blockHeight + n) % newHeight
                n = yArray[n / blockHeight] * blockHeight + n % blockHeight
                if encrypt {
                    newPixels[i + j * newWidth] = pixels[m % width + (n % height) * width]
                } else {
                    newPixels[m + n * newWidth] = pixels[i % width + (j % height) * width]
                }
            }
        }
        return fromPixels(newPixels, width: newWidth, height: newHeight)
    }

    // MARK: - 行像素混淆（RowPixelScramble）

    static func rowPixelScramble(_ image: PixelImage, key: String, encrypt: Bool) -> PixelImage {
        let width = image.width
        let height = image.height
        let xArray = shuffle(width, key: key)
        let pixels = toPixels(image)
        var newPixels = [UInt32](repeating: 0, count: width * height)

        for i in 0..<width {
            for j in 0..<height {
                let m = xArray[(xArray[j % width] + i) % width]
                if encrypt {
                    newPixels[i + j * width] = pixels[m + j * width]
                } else {
                    newPixels[m + j * width] = pixels[i + j * width]
                }
            }
        }
        return fromPixels(newPixels, width: width, height: height)
    }

    // MARK: - 逐像素混淆（PerPixelScramble）

    static func perPixelScramble(_ image: PixelImage, key: String, encrypt: Bool) -> PixelImage {
        let width = image.width
        let height = image.height
        let xArray = shuffle(width, key: key)
        let yArray = shuffle(height, key: key)
        let pixels = toPixels(image)
        var newPixels = [UInt32](repeating: 0, count: width * height)

        for i in 0..<width {
            for j in 0..<height {
                let m = xArray[(xArray[j % width] + i) % width]
                let n = yArray[(yArray[m % height] + j) % height]
                if encrypt {
                    newPixels[i + j * width] = pixels[m + n * width]
                } else {
                    newPixels[m + n * width] = pixels[i + j * width]
                }
            }
        }
        return fromPixels(newPixels, width: width, height: height)
    }

    // MARK: - PicEncrypt 兼容：行模式（PicEncryptRowScramble，Logistic 映射）

    static func picEncryptRowScramble(_ image: PixelImage, key: Double, encrypt: Bool) -> PixelImage {
        let width = image.width
        let height = image.height
        let pixels = toPixels(image)
        var newPixels = [UInt32](repeating: 0, count: width * height)

        let positions = logisticPositions(seed: key, count: width).positions
        let offset = (height - 1) * width
        for i in 0..<width {
            let m = positions[i]
            var j = offset
            while j >= 0 {
                if encrypt {
                    newPixels[i + j] = pixels[m + j]
                } else {
                    newPixels[m + j] = pixels[i + j]
                }
                j -= width
            }
        }
        return fromPixels(newPixels, width: width, height: height)
    }

    // MARK: - PicEncrypt 兼容：行+列模式（PicEncryptRowColumnScramble）

    static func picEncryptRowColumnScramble(_ image: PixelImage, key: Double, encrypt: Bool) -> PixelImage {
        let width = image.width
        let height = image.height
        let source = toPixels(image)
        var pixels = source
        var newPixels = source

        if encrypt {
            // 第一阶段：按行做列置换（写入 pixels）
            var x = key
            for j in 0..<height {
                let offset = j * width
                let step = logisticPositions(seed: x, count: width)
                x = step.last
                let positions = step.positions
                for i in 0..<width {
                    pixels[i + offset] = source[positions[i] + offset]
                }
            }
            // 第二阶段：按列做行置换（写入 newPixels）
            x = key
            for i in 0..<width {
                let step = logisticPositions(seed: x, count: height)
                x = step.last
                let positions = step.positions
                for j in 0..<height {
                    newPixels[i + j * width] = pixels[i + positions[j] * width]
                }
            }
        } else {
            // 第一阶段：按列做行置换（写入 pixels）
            var x = key
            for i in 0..<width {
                let step = logisticPositions(seed: x, count: height)
                x = step.last
                let positions = step.positions
                for j in 0..<height {
                    pixels[i + positions[j] * width] = source[i + j * width]
                }
            }
            // 第二阶段：按行做列置换（写入 newPixels）
            x = key
            for j in 0..<height {
                let offset = j * width
                let step = logisticPositions(seed: x, count: width)
                x = step.last
                let positions = step.positions
                for i in 0..<width {
                    newPixels[positions[i] + offset] = pixels[i + offset]
                }
            }
        }
        return fromPixels(newPixels, width: width, height: height)
    }

    // MARK: - Logistic 映射（BasePicEncryptScramble.generateLogistic / getSortedPositions）

    /// 生成 n 个 Logistic 混沌值 x_i（x_0 = seed, x_i = 3.9999999·x_{i-1}·(1−x_{i-1})），
    /// 返回按值升序排列的原始下标（稳定排序），以及最后一个混沌值。
    static func logisticPositions(seed: Double, count: Int) -> (positions: [Int], last: Double) {
        guard count > 0 else { return ([], seed) }
        var values = [Double](repeating: 0, count: count)
        var x = seed
        values[0] = x
        if count > 1 {
            for i in 1..<count {
                x = 3.9999999 * x * (1 - x)
                values[i] = x
            }
        }
        let positions = (0..<count).sorted { a, b in
            if values[a] == values[b] { return a < b }
            return values[a] < values[b]
        }
        return (positions, values[count - 1])
    }

    // MARK: - 一键解密（自动尝试 6 种方法 × 候选密钥，取最平滑的结果）

    struct OneClickResult {
        let image: PixelImage
        let method: ScrambleMethod
        let key: String
        let score: Double
    }

    /// 每种方法的候选密钥：当前输入（合法时）+ 该方法的默认密钥。
    static func candidateKeys(for method: ScrambleMethod, currentKey: String) -> [String] {
        var keys: [String] = []
        if !currentKey.isEmpty, method.validateKey(currentKey) == nil {
            keys.append(currentKey)
        }
        if method.validateKey(method.defaultKey) == nil, !keys.contains(method.defaultKey) {
            keys.append(method.defaultKey)
        }
        return keys
    }

    /// 图片“粗糙度”：相邻像素 RGB 差的平均值（越小越平滑，越像正常图片）。
    static func roughness(_ image: PixelImage) -> Double {
        let w = image.width
        let h = image.height
        guard w > 1, h > 1 else { return 0 }
        let data = image.data
        let stepX = max(1, w / 64)
        let stepY = max(1, h / 64)
        var acc = 0.0
        var count = 0.0
        var y = 0
        while y < h - 1 {
            var x = 0
            while x < w - 1 {
                let i = (y * w + x) * 4
                let r = (y * w + x + 1) * 4
                let d = ((y + 1) * w + x) * 4
                for c in 0..<3 {
                    acc += Double(abs(Int(data[i + c]) - Int(data[r + c])))
                    acc += Double(abs(Int(data[i + c]) - Int(data[d + c])))
                }
                count += 6
                x += stepX
            }
            y += stepY
        }
        return count > 0 ? acc / count : 0
    }

    /// 一键解密：遍历 6 种方法 × 候选密钥分别“解混淆”，选相邻像素最平滑的结果并返回。
    /// 总是返回最优候选（不做“未检测到”判定）。
    static func oneClickDecrypt(_ image: PixelImage, currentKey: String) -> OneClickResult? {
        var best: OneClickResult?
        for method in ScrambleMethod.allCases {
            for key in candidateKeys(for: method, currentKey: currentKey) {
                guard let decoded = scramble(image, method: method, key: key, encrypt: false) else { continue }
                let score = roughness(decoded)
                if best == nil || score < best!.score {
                    best = OneClickResult(image: decoded, method: method, key: key, score: score)
                }
            }
        }
        return best
    }
}
