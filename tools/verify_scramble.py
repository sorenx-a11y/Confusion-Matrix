#!/usr/bin/env python3
"""PicEncrypt 移植验证：

1) 把 ImageProcessor.swift 里纯 Swift 的算法抽出来，用 swiftc 编译成 /tmp/pe_harness，
   先跑 MD5 测试向量和“混淆→解混淆”往返测试；
2) 用 javac 编译 tools/picencrypt_reference 下 PicEncrypt 的原始 Java 类 + Harness.java，
   对同一张原始像素图分别跑 Java 和 Swift 的加密/解密，要求输出逐字节一致。

用法（在 WSL 里，需要 swiftc 和 javac）：
    python3 tools/verify_scramble.py
"""
from __future__ import annotations

import shutil
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "ImgDecipher" / "ImageProcessor.swift"
REF = ROOT / "tools" / "picencrypt_reference"
WORK = Path("/tmp/pe_verify")

SWIFT_BIN = Path.home() / "xtool-build" / "swift" / "usr" / "bin" / "swiftc"
SWIFTC = str(SWIFT_BIN) if SWIFT_BIN.exists() else (shutil.which("swiftc") or "swiftc")

CASES = [
    ("tomato", "0.7"),
    ("tomato", "1.23"),
    ("block", "key"),
    ("rowPixel", "key"),
    ("perPixel", "key"),
    ("picEncryptRow", "0.37"),
    ("picEncryptRowColumn", "0.61"),
]

SIZES = [(40, 30), (7, 5), (64, 64)]

HEADER = """import Foundation

struct PixelImage {
    var width: Int
    var height: Int
    var data: [UInt8]
}

enum ScrambleMethod: String, CaseIterable {
    case tomato, block, rowPixel, perPixel, picEncryptRow, picEncryptRowColumn

    var defaultKey: String {
        switch self {
        case .tomato: return "1"
        case .picEncryptRow, .picEncryptRowColumn: return "0.5"
        case .block, .rowPixel, .perPixel: return "key"
        }
    }

    func validateKey(_ key: String) -> String? {
        switch self {
        case .tomato:
            guard let v = Double(key), v > 0, v < 1.618 else { return "bad" }
            return nil
        case .picEncryptRow, .picEncryptRowColumn:
            guard let v = Double(key), v > 0, v < 1 else { return "bad" }
            return nil
        case .block, .rowPixel, .perPixel:
            return nil
        }
    }
}
"""

