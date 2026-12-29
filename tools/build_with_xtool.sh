#!/usr/bin/env bash
# 在 Windows 的 WSL2 里用 xtool 编译 ImgDecipher（iOS App）。
#
# 前置：先运行一次 tools/setup_xtool_wsl.sh
# 用法：
#   wsl -d <Ubuntu> -- bash /mnt/c/.../ImgDecipher/tools/build_with_xtool.sh            # debug .app
#   wsl -d <Ubuntu> -- bash /mnt/c/.../ImgDecipher/tools/build_with_xtool.sh -c release --ipa
#
# 产物： ./xtool/xtool/ImgDecipher.app（或 ImgDecipher.ipa）
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
XTOOL_DIR="$ROOT/xtool"
SRC_DIR="$ROOT/ImgDecipher"
BASE="$HOME/xtool-build"

export PATH="$BASE/bin:$BASE/swift/usr/bin:$PATH"

if [ ! -x "$BASE/xtool-extracted/squashfs-root/AppRun" ]; then
    echo "未找到 xtool，请先运行 tools/setup_xtool_wsl.sh" >&2
    exit 1
fi

# 同步 App 源码到 xtool 包装工程（Xcode 工程仍是唯一的源码来源）
mkdir -p "$XTOOL_DIR/Sources/ImgDecipher"
rm -f "$XTOOL_DIR/Sources/ImgDecipher"/*.swift
cp "$SRC_DIR"/*.swift "$XTOOL_DIR/Sources/ImgDecipher/"
cp "$SRC_DIR/Assets.xcassets/AppIcon.appiconset/AppIcon.png" "$XTOOL_DIR/AppIcon.png"

cd "$XTOOL_DIR"
"$BASE/xtool-extracted/squashfs-root/AppRun" dev build "$@"
