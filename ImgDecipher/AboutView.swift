import SwiftUI

/// 关于页：说明本 App 基于什么算法实现（按当前语言显示）。
struct AboutView: View {
    @EnvironmentObject private var loc: Localization

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()

                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(spacing: 10) {
                            Image(systemName: "lock.rotation")
                                .font(.system(size: 40, weight: .semibold))
                                .foregroundStyle(.white)
                            Text(L("app.title"))
                                .font(.title2.weight(.bold))
                                .foregroundStyle(.white)
                            Text(L("about.version"))
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.6))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 22)
                        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                        card(title: L("about.project.title")) {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text(L("about.project.version"))
                                    Spacer()
                                    Text(AppInfo.version)
                                        .monospacedDigit()
                                }
                                HStack {
                                    Text(L("about.project.url"))
                                    Spacer()
                                    Link(destination: AppInfo.projectURL) {
                                        HStack(spacing: 4) {
                                            Text(AppInfo.projectURLText)
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.6)
                                            Image(systemName: "arrow.up.right.square")
                                        }
                                        .foregroundStyle(.white)
                                    }
                                }
                            }
                        }

                        card(title: L("about.algo.title")) {
                            Text(L("about.algo.body"))
                        }

                        card(title: L("about.methods.title")) {
                            VStack(alignment: .leading, spacing: 8) {
                                bullet(L("about.method.1"))
                                bullet(L("about.method.2"))
                                bullet(L("about.method.3"))
                                bullet(L("about.method.4"))
                                bullet(L("about.method.5"))
                                bullet(L("about.method.6"))
                            }
                        }

                        card(title: L("about.impl.title")) {
                            VStack(alignment: .leading, spacing: 8) {
                                bullet(L("about.impl.1"))
                                bullet(L("about.impl.2"))
                                bullet(L("about.impl.3"))
                                bullet(L("about.impl.4"))
                            }
                        }

                        card(title: L("about.tip.title")) {
                            Text(L("about.tip.body"))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .padding(.bottom, 30)
                }
                .scrollEdgeEffectStyle(.soft, for: .top)
                .scrollEdgeEffectStyle(.soft, for: .bottom)
            }
            .navigationTitle(L("about.title"))
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func card<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white.opacity(0.8))
            content()
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.88))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("•")
                .foregroundStyle(.white.opacity(0.7))
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
