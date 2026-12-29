#!/usr/bin/env bash
# 在 WSL2 (Ubuntu) 里准备“Windows 上编译 iOS 工程”的工具链，不需要 macOS / Xcode。
#
#   Swift 6.4.4 (Linux)        https://github.com/swiftlang/swift  (swift.org 官方发行)
#   xtool 1.26.0               https://github.com/xtool-org/xtool  (GitHub 19k+ stars，Linux/WSL 跨平台 Xcode 替代)
#   Darwin SDK 预编译包(可选)   https://github.com/adonm/zuko/releases/tag/xtoolsdk-v1
#                               —— 由 Xcode 26.2 的 iPhoneOS 26.2 SDK 提取，无需 Apple 账号。
#                                  愿意走官方路线时，下载 Xcode.xip 后执行：
#                                      xtool sdk install /path/to/Xcode.xip --slim
#                                  用本脚本的预编译 SDK 时不需要这一步。
#
# 用法： wsl -d <Ubuntu> -- bash /mnt/c/.../ImgDecipher/tools/setup_xtool_wsl.sh
# 说明： 全部内容装在 ~/xtool-build，不动系统目录；下面的补丁详情见 README「Windows 编译」一节。
set -euo pipefail

BASE="$HOME/xtool-build"
DOWNLOADS="$BASE/downloads"
SWIFT_VERSION="6.4.4"
SWIFT_URL="https://download.swift.org/swift-${SWIFT_VERSION}-release/ubuntu2604/swift-${SWIFT_VERSION}-RELEASE/swift-${SWIFT_VERSION}-RELEASE-ubuntu26.04.tar.gz"
XTOOL_VERSION="1.26.0"
XTOOL_URL="https://github.com/xtool-org/xtool/releases/download/${XTOOL_VERSION}/xtool-x86_64.AppImage"
SDK_URL="https://github.com/adonm/zuko/releases/download/xtoolsdk-v1/darwin-x86_64.xtoolsdk.tar.gz"
# 与 xtool 1.26.0 的 SDKBuilder.currentSDKVersion 一致
SDK_STAMP="epoch=4,darwinTools=1.1.0,oam=1.4.1"

echo "==> 1/6 安装系统依赖（需要 sudo）"
if ! dpkg -s libc6-dev >/dev/null 2>&1; then
    sudo -n apt-get update -qq
    sudo -n env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
        build-essential libncurses6 libedit2 libsqlite3-0 libcurl4t64 libxml2-16 libz3-4 pkg-config
fi

mkdir -p "$DOWNLOADS" "$BASE/bin"

echo "==> 2/6 Swift ${SWIFT_VERSION}"
if [ ! -x "$BASE/swift/usr/bin/swiftc" ]; then
    [ -s "$DOWNLOADS/swift.tar.gz" ] || curl -fL -o "$DOWNLOADS/swift.tar.gz" "$SWIFT_URL"
    mkdir -p "$BASE/swift"
    tar -xzf "$DOWNLOADS/swift.tar.gz" -C "$BASE/swift" --strip-components=1
fi
"$BASE/swift/usr/bin/swift" --version | head -1

echo "==> 3/6 xtool ${XTOOL_VERSION}"
if [ ! -x "$BASE/xtool-extracted/squashfs-root/AppRun" ]; then
    [ -s "$DOWNLOADS/xtool.AppImage" ] || curl -fL -o "$DOWNLOADS/xtool.AppImage" "$XTOOL_URL"
    chmod +x "$DOWNLOADS/xtool.AppImage"
    mkdir -p "$BASE/xtool-extracted"
    (cd "$BASE/xtool-extracted" && "$DOWNLOADS/xtool.AppImage" --appimage-extract >/dev/null)
fi
"$BASE/xtool-extracted/squashfs-root/AppRun" --version

echo "==> 4/6 Darwin SDK 预编译包 (Xcode 26.2 / iPhoneOS 26.2)"
if [ ! -d "$BASE/sdk/darwin-x86_64.xtoolsdk" ]; then
    [ -s "$DOWNLOADS/darwin.xtoolsdk.tar.gz" ] || curl -fL -o "$DOWNLOADS/darwin.xtoolsdk.tar.gz" "$SDK_URL"
    mkdir -p "$BASE/sdk"
    tar -xzf "$DOWNLOADS/darwin.xtoolsdk.tar.gz" -C "$BASE/sdk" 2>/dev/null || true
fi

echo "==> 5/6 安装 SDK 到 SwiftPM 并套用兼容补丁"
DEST="$HOME/.swiftpm/swift-sdks/darwin.artifactbundle"
mkdir -p "$(dirname "$DEST")"
if [ ! -d "$DEST" ]; then
    cp -a "$BASE/sdk/darwin-x86_64.xtoolsdk" "$DEST"
fi
# (a) 版本戳：让 xtool 1.26 认为 SDK 是最新的，不再索要 Xcode.xip
printf '%s' "$SDK_STAMP" > "$DEST/darwin-sdk-version.txt"
# (b) 旧版 SDK 包缺 toolset-swb.json（xtool 1.26 的 Swift Build 路径需要；native 路径也会读取）
if [ ! -f "$DEST/toolset-swb.json" ]; then
    cat > "$DEST/toolset-swb.json" <<'EOF'
{
    "schemaVersion": "1.0",
    "rootPath": "toolset/bin",
    "linker": {
        "path": "ld64.lld"
    },
    "librarian": {
        "path": "llvm-lib"
    },
    "swiftCompiler": {
        "extraCLIOptions": [
            "-Xfrontend", "-enable-cross-import-overlays"
        ]
    }
}
EOF
fi
# (c) SDK 里的 clang 头文件来自 Xcode 26.2，与 Swift 6.4.4 的 clang 前端不匹配
#     （arm_neon.h 会报 __builtin_neon 常量错误），换成工具链自带的同版本头文件。
SDK_INCLUDE="$DEST/Developer/Toolchains/XcodeDefault.xctoolchain/usr/lib/swift/clang/include"
if [ -d "$BASE/swift/usr/lib/swift/clang/include" ]; then
    rm -rf "$SDK_INCLUDE"
    cp -a "$BASE/swift/usr/lib/swift/clang/include" "$SDK_INCLUDE"
fi

# (d) 版本 shim：xtool 1.26 发现 Swift >= 6.4 会走 Swift Build 路径，而 Swift Build 需要
#     platform Info.plist（旧 SDK 包里没有）。让 xtool 认为 Swift 是 6.3，走原生 SwiftPM 路径。
#     实际编译仍然由 Swift 6.4.4 完成。
cat > "$BASE/bin/swift" <<'EOF'
#!/usr/bin/env bash
if [ "${1:-}" = "--version" ]; then
    echo "Swift version 6.3.9 (swift-6.3.9-RELEASE)"
    echo "Target: x86_64-unknown-linux-gnu"
    exit 0
fi
exec "$HOME/xtool-build/swift/usr/bin/swift" "$@"
EOF
chmod +x "$BASE/bin/swift"

export PATH="$BASE/bin:$BASE/swift/usr/bin:$PATH"
swift sdk list | grep -qx darwin && echo "Darwin SDK 已注册为: darwin"
echo "==> 6/6 完成。接下来运行: tools/build_with_xtool.sh -c release --ipa"
