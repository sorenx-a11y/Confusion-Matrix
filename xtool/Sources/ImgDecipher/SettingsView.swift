import SwiftUI

/// 设置页：显示语言、默认混淆方法与默认密钥（默认方法与密钥和首页共用存储）。
struct SettingsView: View {
    @EnvironmentObject private var loc: Localization
    @AppStorage("scrambleMethod") private var methodRaw: String = ScrambleMethod.tomato.rawValue
    @AppStorage("scrambleKey") private var keyText: String = ScrambleMethod.tomato.defaultKey

    private var method: ScrambleMethod {
        ScrambleMethod(rawValue: methodRaw) ?? .tomato
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()

                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Text(L("settings.language"))
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.8))
                                Spacer()
                                Picker(L("settings.language"), selection: Binding(
                                    get: { loc.language ?? .zhHans },
                                    set: { loc.language = $0 }
                                )) {
                                    ForEach(AppLanguage.allCases) { language in
                                        Text(language.nativeName).tag(language)
                                    }
                                }
                                .pickerStyle(.menu)
                                .labelsHidden()
                                .tint(.white)
                            }

                            Divider()
                                .overlay(Color.white.opacity(0.15))

                            HStack {
                                Text(L("settings.defaultMethod"))
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.8))
                                Spacer()
                                Picker(L("settings.defaultMethod"), selection: Binding(
                                    get: { method },
                                    set: { newValue in
                                        methodRaw = newValue.rawValue
                                        if newValue.validateKey(keyText) != nil {
                                            keyText = newValue.defaultKey
                                        }
                                    }
                                )) {
                                    ForEach(ScrambleMethod.allCases) { item in
                                        Text(item.title).tag(item)
                                    }
                                }
                                .pickerStyle(.menu)
                                .labelsHidden()
                                .tint(.white)
                            }

                            HStack(spacing: 10) {
                                Text(L("settings.defaultKey"))
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.8))
                                Spacer()
                                TextField(L("key.placeholder"), text: $keyText)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .font(.body.monospaced())
                                    .multilineTextAlignment(.trailing)
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .background(
                                        Color.white.opacity(0.10),
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(Color.white.opacity(0.15), lineWidth: 1)
                                    )
                                    .frame(maxWidth: 190)
                            }

                            Text(method.keyHint)
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.6))
                        }
                        .padding(14)
                        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                        Button {
                            methodRaw = ScrambleMethod.tomato.rawValue
                            keyText = ScrambleMethod.tomato.defaultKey
                        } label: {
                            Label(L("settings.reset"), systemImage: "arrow.counterclockwise")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.glass)
                        .controlSize(.large)

                        Text(L("settings.sharedNote"))
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .padding(.bottom, 30)
                }
                .scrollEdgeEffectStyle(.soft, for: .top)
                .scrollEdgeEffectStyle(.soft, for: .bottom)
            }
            .navigationTitle(L("settings.title"))
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
