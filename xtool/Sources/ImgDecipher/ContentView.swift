import SwiftUI
import UIKit
import PhotosUI
import Photos
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var pipeline = ImagePipeline()
    @EnvironmentObject private var loc: Localization
    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var showFileImporter = false
    @State private var toastMessage: String?
    @State private var toastTask: Task<Void, Never>?
    @State private var isImporting = false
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
                    VStack(spacing: 18) {
                        previewCard
                        if pipeline.hasImage {
                            methodPanel
                            actionGrid
                            if pipeline.documents.count > 1 {
                                documentsStrip
                            }
                        } else {
                            emptyState
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .padding(.bottom, 30)
                }
                .scrollEdgeEffectStyle(.soft, for: .top)
                .scrollEdgeEffectStyle(.soft, for: .bottom)

                if isImporting {
                    importingOverlay
                }
            }
            .navigationTitle(L("app.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    PhotosPicker(
                        selection: $pickerItems,
                        maxSelectionCount: 50,
                        matching: .images,
                        photoLibrary: .shared()
                    ) {
                        Image(systemName: "photo.on.rectangle.angled")
                    }
                    .accessibilityLabel(L("a11y.photoPick"))

                    Button {
                        showFileImporter = true
                    } label: {
                        Image(systemName: "folder")
                    }
                    .accessibilityLabel(L("a11y.filePick"))
                }
            }
            .fileImporter(
                isPresented: $showFileImporter,
                allowedContentTypes: [.image],
                allowsMultipleSelection: true
            ) { result in
                handleFileImport(result)
            }
            .onChange(of: pickerItems) { _, newItems in
                guard !newItems.isEmpty else { return }
                let items = newItems
                pickerItems = []
                Task {
                    await handlePickedItems(items)
                }
            }
            .onChange(of: methodRaw) { _, _ in
                if method.validateKey(keyText) != nil {
                    keyText = method.defaultKey
                }
            }
            .alert(L("alert.title"), isPresented: alertBinding) {
                Button(L("alert.ok"), role: .cancel) {
                    pipeline.errorMessage = nil
                }
            } message: {
                Text(pipeline.errorMessage ?? "")
            }
            .overlay(alignment: .bottom) {
                if let message = toastMessage {
                    Text(message)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .glassEffect(.regular, in: Capsule())
                        .padding(.bottom, 18)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - 预览区

    private var previewCard: some View {
        ZStack {
            CheckerboardBackground()

            if let image = pipeline.currentImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(6)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "photo.badge.plus")
                        .font(.system(size: 46))
                        .foregroundStyle(.white.opacity(0.75))
                    Text(L("home.noImage"))
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text(L("home.emptyHint"))
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 30)
                }
            }

            if pipeline.isProcessing {
                Color.black.opacity(0.28)
                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.2)
            }

            if pipeline.hasImage {
                VStack {
                    HStack {
                        Spacer()
                        if let doc = pipeline.currentDocument,
                           let index = pipeline.documents.firstIndex(where: { $0.id == doc.id }) {
                            Text("\(index + 1) / \(pipeline.documents.count)")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .glassEffect(.regular, in: Capsule())
                        }
                    }
                    Spacer()
                }
                .padding(12)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 330)
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.35), radius: 24, x: 0, y: 12)
    }

    // MARK: - 方法 / 密钥

    private var methodPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(L("common.method"))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.8))
                Spacer()
                MethodMenu(selection: method) { newValue in
                    methodRaw = newValue.rawValue
                }
            }

            HStack(spacing: 10) {
                Text(L("common.key"))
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
    }

    // MARK: - 一键解密 / 一键还原 + 操作按钮

    private var actionGrid: some View {
        let busy = pipeline.isProcessing
        return VStack(spacing: 10) {
            HStack(spacing: 10) {
                WideGlassButton(title: L("btn.oneClick"), systemImage: "wand.and.stars", isDisabled: busy) {
                    runOneClick()
                }
                WideGlassButton(title: L("btn.restoreAll"), systemImage: "arrow.counterclockwise.circle") {
                    let count = pipeline.documents.count
                    pipeline.restoreAll()
                    showToast(LF("toast.restoredAll", count))
                }
            }

            GlassEffectContainer(spacing: 10) {
                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 10),
                        GridItem(.flexible(), spacing: 10),
                    ],
                    spacing: 10
                ) {
                    ActionTile(title: L("btn.deobfuscate"), systemImage: "lock.open", isDisabled: busy) {
                        runScramble(encrypt: false)
                    }
                    ActionTile(title: L("btn.obfuscate"), systemImage: "lock", isDisabled: busy) {
                        runScramble(encrypt: true)
                    }
                    ActionTile(title: L("btn.rotate"), systemImage: "rotate.right", isDisabled: busy) {
                        runRotate()
                    }
                    ActionTile(title: L("btn.restore"), systemImage: "arrow.counterclockwise") {
                        pipeline.restore()
                        showToast(L("toast.restored"))
                    }
                    ActionTile(title: L("btn.save"), systemImage: "square.and.arrow.down") {
                        saveResult()
                    }
                    ActionTile(title: L("btn.downloadAll"), systemImage: "tray.and.arrow.down") {
                        saveAll()
                    }
                }
            }

            WideGlassButton(title: L("btn.saveGallery"), systemImage: "photo.badge.plus") {
                saveToGallery()
            }
        }
    }

    // MARK: - 多图缩略条

    private var documentsStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(LF("toast.importedCount", pipeline.documents.count))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white.opacity(0.78))

            ScrollView(.horizontal, showsIndicators: false) {
                GlassEffectContainer(spacing: 10) {
                    HStack(spacing: 10) {
                        ForEach(pipeline.documents) { doc in
                            documentThumb(doc)
                        }
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 2)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func documentThumb(_ doc: ImageDocument) -> some View {
        let isSelected = pipeline.selectedID == doc.id
        let number = (pipeline.documents.firstIndex(where: { $0.id == doc.id }) ?? 0) + 1

        return ZStack(alignment: .topTrailing) {
            Button {
                withAnimation(.snappy(duration: 0.22)) {
                    pipeline.select(doc.id)
                }
            } label: {
                ZStack(alignment: .bottomLeading) {
                    Image(uiImage: doc.current)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 64, height: 64)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    Text("\(number)")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.black.opacity(0.55), in: Capsule())
                        .padding(5)

                    if doc.isProcessing {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.black.opacity(0.35))
                            .frame(width: 64, height: 64)
                        ProgressView()
                            .tint(.white)
                            .frame(width: 64, height: 64)
                    }
                }
                .frame(width: 64, height: 64)
            }
            .buttonStyle(.plain)
            .glassEffect(
                isSelected
                    ? .regular.tint(Color.white.opacity(0.28)).interactive()
                    : .regular.interactive(),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )

            Button {
                withAnimation(.snappy(duration: 0.22)) {
                    pipeline.remove(documentID: doc.id)
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 20, height: 20)
                    .background(.black.opacity(0.6), in: Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.2), lineWidth: 0.5))
            }
            .buttonStyle(.plain)
            .offset(x: 6, y: -6)
            .accessibilityLabel(L("a11y.remove"))
        }
        .frame(width: 72, height: 72)
    }

    // MARK: - 导入按钮（空状态）

    private var emptyState: some View {
        VStack(spacing: 12) {
            PhotosPicker(
                selection: $pickerItems,
                maxSelectionCount: 50,
                matching: .images,
                photoLibrary: .shared()
            ) {
                Label(L("import.photos"), systemImage: "photo.on.rectangle.angled")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.glass)
            .controlSize(.large)

            Button {
                showFileImporter = true
            } label: {
                Label(L("import.files"), systemImage: "folder")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.glass)
            .controlSize(.large)
        }
    }

    private var importingOverlay: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
            HStack(spacing: 10) {
                ProgressView()
                    .tint(.white)
                Text(L("toast.importing"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    // MARK: - 交互

    private func runScramble(encrypt: Bool) {
        guard pipeline.currentImage != nil else { return }
        if let message = method.validateKey(keyText) {
            showToast(message)
            return
        }
        pipeline.apply(method: method, key: keyText, encrypt: encrypt)
    }

    /// 一键解密：用当前选定的方法与密钥，对所有已导入图片各做一次解混淆。
    private func runOneClick() {
        guard !pipeline.documents.isEmpty, !pipeline.isProcessing else { return }
        if let message = method.validateKey(keyText) {
            showToast(message)
            return
        }
        let count = pipeline.documents.count
        pipeline.decryptAll(method: method, key: keyText)
        showToast(LF("toast.oneClick", count))
    }

    /// 旋转 180°：把当前选中图片方向反转。
    private func runRotate() {
        guard pipeline.currentImage != nil, !pipeline.isProcessing else { return }
        pipeline.rotate180()
    }

    private var alertBinding: Binding<Bool> {
        Binding(
            get: { pipeline.errorMessage != nil },
            set: { newValue in
                if !newValue { pipeline.errorMessage = nil }
            }
        )
    }

    @MainActor
    private func handlePickedItems(_ items: [PhotosPickerItem]) async {
        guard !items.isEmpty else { return }
        isImporting = true
        defer { isImporting = false }

        var loaded: [UIImage] = []
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self),
               let image = UIImage(data: data) {
                loaded.append(image)
            }
        }

        guard !loaded.isEmpty else {
            showToast(L("toast.readFailed"))
            return
        }
        pipeline.addImages(loaded)
        if loaded.count < items.count {
            showToast(LF("toast.importPartial", loaded.count, items.count - loaded.count))
        }
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard !urls.isEmpty else { return }
            isImporting = true
            Task { @MainActor in
                var loaded: [UIImage] = []
                for url in urls {
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer {
                        if scoped { url.stopAccessingSecurityScopedResource() }
                    }
                    if let data = try? Data(contentsOf: url), let image = UIImage(data: data) {
                        loaded.append(image)
                    }
                }
                isImporting = false
                if loaded.isEmpty {
                    showToast(L("toast.decodeFailed"))
                } else {
                    pipeline.addImages(loaded)
                    if loaded.count < urls.count {
                        showToast(LF("toast.importPartial", loaded.count, urls.count - loaded.count))
                    }
                }
            }
        case .failure(let error):
            let nsError = error as NSError
            if nsError.code != NSUserCancelledError {
                showToast(LF("toast.importFailed", error.localizedDescription))
            }
        }
    }

    private func saveResult() {
        guard let image = pipeline.currentImage else { return }
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            DispatchQueue.main.async {
                guard status == .authorized || status == .limited else {
                    showToast(L("toast.photoDenied"))
                    return
                }
                PHPhotoLibrary.shared().performChanges({
                    PHAssetChangeRequest.creationRequestForAsset(from: image)
                }, completionHandler: { success, error in
                    DispatchQueue.main.async {
                        if success {
                            showToast(L("toast.saved"))
                        } else {
                            let reason = error?.localizedDescription ?? "Error"
                            showToast(LF("toast.saveFailed", reason))
                        }
                    }
                })
            }
        }
    }

    /// 一键保存到软件图库：把当前图片存进 App 自己的图库（内容重复的不会再次保存）。
    private func saveToGallery() {
        guard let image = pipeline.currentImage else { return }
        switch GalleryStore.shared.save(image) {
        case .saved:
            showToast(L("toast.savedGallery"))
        case .duplicate:
            showToast(L("toast.galleryDuplicate"))
        case .failed:
            showToast(LF("toast.saveFailed", "Gallery"))
        }
    }

    /// 一键下载：把所有已导入图片的当前结果一次性保存到相册。
    private func saveAll() {
        let images = pipeline.documents.map { $0.current }
        guard !images.isEmpty else { return }
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            DispatchQueue.main.async {
                guard status == .authorized || status == .limited else {
                    showToast(L("toast.photoDenied"))
                    return
                }
                PHPhotoLibrary.shared().performChanges({
                    for image in images {
                        PHAssetChangeRequest.creationRequestForAsset(from: image)
                    }
                }, completionHandler: { success, error in
                    DispatchQueue.main.async {
                        if success {
                            showToast(LF("toast.downloadAll", images.count))
                        } else {
                            let reason = error?.localizedDescription ?? "Error"
                            showToast(LF("toast.saveFailed", reason))
                        }
                    }
                })
            }
        }
    }

    private func showToast(_ message: String) {
        toastTask?.cancel()
        withAnimation(.easeInOut(duration: 0.2)) {
            toastMessage = message
        }
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            if Task.isCancelled { return }
            withAnimation(.easeInOut(duration: 0.2)) {
                toastMessage = nil
            }
        }
    }
}
