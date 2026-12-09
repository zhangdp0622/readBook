import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @EnvironmentObject var store: DocumentStore
    @EnvironmentObject var privacy: PrivacyLock
    @State private var selectedDoc: Document?
    @State private var showingImporter = false

    var body: some View {
        TabView {
            DocumentListView(title: "全部", kindFilter: nil, privateMode: false, selectedDoc: $selectedDoc)
                .tabItem { Label("全部", systemImage: "square.stack") }

            DocumentListView(title: "TXT", kindFilter: .txt, privateMode: false, selectedDoc: $selectedDoc)
                .tabItem { Label("TXT", systemImage: "doc.text") }

            DocumentListView(title: "PDF", kindFilter: .pdf, privateMode: false, selectedDoc: $selectedDoc)
                .tabItem { Label("PDF", systemImage: "doc.richtext") }

            PrivateTabView(selectedDoc: $selectedDoc)
                .tabItem { Label("私密", systemImage: "lock.shield") }
        }
        .sheet(item: $selectedDoc) { doc in
            ReaderSheet(doc: doc)
                .environmentObject(store)
        }
        .sheet(isPresented: $showingImporter) {
            ImportPicker { urls in
                for url in urls { store.importDocument(from: url) }
            }
        }
        .alert("提示", isPresented: Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.clearError() } }
        )) {
            Button("好", role: .cancel) { store.clearError() }
        } message: {
            Text(store.errorMessage ?? "")
        }
        .alert("私密文件锁", isPresented: $privacy.showAlert) {
            Button("好", role: .cancel) { }
        } message: {
            Text(privacy.lockMessage ?? "")
        }
        .overlay(alignment: .bottom) {
            ImportFloatingButton { showingImporter = true }
        }
    }
}

// MARK: - 私密 Tab（需 Face ID）

private struct PrivateTabView: View {
    @EnvironmentObject var store: DocumentStore
    @EnvironmentObject var privacy: PrivacyLock
    @Binding var selectedDoc: Document?

    var body: some View {
        Group {
            if privacy.isUnlocked {
                DocumentListView(title: "私密", kindFilter: nil, privateMode: true, selectedDoc: $selectedDoc)
            } else {
                VStack(spacing: 16) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(Color.accentColor)
                    Text("私密文件已锁定")
                        .font(.headline)
                    Text("验证面容或指纹后查看标记为私密的文件")
                        .font(.subheadline)
                        .foregroundStyle(Color.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                    Button {
                        privacy.unlock()
                    } label: {
                        Label("验证并解锁", systemImage: "faceid")
                            .padding(.horizontal, 24)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
    }
}

// MARK: - 文档列表

private struct DocumentListView: View {
    @EnvironmentObject var store: DocumentStore
    let title: String
    let kindFilter: DocKind?
    let privateMode: Bool
    @Binding var selectedDoc: Document?
    @State private var searchText = ""

    private var visibleDocs: [Document] {
        var list = store.documents
        // 普通列表隐藏私密文件；私密列表只显示私密文件
        list = list.filter { $0.isPrivate == privateMode }
        if let kindFilter { list = list.filter { $0.kind == kindFilter } }
        if !searchText.isEmpty {
            list = list.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
        return list
    }

    var body: some View {
        NavigationStack {
            Group {
                if visibleDocs.isEmpty {
                    StatusView(
                        title: privateMode ? "还没有私密文件" : (store.documents.isEmpty ? "还没有文档" : "没有匹配的文档"),
                        message: privateMode
                            ? "在任意文档阅读页点右上角锁图标，即可标为私密。"
                            : (store.documents.isEmpty
                               ? "点右下角 + 从「文件」App 导入 txt 或 pdf，也可在微信里选「用其他应用打开」。"
                               : "换个关键词，或切换到其他标签看看。")
                    )
                } else {
                    List {
                        Section {
                            ForEach(visibleDocs) { doc in
                                DocumentRow(doc: doc) { selectedDoc = doc }
                                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                        Button(role: .destructive) {
                                            store.remove(doc)
                                        } label: {
                                            Label("删除", systemImage: "trash")
                                        }
                                    }
                            }
                        } header: {
                            HStack {
                                Text("共 \(visibleDocs.count) 个文档")
                                Spacer()
                                Text("合计 \(formattedTotal)")
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "搜索文件名")
        }
    }

    private var formattedTotal: String {
        let total = visibleDocs.reduce(Int64(0)) { $0 + $1.byteSize }
        return ByteCountFormatter.string(fromByteCount: total, countStyle: .file)
    }
}

private struct DocumentRow: View {
    let doc: Document
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: doc.kind.symbolName)
                    .font(.title3)
                    .foregroundStyle(doc.kind == .pdf ? Color.red : Color.accentColor)
                    .frame(width: 30)

                VStack(alignment: .leading, spacing: 4) {
                    Text(doc.name)
                        .font(.body)
                        .lineLimit(1)
                        .foregroundStyle(Color.primary)

                    HStack(spacing: 8) {
                        Text(ByteCountFormatter.string(fromByteCount: doc.byteSize, countStyle: .file))
                        Text("·")
                        Text(doc.importedAt, style: .date)
                    }
                    .font(.caption)
                    .foregroundStyle(Color.secondary)

                    if doc.progress > 0 && doc.progress < 1 {
                        ProgressView(value: doc.progress)
                            .tint(Color.accentColor)
                    }
                }

                Spacer()

                if doc.isPrivate {
                    Image(systemName: "lock.fill")
                        .font(.caption)
                        .foregroundStyle(Color.accentColor)
                        .accessibilityLabel("私密")
                }

                if doc.progress >= 1 {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.green)
                        .accessibilityLabel("已读完")
                } else {
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(Color.secondary)
                }
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(doc.name)，\(doc.kind.rawValue)")
    }
}

// MARK: - 阅读容器（按类型分流）

private struct ReaderSheet: View {
    @EnvironmentObject var store: DocumentStore
    @EnvironmentObject var settings: ReadingSettings
    let doc: Document

    var body: some View {
        Group {
            if doc.kind == .pdf {
                PdfReaderView(doc: doc)
            } else {
                TextReaderView(doc: doc)
                    .environmentObject(settings)
            }
        }
        .environmentObject(store)
    }
}

// MARK: - 导入选择器

private struct ImportPicker: UIViewControllerRepresentable {
    let onPick: ([URL]) -> Void

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let types: [UTType] = [.plainText, .text, .pdf]
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
        picker.allowsMultipleSelection = true
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: ([URL]) -> Void

        init(onPick: @escaping ([URL]) -> Void) {
            self.onPick = onPick
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            onPick(urls)
        }
    }
}

// MARK: - 通用组件

private struct StatusView: View {
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.badge.plus")
                .font(.system(size: 44))
                .foregroundStyle(Color.secondary)
            Text(title)
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
    }
}

private struct ImportFloatingButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.title2.weight(.semibold))
                .foregroundStyle(Color.white)
                .frame(width: 56, height: 56)
                .background(Color.accentColor, in: Circle())
                .shadow(color: Color.black.opacity(0.2), radius: 6, x: 0, y: 3)
        }
        .padding(.bottom, 78)
        .accessibilityLabel("导入文档")
    }
}
