import SwiftUI
import UIKit

// MARK: - 深色渐变背景（为液态玻璃提供可折射的底色）

struct AppBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color.black,
                    Color(white: 0.07),
                    Color.black,
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Circle()
                .fill(Color.white.opacity(0.10))
                .frame(width: 380, height: 380)
                .blur(radius: 120)
                .offset(x: 130, y: -280)
            Circle()
                .fill(Color.white.opacity(0.08))
                .frame(width: 340, height: 340)
                .blur(radius: 120)
                .offset(x: -150, y: 300)
        }
        .ignoresSafeArea()
    }
}

// MARK: - 棋盘格透明背景

struct CheckerboardBackground: View {
    var tile: CGFloat = 14

    var body: some View {
        Canvas { context, size in
            let cols = Int(ceil(size.width / tile))
            let rows = Int(ceil(size.height / tile))
            for row in 0..<rows {
                for col in 0..<cols where (row + col) % 2 == 0 {
                    let rect = CGRect(
                        x: CGFloat(col) * tile,
                        y: CGFloat(row) * tile,
                        width: tile,
                        height: tile
                    )
                    context.fill(Path(rect), with: .color(Color.white.opacity(0.07)))
                }
            }
        }
        .background(Color.white.opacity(0.03))
    }
}

// MARK: - 液态玻璃操作按钮

struct ActionTileLabel: View {
    let title: String
    let systemImage: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.system(size: 21, weight: .semibold))
            Text(title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .foregroundStyle(Color.white)
    }
}

struct ActionTile: View {
    let title: String
    let systemImage: String
    var isDisabled: Bool = false
    let action: () -> Void

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
    }

    var body: some View {
        Button(action: action) {
            ActionTileLabel(title: title, systemImage: systemImage)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: shape)
        .contentShape(shape)
        .opacity(isDisabled ? 0.4 : 1)
        .disabled(isDisabled)
    }
}

// MARK: - 宽玻璃按钮（一键解密 / 一键还原 等）

struct WideGlassButton: View {
    let title: String
    let systemImage: String
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                Text(title)
            }
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.glass)
        .controlSize(.large)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.4 : 1)
    }
}

// MARK: - 下拉选择（用 Menu 自己画，切换语言后文字能立即刷新）

/// 混淆方法下拉菜单：显示当前方法，点开列出 6 种方法（文字按当前语言）。
struct MethodMenu: View {
    @EnvironmentObject private var loc: Localization
    let selection: ScrambleMethod
    let onSelect: (ScrambleMethod) -> Void

    var body: some View {
        Menu {
            ForEach(ScrambleMethod.allCases) { item in
                Button {
                    onSelect(item)
                } label: {
                    if item == selection {
                        Label(item.title, systemImage: "checkmark")
                    } else {
                        Text(item.title)
                    }
                }
            }
        } label: {
            HStack(spacing: 5) {
                Text(selection.title)
                    .foregroundStyle(.white)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
    }
}

/// 显示语言下拉菜单：当前语言名称 + 5 种语言列表。
struct LanguageMenu: View {
    @EnvironmentObject private var loc: Localization

    var body: some View {
        Menu {
            ForEach(AppLanguage.allCases) { language in
                Button {
                    loc.language = language
                } label: {
                    if language == loc.current {
                        Label(language.nativeName, systemImage: "checkmark")
                    } else {
                        Text(language.nativeName)
                    }
                }
            }
        } label: {
            HStack(spacing: 5) {
                Text(loc.current.nativeName)
                    .foregroundStyle(.white)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
    }
}
