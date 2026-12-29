import SwiftUI

/// 根视图：
/// 1) 首次启动且未选过语言 → 语言选择页（5 种语言）；
/// 2) 选完语言后 → 免费声明提示（“此软件纯属免费，请勿上当受骗”）；
/// 3) 之后 → 底部导览：首页 / 设置 / 关于。
struct RootView: View {
    @StateObject private var loc = Localization.shared
    @AppStorage("seenFreeNotice") private var seenFreeNotice = false

    var body: some View {
        Group {
            if loc.language == nil {
                LanguagePickerView()
            } else if !seenFreeNotice {
                FreeNoticeView {
                    seenFreeNotice = true
                }
            } else {
                TabView {
                    Tab(L("tab.home"), systemImage: "house") {
                        ContentView()
                    }
                    Tab(L("tab.gallery"), systemImage: "photo.stack") {
                        GalleryView()
                    }
                    Tab(L("tab.settings"), systemImage: "gearshape") {
                        SettingsView()
                    }
                    Tab(L("tab.about"), systemImage: "info.circle") {
                        AboutView()
                    }
                }
            }
        }
        .environmentObject(loc)
        .tint(.white)
        .preferredColorScheme(.dark)
    }
}

/// 首次启动的语言选择页（5 种语言，选择后立即继续）。
struct LanguagePickerView: View {
    @EnvironmentObject private var loc: Localization

    var body: some View {
        ZStack {
            AppBackground()

            VStack(spacing: 22) {
                Spacer()

                VStack(spacing: 10) {
                    Image(systemName: "globe")
                        .font(.system(size: 46, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("Language · 语言 · 言語 · 언어")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text("Choose your language · 选择语言 · 選擇語言 · 言語を選択 · 언어 선택")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.6))
                        .multilineTextAlignment(.center)
                }

                VStack(spacing: 12) {
                    ForEach(AppLanguage.allCases) { language in
                        Button {
                            loc.language = language
                        } label: {
                            HStack {
                                Text(language.nativeName)
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.6))
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 16)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .glassEffect(
                            .regular.interactive(),
                            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                        )
                    }
                }

                Spacer()
            }
            .padding(.horizontal, 24)
        }
    }
}

/// 首次启动的第二个提示：此软件纯属免费，请勿上当受骗（按当前语言显示）。
struct FreeNoticeView: View {
    @EnvironmentObject private var loc: Localization
    let onContinue: () -> Void

    var body: some View {
        ZStack {
            AppBackground()

            VStack(spacing: 20) {
                Spacer()

                VStack(spacing: 14) {
                    Image(systemName: "hand.raised.fill")
                        .font(.system(size: 44, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(L("notice.title"))
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.white)
                    Text(L("notice.body"))
                        .font(.body.weight(.medium))
                        .foregroundStyle(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 22)
                .padding(.vertical, 30)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                Button(action: onContinue) {
                    Text(L("notice.ok"))
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.glass)
                .controlSize(.large)

                Spacer()
            }
            .padding(.horizontal, 24)
        }
    }
}
