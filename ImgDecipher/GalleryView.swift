import SwiftUI
import Photos

/// 软件图库页面：网格列出保存到 App 图库的图片；点开可查看、保存到系统相册、删除。
struct GalleryView: View {
    @EnvironmentObject private var loc: Localization
    @StateObject private var gallery = GalleryStore.shared
    @State private var selected: GalleryPhoto?

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()

                if gallery.photos.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "photo.stack")
                            .font(.system(size: 44, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.7))
                        Text(L("gallery.empty"))
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.7))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                    }
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(gallery.photos) { photo in
                                Button {
                                    selected = photo
                                } label: {
                                    Color.clear
                                        .aspectRatio(1, contentMode: .fit)
                                        .overlay(
                                            Image(uiImage: photo.image)
                                                .resizable()
                                                .scaledToFill()
                                        )
                                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                                        )
                                        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 6)
                        .padding(.bottom, 30)
                    }
                    .scrollEdgeEffectStyle(.soft, for: .top)
                    .scrollEdgeEffectStyle(.soft, for: .bottom)
                }
            }
            .navigationTitle(L("tab.gallery"))
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $selected) { photo in
                GalleryDetailView(photo: photo)
                    .environmentObject(loc)
            }
        }
    }
}

/// 软件图库单张详情：大图 + 保存到系统相册 + 删除。
struct GalleryDetailView: View {
    @EnvironmentObject private var loc: Localization
    @Environment(\.dismiss) private var dismiss
    @StateObject private var gallery = GalleryStore.shared
    @State private var toastMessage: String?
    @State private var toastTask: Task<Void, Never>?

    let photo: GalleryPhoto

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()

                VStack(spacing: 14) {
                    Image(uiImage: photo.image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .padding(.horizontal, 12)

                    HStack(spacing: 10) {
                        Button {
                            saveToPhotos()
                        } label: {
                            Label(L("gallery.savePhotos"), systemImage: "square.and.arrow.down")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.glass)
                        .controlSize(.large)

                        Button {
                            gallery.delete(photo)
                            dismiss()
                        } label: {
                            Label(L("gallery.delete"), systemImage: "trash")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.glass)
                        .controlSize(.large)
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.top, 8)
                .padding(.bottom, 16)
            }
            .navigationTitle(L("tab.gallery"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("gallery.done")) {
                        dismiss()
                    }
                }
            }
            .overlay(alignment: .bottom) {
                if let message = toastMessage {
                    Text(message)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .glassEffect(.regular, in: Capsule())
                        .padding(.bottom, 88)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func saveToPhotos() {
        let image = photo.image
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
