# 混淆图解密（ImgDecipher）

**关键词：混淆图解密、图片混淆、图片解混淆、图片解密、混淆解密、PicEncrypt、小番茄图片混淆、iOS、SwiftUI、Liquid Glass**

项目地址：<https://github.com/sorenx-a11y/Confusion-Matrix> ｜ 版本：1.0.0

一个 iOS App（SwiftUI，**iOS 26+**，Liquid Glass 界面，**只有黑白配色**），算法移植自 **[jiarandiana0307/PicEncrypt](https://github.com/jiarandiana0307/PicEncrypt)** 的 6 种图片像素混淆方法。
底部导览依次是 **首页 / 软件图库 / 设置 / 关于**。首页操作区：**一键解密**、**一键还原**（批量）；**解混淆 / 混淆 / 旋转 180° / 还原 / 存到相册**；以及 **一键保存到图库**。
支持 **简体中文 / 繁體中文 / English / 日本語 / 한국어** 5 种语言。

- **首次启动流程**：① 语言选择页（5 种语言，选完立即继续）→ ② 免费声明提示「此软件纯属免费，请勿上当受骗。」（点“我知道了”继续）→ ③ 进入首页。语言可在“设置”里随时更改。
- 底部导览（TabView）：**首页** = 解密主界面；**软件图库** = App 自己的图库（保存到这里的结果，内容重复的不会重复保存）；**设置** = 显示语言、默认混淆方法与默认密钥（与首页共用，修改后立即生效，可“恢复默认值”）；**关于** = 说明算法来源（基于 PicEncrypt 的 6 种算法及实现细节），并附上项目地址 <https://github.com/sorenx-a11y/Confusion-Matrix> 与版本号 1.0.0。
- 支持一次导入多张图片（相册最多 50 张、文件可多选）；缩略条点选切换，每张图独立保留状态。
- 上方玻璃面板选择 **混淆方法**（6 种）和填 **密钥**（不同方法密钥取值不同，见下表）。
- 纯本地处理，无网络请求、无第三方依赖；识别不了图片时会把“当前图”原样保留。
- **一键解密**：用当前选定好的方法与密钥，一次对已导入的所有图片各做一次解混淆（配置由你手动选择，与单张“解混淆”一致）。
- **一键还原**：一次把所有已导入图片恢复为刚导入时的原图。
- **旋转 180°**：把当前选中图片的方向反转 180°。
- **一键保存到图库**：把**所有已导入图片**（解密/处理后的当前结果）一次性存进 App 自己的“软件图库”；同样的图片（内容哈希相同）会被自动跳过，不会重复保存。
- 算法与原 Java 实现逐字节一致（见“验证”）。

## 界面与四个按钮

| 按钮 | 作用 |
| --- | --- |
| **解混淆** | 用当前方法 + 密钥对“当前图”做一次反向置换（解密） |
| **混淆** | 用当前方法 + 密钥对“当前图”做一次正向置换（加密） |
| **还原** | 把“当前图”恢复为刚导入时的原图（丢弃之前的所有混淆/解混淆结果） |
| **保存相册** | 把“当前图”写入系统相册（需相册写入权限） |

与 PicEncrypt 一致：**混淆一次 → 再点一次解混淆就还原**；同理，解混淆一次后再点混淆也回到之前的样子。
每点一次都会在上一次的结果上继续处理（不是每次都从原图开始）。“还原”才是回到导入时的原图。

顶栏右侧：从相册选图（多选）、从文件导入（多选）。预览卡片右上角显示 `当前序号 / 总张数`，处理中显示转圈。界面配色只有黑、白、灰：背景为黑底 + 白色柔光，玻璃按钮、文字、图标全部为白色系。

## 一键解密（批量）

「一键解密」按钮位于首页操作区顶部。**配置由你自己选**：先选好混淆方法和密钥，再点“一键解密”，App 会用这套方法 + 密钥**对已导入的所有图片各做一次解混淆**（每张图处理的是它当前的图），效果与逐张点“解混淆”完全一致。

- 多张图一次处理完；缩略条和预览上会出现转圈，处理完逐张更新。
- 密钥不合法时会弹出当前方法对应的密钥提示，不会处理。
- 只按选定的方法与密钥解密；被别的方法/密钥混淆的图片，需要换成对应配置再点。

## 一键还原 / 旋转 180° / 软件图库

- **一键还原**：把所有已导入图片一次恢复为刚导入时的原图（逐张恢复请用“还原”）。
- **旋转 180°**：当前选中图片的“当前图”整体旋转 180°（像素倒序，宽高不变）。
- **一键保存到图库**：把**所有已导入图片**的当前结果一次性保存到 App 自己的图库（重复的自动跳过，提示里会给出保存数和跳过数）。图库存放在 App 沙盒 `Application Support/SoftwareGallery/*.png`，在“软件图库”页以网格展示（**一排 5 张**）；点开后是大图查看器，**左右滑动可切换上一张/下一张**（顶部显示当前序号/总数），底部可保存到系统相册或删除。
- **去重**：保存前用纯 Swift MD5 计算 PNG 内容哈希，与图库里已有图片比较——已存在时不再保存，并提示“这张照片已在软件图库中”。每次启动加载图库时也会按哈希去重，历史遗留的重复文件会被自动清理（每组只保留最新的一份）。

## 6 种混淆方法与密钥

| 方法（枚举名） | 密钥取值 | 说明 |
| --- | --- | --- |
| 小番茄图片混淆（`tomato`） | 大于 0、小于 1.618 的小数 | Gilbert 二维曲线遍历（任意宽高）+ 按 `round(0.618·N·key)` 偏移环移 |
| 块混淆（`block`） | 任意字符串 | 32×32 个块，MD5 密钥置换块顺序；**输出会补边到 32 的倍数**（如 40×30 → 64×32） |
| 行像素混淆（`rowPixel`） | 任意字符串 | 每行内按密钥对列做置换 |
| 逐像素混淆（`perPixel`） | 任意字符串 | 行、列同时按密钥置换 |
| PicEncrypt 行模式（`picEncryptRow`） | 大于 0、小于 1 的小数 | Logistic 混沌序列（x←3.9999999·x·(1−x)）排序后做列置换 |
| PicEncrypt 行+列模式（`picEncryptRowColumn`） | 大于 0、小于 1 的小数 | Logistic 序列对行、列各置换一次（先列后行） |

- 字符串密钥方法用 `MD5(key + i)` 的十六进制前 7 位作为 Fisher–Yates 的随机源（与 Java 版完全一致）。
- 想还原一张用 PicEncrypt 混淆过的图：**必须选择相同的方法和相同的密钥**，然后点“解混淆”。
- 块混淆加密后尺寸变大；解混淆得到的是补边尺寸的图（原图内容在原位、其余是平铺的重复），想看原尺寸原图请点“还原”。

## 算法移植说明

- 原 Java 实现直接操作 `int[]` 像素（ARGB 值），只做置换、不改颜色数值。本 App 在 `PixelImage`（sRGB、非预乘 RGBA8）上把每个 4 字节像素打包成 `UInt32` 后做同样的置换再写回。
- MD5 为纯 Swift 实现（RFC 1321），不依赖 CryptoKit，便于在 Linux 上做对照测试。
- Logistic 排序使用稳定排序（值相同按原下标），与 Java `Arrays.sort` 行为一致。
- 输出尺寸：除块混淆外都与输入相同；块混淆按 Java 原逻辑补边。

## 验证

`tools/verify_scramble.py`：

1. 抽取 `ImageProcessor.swift` 中纯 Swift 的算法，用 `swiftc` 编译成 Linux 测试程序，先跑 MD5 测试向量和“混淆 → 解混淆”往返（3 种尺寸 × 7 组方法/密钥，含块混淆裁切与平铺校验）；
2. 用 `javac` 编译 `tools/picencrypt_reference/` 里 **PicEncrypt 原始 Java 类**（MIT，见 `LICENSE-PicEncrypt`）和 `Harness.java`，对同一批随机像素图分别运行 Java 与 Swift 的加密/解密，要求输出逐字节一致。

本机实测结果（WSL，Swift 6.4.4 + OpenJDK 25）：

```
OK   md5('abc')
OK   md5('')
OK   tomato / block / rowPixel / perPixel / picEncryptRow / picEncryptRowColumn roundtrip 40x30 / 7x5 / 64x64
SELFTEST FAILS: 0
Java↔Swift byte-compare: 42 runs, mismatches=0
ALL OK
```

用法（在 WSL 里，需要 swiftc 与 javac）：

```bash
python3 tools/verify_scramble.py
```

## 构建

环境：macOS + Xcode 26 或更新（`IPHONEOS_DEPLOYMENT_TARGET = 26.0`，真机需 iOS 26+）。工程为脚本生成的经典 pbxproj（`objectVersion = 56`）。打开 `ImgDecipher.xcodeproj`，选择 Team，把 Bundle ID `com.example.imgdecipher` 改成自己的即可运行。

### 在 Windows 上编译（WSL + xtool，已实测编出 IPA）

本机是 Windows 11 + WSL2（Ubuntu 26.04）。使用 GitHub 项目 **[xtool](https://github.com/xtool-org/xtool) 1.26.0** + Swift 6.4.4 Linux 工具链 + 预编译 Darwin SDK（[adonm/zuko · xtoolsdk-v1](https://github.com/adonm/zuko/releases/tag/xtoolsdk-v1)，由 Xcode 26.2 的 iPhoneOS 26.2 SDK 提取）。

```powershell
wsl -d vphone-make -- bash /mnt/c/Users/tzx/Documents/deepseek-harness/default-workspace/ImgDecipher/tools/setup_xtool_wsl.sh
wsl -d vphone-make -- bash /mnt/c/Users/tzx/Documents/deepseek-harness/default-workspace/ImgDecipher/tools/build_with_xtool.sh -c release --ipa
```

- `setup_xtool_wsl.sh` 幂等：安装 Swift 6.4.4、xtool 1.26.0、预编译 SDK，并套用四处兼容补丁（SDK 版本戳、`toolset-swb.json`、用工具链自带 clang 头替换 SDK 里的旧 clang 头、`swift --version` 版本垫片让 xtool 走原生 SwiftPM 路径）。
- `build_with_xtool.sh` 把 `ImgDecipher/*.swift` 同步到 `xtool/Sources/ImgDecipher/` 后调用 `xtool dev build "$@"`。
- 最新实测：`Build complete! (95.50s)`，产物 `build/ImgDecipher-unsigned.ipa`（约 3.1 MB，`Mach-O 64-bit arm64`，`CFBundleDisplayName=混淆解密`，`MinimumOSVersion=26.0`）。
- 该 IPA **未签名**，普通未越狱 iPhone 不能直接安装；真机安装需要 Apple 账号签名（如 `xtool auth` + `xtool dev run`）或自行重签。界面未在真机/模拟器上实际运行验证过。

## 项目结构

```
ImgDecipher/
├── ImgDecipher.xcodeproj/          # Xcode 工程（tools/gen_xcodeproj.py 生成）
├── ImgDecipher/                    # App 源码（12 个 Swift 文件 + Assets）
│   ├── ImgDecipherApp.swift        # @main 入口
│   ├── Models.swift                # ScrambleMethod（6 种方法、密钥校验与默认值）
│   ├── PixelImage.swift            # UIImage ⇄ RGBA8 位图、EXIF 方向归一化
│   ├── ImageProcessor.swift        # PicEncrypt 6 种算法 + 纯 Swift MD5
│   ├── ImagePipeline.swift         # 多图状态：原图 / 当前图；混淆、解混淆、还原
│   ├── Components.swift            # 渐变背景、棋盘格、玻璃按钮
│   ├── ShareableImage.swift        # PNG 分享（当前界面未使用，保留供扩展）
│   ├── ContentView.swift           # 首页：预览、方法与密钥、四个按钮、多图缩略条、导入/保存
│   ├── Localization.swift          # 5 种语言的字符串表 + AppInfo（版本 / 项目地址）
│   ├── RootView.swift              # 首次启动语言选择 → 免费声明 → 底部导览 首页/设置/关于
│   ├── SettingsView.swift          # 设置页：显示语言、默认方法与默认密钥
│   ├── AboutView.swift             # 关于页：算法来源与说明
│   └── Assets.xcassets/            # AppIcon + 白色 AccentColor
├── xtool/                          # WSL/Windows 编译用 SwiftPM 包装工程
├── build/ImgDecipher-unsigned.ipa  # 未签名 IPA
├── tools/
│   ├── setup_xtool_wsl.sh / build_with_xtool.sh
│   ├── verify_scramble.py          # Swift 往返测试 + Java↔Swift 逐字节对比
│   ├── picencrypt_reference/       # PicEncrypt 原始 Java 类（MIT）+ Harness.java + LICENSE
│   ├── make_assets.py              # 生成 AppIcon
│   └── gen_xcodeproj.py            # 重新生成 .xcodeproj 与 scheme
└── README.md
```

## 已知限制

- 按需求首页只保留四个按钮；PicEncrypt 原版里的“旋转 180°”“清空”和每张缩略图右侧的单图专属按钮没有做。
- 底部导览只有 首页 / 设置 / 关于 三项；配色只有黑白（没有彩色强调色）。
- 多张图导入后，四个按钮只作用于**当前选中的那张图**（先在缩略条里点选）。
- 块混淆的加密结果会补边到 32 的倍数；这是 Java 原实现的特性。
- 依赖 iOS 26 的液态玻璃 API，最低系统 iOS 26.0。
- 本地化是内置字符串表（非系统 Localizable.strings），应用桌面名称仍是中文“混淆解密”。
