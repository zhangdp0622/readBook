import SwiftUI
import PDFKit

// MARK: - PDF 阅读器

struct PdfReaderView: View {
    let doc: Document
    @EnvironmentObject var store: DocumentStore

    @State private var pdfDocument: PDFDocument?
    @State private var currentPage: Int = 1
    @State private var showPageJump = false
    @State private var jumpTarget: Int = 1

    private var pageCount: Int { pdfDocument?.pageCount ?? 0 }

    var body: some View {
        NavigationStack {
            ZStack {
                if let pdfDocument {
                    PdfViewWrapper(
                        document: pdfDocument,
                        currentPage: $currentPage
                    )
                    .ignoresSafeArea()
                } else {
                    ProgressView("正在打开 PDF…")
                }
            }
            .navigationTitle(doc.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button {
                        jumpTarget = currentPage
                        showPageJump = true
                    } label: {
                        Image(systemName: "page.circle")
                    }
                    .disabled(pageCount == 0)
                    .accessibilityLabel("跳转页码")
                }
                ToolbarItemGroup(placement: .bottomBar) {
                    Button {
                        goToPage(currentPage - 1)
                    } label: {
                        Image(systemName: "chevron.left")
                    }
                    .disabled(currentPage <= 1)
                    .accessibilityLabel("上一页")

                    Spacer()

                    Text("\(currentPage) / \(pageCount)")
                        .font(.subheadline)
                        .monospacedDigit()

                    Spacer()

                    Button {
                        goToPage(currentPage + 1)
                    } label: {
                        Image(systemName: "chevron.right")
                    }
                    .disabled(currentPage >= pageCount)
                    .accessibilityLabel("下一页")
                }
            }
            .sheet(isPresented: $showPageJump) {
                PageJumpView(
                    currentPage: $jumpTarget,
                    pageCount: pageCount
                ) {
                    goToPage(jumpTarget)
                    showPageJump = false
                }
                .presentationDetents([.medium])
            }
            .task {
                loadPDF()
            }
            .onDisappear {
                saveProgress()
            }
        }
    }

    private func loadPDF() {
        pdfDocument = PDFDocument(url: doc.fileURL)
        if doc.progress > 0, doc.progress < 1, pageCount > 1 {
            let target = max(1, Int(Double(pageCount) * doc.progress))
            currentPage = target
        }
    }

    private func goToPage(_ page: Int) {
        guard page >= 1, page <= pageCount else { return }
        currentPage = page
    }

    private func saveProgress() {
        guard pageCount > 1 else { return }
        let value = Double(currentPage) / Double(pageCount)
        store.updateProgress(id: doc.id, value)
    }
}

// MARK: - PDFKit 封装

private struct PdfViewWrapper: UIViewRepresentable {
    let document: PDFDocument
    @Binding var currentPage: Int

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.document = document
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.backgroundColor = UIColor.systemBackground
        view.delegate = context.coordinator

        // 页码变化走通知，不是 delegate 回调
        let coordinator = context.coordinator
        coordinator.observer = NotificationCenter.default.addObserver(
            forName: .PDFViewPageChanged,
            object: view,
            queue: .main
        ) { [weak coordinator, weak view] _ in
            guard let coordinator, let view,
                  let page = view.currentPage,
                  let pdfDoc = view.document
            else { return }
            let index = pdfDoc.index(for: page) + 1
            if index != coordinator.currentPage { coordinator.currentPage = index }
        }

        if currentPage >= 1, currentPage <= document.pageCount,
           let page = document.page(at: currentPage - 1) {
            view.go(to: page)
        }
        return view
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        // 只在外部页码变化且当前页不一致时跳转，避免滚动时反复拉回
        // PDFPage 没有 pageIndex 属性，用 document.index(for:) 取索引
        let currentIndex = uiView.currentPage.flatMap { document.index(for: $0) }
        guard currentIndex != currentPage - 1,
              currentPage >= 1, currentPage <= document.pageCount,
              let page = document.page(at: currentPage - 1)
        else { return }
        uiView.go(to: page)
    }

    static func dismantleUIView(_ uiView: PDFView, coordinator: Coordinator) {
        if let observer = coordinator.observer {
            NotificationCenter.default.removeObserver(observer)
            coordinator.observer = nil
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(currentPage: $currentPage)
    }

    final class Coordinator: NSObject, PDFViewDelegate {
        @Binding var currentPage: Int
        var observer: NSObjectProtocol?

        init(currentPage: Binding<Int>) {
            _currentPage = currentPage
        }

        func pdfViewWillClick(onLink sender: PDFView, with url: URL) {
            UIApplication.shared.open(url)
        }
    }
}

// MARK: - 页码跳转

private struct PageJumpView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var currentPage: Int
    let pageCount: Int
    let onJump: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("跳转到第 \(currentPage) 页") {
                    Slider(
                        value: Binding(
                            get: { Double(currentPage) },
                            set: { currentPage = Int($0) }
                        ),
                        in: 1...Double(max(pageCount, 1)),
                        step: 1
                    )
                    Text("共 \(pageCount) 页")
                        .font(.caption)
                        .foregroundStyle(Color.secondary)
                }
            }
            .navigationTitle("跳转页码")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("前往") {
                        onJump()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }
}