MAIN = r'''
// ---------- 原始像素文件读写（小端：width, height, 4 字节像素…） ----------

func readRaw(_ path: String) -> PixelImage? {
    guard let data = FileManager.default.contents(atPath: path) else { return nil }
    let bytes = [UInt8](data)
    guard bytes.count >= 8 else { return nil }
    func u32(_ o: Int) -> Int {
        Int(UInt32(bytes[o]) | (UInt32(bytes[o + 1]) << 8) | (UInt32(bytes[o + 2]) << 16) | (UInt32(bytes[o + 3]) << 24))
    }
    let w = u32(0)
    let h = u32(4)
    guard w > 0, h > 0, bytes.count >= 8 + w * h * 4 else { return nil }
    let pixelBytes = Array(bytes[8..<(8 + w * h * 4)])
    return PixelImage(width: w, height: h, data: pixelBytes)
}

func writeRaw(_ image: PixelImage, _ path: String) {
    var out = [UInt8]()
    func put32(_ v: Int) {
        out.append(UInt8(v & 0xff))
        out.append(UInt8((v >> 8) & 0xff))
        out.append(UInt8((v >> 16) & 0xff))
        out.append(UInt8((v >> 24) & 0xff))
    }
    put32(image.width)
    put32(image.height)
    out.append(contentsOf: image.data)
    FileManager.default.createFile(atPath: path, contents: Data(out))
}

func makeTestImage(_ w: Int, _ h: Int) -> PixelImage {
    var rng = SystemRandomNumberGenerator()
    _ = rng
    var state: UInt64 = 0x123456789ABCDEF
    var data = [UInt8](repeating: 0, count: w * h * 4)
    for i in 0..<data.count {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        data[i] = UInt8((state >> 33) & 0xff)
    }
    return PixelImage(width: w, height: h, data: data)
}

func croppedTopLeft(_ image: PixelImage, w: Int, h: Int) -> [UInt8] {
    var out = [UInt8](repeating: 0, count: w * h * 4)
    for y in 0..<h {
        let src = y * image.width * 4
        let dst = y * w * 4
        out.replaceSubrange(dst..<(dst + w * 4), with: image.data[src..<(src + w * 4)])
    }
    return out
}

let args = CommandLine.arguments

if args.count >= 6 {
    guard let method = ScrambleMethod(rawValue: args[1]) else { print("bad method"); exit(2) }
    let key = args[2]
    let encrypt = args[3] == "enc"
    guard let image = readRaw(args[4]) else { print("bad input"); exit(2) }
    guard let result = ImageProcessor.scramble(image, method: method, key: key, encrypt: encrypt) else { print("scramble failed"); exit(3) }
    writeRaw(result, args[5])
    exit(0)
}

// ---------- selftest ----------

var fails = 0
func check(_ ok: Bool, _ name: String) {
    if !ok { fails += 1; print("FAIL", name) } else { print("OK  ", name) }
}

func hex(_ bytes: [UInt8]) -> String {
    bytes.map { String(format: "%02x", $0) }.joined()
}

check(hex(ImageProcessor.md5(Array("abc".utf8))) == "900150983cd24fb0d6963f7d28e17f72", "md5('abc')")
check(hex(ImageProcessor.md5([])) == "d41d8cd98f00b204e9800998ecf8427e", "md5('')")

let cases: [(ScrambleMethod, String)] = [
    (.tomato, "0.7"), (.tomato, "1.23"),
    (.block, "key"), (.rowPixel, "key"), (.perPixel, "key"),
    (.picEncryptRow, "0.37"), (.picEncryptRowColumn, "0.61"),
]
for (w, h) in [(40, 30), (7, 5), (64, 64)] {
    let img = makeTestImage(w, h)
    for (method, key) in cases {
        guard let enc = ImageProcessor.scramble(img, method: method, key: key, encrypt: true),
              let back = ImageProcessor.scramble(enc, method: method, key: key, encrypt: false) else {
            check(false, "\(method.rawValue) \(w)x\(h)")
            continue
        }
        if method == .block {
            check(croppedTopLeft(back, w: w, h: h) == img.data, "block roundtrip crop \(w)x\(h)")
            // 整体应是原图平铺
            var tiled = [UInt8](repeating: 0, count: back.width * back.height * 4)
            for y in 0..<back.height {
                for x in 0..<back.width {
                    let sx = x % w, sy = y % h
                    let s = (sy * w + sx) * 4
                    let d = (y * back.width + x) * 4
                    tiled[d] = img.data[s]; tiled[d + 1] = img.data[s + 1]
                    tiled[d + 2] = img.data[s + 2]; tiled[d + 3] = img.data[s + 3]
                }
            }
            check(back.data == tiled, "block roundtrip tiled \(w)x\(h)")
        } else {
            check(back.data == img.data, "\(method.rawValue) roundtrip \(w)x\(h) key=\(key)")
        }
    }
}


// 一键解密：用平滑渐变图加密，再由 oneClickDecrypt 自动认回方法/密钥并还原
func makeSmoothImage(_ w: Int, _ h: Int) -> PixelImage {
    var data = [UInt8](repeating: 0, count: w * h * 4)
    for y in 0..<h {
        for x in 0..<w {
            let o = (y * w + x) * 4
            data[o] = UInt8((x * 5) & 0xff)
            data[o + 1] = UInt8((y * 7) & 0xff)
            data[o + 2] = UInt8(((x + y) * 3) & 0xff)
            data[o + 3] = 255
        }
    }
    return PixelImage(width: w, height: h, data: data)
}

let smooth = makeSmoothImage(48, 36)
for (method, key) in cases {
    guard let enc = ImageProcessor.scramble(smooth, method: method, key: key, encrypt: true) else {
        check(false, "oneclick enc \(method.rawValue)")
        continue
    }
    guard let r = ImageProcessor.oneClickDecrypt(enc, currentKey: key) else {
        check(false, "oneclick nil \(method.rawValue)")
        continue
    }
    if method == .block {
        let dw = r.image.width
        var cropped = [UInt8](repeating: 0, count: 48 * 36 * 4)
        for y in 0..<36 {
            let src = y * dw * 4
            let dst = y * 48 * 4
            cropped.replaceSubrange(dst..<(dst + 48 * 4), with: r.image.data[src..<(src + 48 * 4)])
        }
        check(r.method == .block && r.key == key && cropped == smooth.data, "oneclick block -> \(r.method.rawValue)/\(r.key)")
    } else {
        check(r.method == method && r.key == key && r.image.data == smooth.data, "oneclick \(method.rawValue) key=\(key) -> \(r.method.rawValue)/\(r.key)")
    }
}

print("SELFTEST FAILS:", fails)
exit(fails == 0 ? 0 : 1)
'''


def run(cmd: list[str], cwd: Path | None = None) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, cwd=str(cwd) if cwd else None, capture_output=True, text=True, timeout=600)


def build_swift_harness() -> Path:
    text = SRC.read_text(encoding="utf-8")
    start = text.index("enum ImageProcessor {")
    body = text[start:].rstrip()
    WORK.mkdir(parents=True, exist_ok=True)
    swift_src = WORK / "pe_harness.swift"
    swift_src.write_text(HEADER + "\n" + body + "\n" + MAIN, encoding="utf-8")
    out = WORK / "pe_harness"
    r = run([SWIFTC, "-O", str(swift_src), "-o", str(out)])
    if r.returncode != 0:
        print("swiftc failed:\n", r.stdout[-3000:], r.stderr[-3000:])
        sys.exit(1)
    return out


