import Foundation
import SwiftUI
import UniformTypeIdentifiers

// MARK: - 文档类型

enum DocKind: String, Codable, CaseIterable, Identifiable {
    case txt = "TXT"
    case pdf = "PDF"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .txt: return "doc.text"
        case .pdf: return "doc.richtext"
        }
    }
}

// MARK: - 章节

struct Chapter: Identifiable, Equatable {
    let id: Int          // 对应段落索引
    let title: String
}

// MARK: - 文档模型

struct Document: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var kind: DocKind
    var storedName: String
    var byteSize: Int64
    var importedAt: Date
    var progress: Double
    var isPrivate: Bool

    init(
        id: UUID = UUID(),
        name: String,
        kind: DocKind,
        storedName: String,
        byteSize: Int64,
        importedAt: Date = Date(),
        progress: Double = 0,
        isPrivate: Bool = false
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.storedName = storedName
        self.byteSize = byteSize
        self.importedAt = importedAt
        self.progress = progress
        self.isPrivate = isPrivate
    }

    // 向后兼容：旧索引没有 isPrivate 字段时默认为 false，避免解码失败导致列表清空
    enum CodingKeys: String, CodingKey {
        case id, name, kind, storedName, byteSize, importedAt, progress, isPrivate
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        kind = try container.decode(DocKind.self, forKey: .kind)
        storedName = try container.decode(String.self, forKey: .storedName)
        byteSize = try container.decode(Int64.self, forKey: .byteSize)
        importedAt = try container.decode(Date.self, forKey: .importedAt)
        progress = try container.decodeIfPresent(Double.self, forKey: .progress) ?? 0
        isPrivate = try container.decodeIfPresent(Bool.self, forKey: .isPrivate) ?? false
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(kind, forKey: .kind)
        try container.encode(storedName, forKey: .storedName)
        try container.encode(byteSize, forKey: .byteSize)
        try container.encode(importedAt, forKey: .importedAt)
        try container.encode(progress, forKey: .progress)
        try container.encode(isPrivate, forKey: .isPrivate)
    }

    var fileURL: URL {
        Document.docsDirectory.appendingPathComponent(storedName)
    }

    static var docsDirectory: URL {
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static var backgroundDirectory: URL {
        let url = docsDirectory.appendingPathComponent("backgrounds", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}

// MARK: - 数据层

@MainActor
final class DocumentStore: ObservableObject {
    @Published private(set) var documents: [Document] = []
    @Published var errorMessage: String?

    private let indexURL: URL = Document.docsDirectory.appendingPathComponent("documents-index.json")

    init() {
        loadIndex()
    }

    // MARK: 导入

    /// 从 fileImporter / onOpenURL 进来的文件，复制到 App 沙盒并登记
    func importDocument(from url: URL) {
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing { url.stopAccessingSecurityScopedResource() }
        }

        let ext = url.pathExtension.lowercased()
        let kind: DocKind
        if ext == "pdf" {
            kind = .pdf
        } else if ["txt", "text", "md", "log"].contains(ext) {
            kind = .txt
        } else {
            let values = try? url.resourceValues(forKeys: [.contentTypeKey])
            if let resolved = values?.contentType {
                if resolved.conforms(to: .pdf) {
                    kind = .pdf
                } else if resolved.conforms(to: .plainText) || resolved.conforms(to: .text) {
                    kind = .txt
                } else {
                    errorMessage = "不支持的格式：\(ext.isEmpty ? "未知" : ext)"
                    return
                }
            } else {
                errorMessage = "不支持的格式：\(ext.isEmpty ? "未知" : ext)"
                return
            }
        }

        let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0

        // 同名同大小视为重复，避免反复导入
        if documents.contains(where: { $0.name == url.lastPathComponent && $0.byteSize == Int64(size) }) {
            errorMessage = "已导入过同名文件"
            return
        }

        let storedName = UUID().uuidString + "." + ext
        let destination = Document.docsDirectory.appendingPathComponent(storedName)
        do {
            try FileManager.default.copyItem(at: url, to: destination)
        } catch {
            errorMessage = "导入失败：\(error.localizedDescription)"
            return
        }

        let doc = Document(
            name: url.lastPathComponent,
            kind: kind,
            storedName: storedName,
            byteSize: Int64(size)
        )
        documents.insert(doc, at: 0)
        saveIndex()
    }

    func remove(_ doc: Document) {
        try? FileManager.default.removeItem(at: doc.fileURL)
        documents.removeAll { $0.id == doc.id }
        saveIndex()
    }

    func removeOffsets(_ offsets: IndexSet) {
        for i in offsets {
            let doc = documents[i]
            try? FileManager.default.removeItem(at: doc.fileURL)
        }
        documents.remove(atOffsets: offsets)
        saveIndex()
    }

    func updateProgress(id: UUID, _ progress: Double) {
        guard let index = documents.firstIndex(where: { $0.id == id }) else { return }
        documents[index].progress = min(max(progress, 0), 1)
        saveIndex()
    }

    func togglePrivate(id: UUID) {
        guard let index = documents.firstIndex(where: { $0.id == id }) else { return }
        documents[index].isPrivate.toggle()
        saveIndex()
    }

    func clearError() {
        errorMessage = nil
    }

    // MARK: 索引持久化

    private func loadIndex() {
        guard let data = try? Data(contentsOf: indexURL),
              let list = try? JSONDecoder().decode([Document].self, from: data)
        else { return }
        // 清掉文件已不存在的记录
        documents = list.filter { FileManager.default.fileExists(atPath: $0.fileURL.path) }
    }

    private func saveIndex() {
        guard let data = try? JSONEncoder().encode(documents) else { return }
        try? data.write(to: indexURL, options: .atomic)
    }

    // MARK: TXT 编码探测

    /// 中文 txt 常见 UTF-8 / GB18030(兼容GBK) / UTF-16，逐个尝试取第一个无乱码结果
    static func decodeText(at url: URL) -> String {
        guard let data = try? Data(contentsOf: url) else { return "" }

        // GB18030 用 CFString 常量构造，避免依赖 String.Encoding 的静态属性（SDK 差异）
        let gb18030 = String.Encoding(
            rawValue: UInt(CFStringConvertEncodingToNSStringEncoding(
                CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)))
        )
        let encodings: [String.Encoding] = [
            .utf8, gb18030, .utf16, .utf16BigEndian, .utf16LittleEndian
        ]
        for encoding in encodings {
            if let text = String(data: data, encoding: encoding), !text.contains("\u{FFFD}") {
                return stripBOM(text)
            }
        }
        // 兜底：按 UTF-8 宽松解码，至少不崩溃
        return stripBOM(String(decoding: data, as: UTF8.self))
    }

    private static func stripBOM(_ text: String) -> String {
        if text.first == "\u{FEFF}" {
            return String(text.dropFirst())
        }
        return text
    }

    // MARK: 章节提取

    /// 从段落数组里识别章节标题，返回 (段落索引, 标题)
    static func extractChapters(from paragraphs: [String]) -> [Chapter] {
        var result: [Chapter] = []
        // 常见格式：第X章 / 第X节 / 第X回 / Chapter N / 卷X / 序号「1.」
        let patterns = [
            "^第[零一二三四五六七八九十百千万\\d]+[章节回篇部].{0,30}$",
            "^[Cc]hapter\\s+\\d+.{0,30}$",
            "^卷[零一二三四五六七八九十百千万\\d]+.{0,30}$",
            "^\\d{1,3}[\\.、]\\s*\\S.{0,30}$"
        ]
        let maxTitleLength = 60

        for (index, paragraph) in paragraphs.enumerated() {
            let trimmed = paragraph.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, trimmed.count <= maxTitleLength else { continue }
            for pattern in patterns {
                if trimmed.range(of: pattern, options: .regularExpression) != nil {
                    result.append(Chapter(id: index, title: trimmed))
                    break
                }
            }
        }
        return result
    }
}
