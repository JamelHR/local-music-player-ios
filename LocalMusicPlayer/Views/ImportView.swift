import SwiftUI
import UniformTypeIdentifiers

struct DocumentPicker: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    let contentTypes: [UTType]
    let allowsMultipleSelection: Bool
    let onPick: ([URL]) -> Void

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let vc = UIDocumentPickerViewController(forOpeningContentTypes: contentTypes, asCopy: true)
        vc.allowsMultipleSelection = allowsMultipleSelection
        vc.delegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let parent: DocumentPicker
        init(parent: DocumentPicker) { self.parent = parent }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            parent.onPick(urls)
            parent.isPresented = false
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            parent.isPresented = false
        }
    }
}

struct ImportView: View {
    @EnvironmentObject var library: MusicLibrary
    @Environment(\.dismiss) private var dismiss
    @State private var showFiles = false
    @State private var showFolder = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Image(systemName: "folder.badge.plus")
                    .font(.system(size: 52))
                    .foregroundStyle(.red)

                Text("把音乐放进 App 的音乐文件夹")
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)

                Text("所有歌曲会复制到\n文稿 / 我的音乐\n不会读取 Apple Music 资料库。")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Button {
                    showFolder = true
                } label: {
                    Label("导入整个文件夹", systemImage: "folder.fill")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.red.opacity(0.12))
                        .foregroundStyle(.red)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Button {
                    showFiles = true
                } label: {
                    Label("选择音乐文件", systemImage: "doc.fill")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Text("支持 MP3 / M4A / AAC / WAV / AIFF / ALAC / FLAC / CAF 等，歌词可放同名 .lrc 文件。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Spacer()
            }
            .padding(28)
            .navigationTitle("导入音乐")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
            .sheet(isPresented: $showFiles) {
                DocumentPicker(
                    isPresented: $showFiles,
                    contentTypes: [.audio, .plainText, .data],
                    allowsMultipleSelection: true
                ) { urls in
                    Task { await library.importExternalFiles(urls) }
                }
            }
            .sheet(isPresented: $showFolder) {
                DocumentPicker(
                    isPresented: $showFolder,
                    contentTypes: [.folder],
                    allowsMultipleSelection: false
                ) { urls in
                    Task { await library.importExternalFiles(urls) }
                }
            }
        }
    }
}