def build_java_harness() -> list[str]:
    javac = shutil.which("javac")
    if not javac:
        print("javac not found; skip Java cross-check")
        return []
    src_dir = WORK / "java_src"
    if src_dir.exists():
        shutil.rmtree(src_dir)
    pkg = src_dir / "com" / "example" / "picencrypt" / "utils"
    pkg.mkdir(parents=True)
    for java in REF.glob("*.java"):
        if java.name == "Harness.java":
            shutil.copy(java, src_dir / "Harness.java")
        else:
            shutil.copy(java, pkg / java.name)
    classes = WORK / "java_classes"
    if classes.exists():
        shutil.rmtree(classes)
    classes.mkdir(parents=True)
    sources = [str(p) for p in src_dir.rglob("*.java")]
    r = run([javac, "-encoding", "UTF-8", "-d", str(classes)] + sources)
    if r.returncode != 0:
        print("javac failed:\n", r.stderr[-3000:])
        sys.exit(1)
    return ["java", "-cp", str(classes), "Harness"]


def make_raw(path: Path, w: int, h: int, seed: int) -> None:
    state = seed
    body = bytearray()
    for _ in range(w * h * 4):
        state = (state * 6364136223846793005 + 1442695040888963407) & 0xFFFFFFFFFFFFFFFF
        body.append((state >> 33) & 0xFF)
    path.write_bytes(struct.pack("<II", w, h) + bytes(body))


def main() -> None:
    swift_bin = build_swift_harness()
    r = run([str(swift_bin)])
    print(r.stdout.strip())
    if r.returncode != 0:
        print("Swift selftest failed")
        sys.exit(1)

    java_cmd = build_java_harness()
    if not java_cmd:
        print("Swift selftest passed; Java cross-check skipped")
        return

    total = 0
    mismatches = 0
    for (w, h) in SIZES:
        raw_in = WORK / f"in_{w}x{h}.raw"
        make_raw(raw_in, w, h, seed=w * 1000 + h)
        original = raw_in.read_bytes()
        for method, key in CASES:
            java_enc = WORK / "java_enc.raw"
            swift_enc = WORK / "swift_enc.raw"
            r = run(java_cmd + [method, key, "enc", str(raw_in), str(java_enc)])
            if r.returncode != 0:
                print("java enc failed", method, key, w, h, r.stderr[-500:])
                sys.exit(1)
            r = run([str(swift_bin), method, key, "enc", str(raw_in), str(swift_enc)])
            if r.returncode != 0:
                print("swift enc failed", method, key, w, h, r.stdout, r.stderr)
                sys.exit(1)
            total += 1
            java_bytes = java_enc.read_bytes()
            swift_bytes = swift_enc.read_bytes()
            if java_bytes != swift_bytes:
                mismatches += 1
                print(f"MISMATCH enc {method} key={key} {w}x{h}")

            # 解密：以 Java 的加密结果为输入，两边都解，比较输出
            java_dec = WORK / "java_dec.raw"
            swift_dec = WORK / "swift_dec.raw"
            r = run(java_cmd + [method, key, "dec", str(java_enc), str(java_dec)])
            if r.returncode != 0:
                print("java dec failed", method, key, w, h, r.stderr[-500:])
                sys.exit(1)
            r = run([str(swift_bin), method, key, "dec", str(java_enc), str(swift_dec)])
            if r.returncode != 0:
                print("swift dec failed", method, key, w, h, r.stdout, r.stderr)
                sys.exit(1)
            total += 1
            if java_dec.read_bytes() != swift_dec.read_bytes():
                mismatches += 1
                print(f"MISMATCH dec {method} key={key} {w}x{h}")

            # 解密结果应能还原原图（块混淆是垫边后的平铺图，裁左上角比较）
            dec = swift_dec.read_bytes()
            dw, dh = struct.unpack_from("<II", dec, 0)
            dec_body = dec[8:]
            if method == "block":
                ok = True
                for y in range(h):
                    for x in range(w):
                        s = (y * w + x) * 4
                        d = (y * dw + x) * 4
                        if dec_body[d:d + 4] != original[8 + s:8 + s + 4]:
                            ok = False
                            break
                    if not ok:
                        break
                if not ok:
                    mismatches += 1
                    print(f"ROUNDTRIP FAIL block key={key} {w}x{h}")
            else:
                if dec != original:
                    mismatches += 1
                    print(f"ROUNDTRIP FAIL {method} key={key} {w}x{h}")

    print(f"Java↔Swift byte-compare: {total} runs, mismatches={mismatches}")
    if mismatches:
        sys.exit(1)
    print("ALL OK")


if __name__ == "__main__":
    main()
