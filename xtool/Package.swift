// swift-tools-version: 6.0

import PackageDescription

// xtool 用的 SwiftPM 包装工程：把 iOS App 的源码原样编成 .app / .ipa。
// 源码通过 `tools/build_with_xtool.sh` 从 ../ImgDecipher/ImgDecipher 同步到 Sources/ImgDecipher。
let package = Package(
    name: "ImgDecipher",
    platforms: [
        // iOS 26：使用 Liquid Glass API（glassEffect / GlassEffectContainer / .glass 按钮样式）
        .iOS("26.0"),
    ],
    products: [
        .library(
            name: "ImgDecipher",
            targets: ["ImgDecipher"]
        ),
    ],
    targets: [
        .target(
            name: "ImgDecipher"
        ),
    ],
    // 与 Xcode 工程的 SWIFT_VERSION = 5.0 保持一致
    swiftLanguageModes: [.v5]
)
