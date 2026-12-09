import Foundation
import SwiftUI

// MARK: - 字体族

enum FontFamily: String, CaseIterable, Identifiable {
    case system = "系统"
    case serif = "宋体衬线"
    case rounded = "圆体"
    case monospaced = "等宽"

    var id: String { rawValue }

    func font(size: CGFloat) -> Font {
        switch self {
        case .system: return .system(size: size)
        case .serif: return .system(size: size, design: .serif)
        case .rounded: return .system(size: size, design: .rounded)
        case .monospaced: return .system(size: size, design: .monospaced)
        }
    }
}

// MARK: - 背景预设

struct BackgroundPreset: Identifiable, Equatable {
    let id: String
    let name: String
    let background: Color
    let foreground: Color

    static let presets: [BackgroundPreset] = [
        BackgroundPreset(id: "white", name: "纯白", background: .white,
                         foreground: Color(red: 0.12, green: 0.12, blue: 0.13)),
        BackgroundPreset(id: "sepia", name: "护眼", background: Color(red: 0.96, green: 0.91, blue: 0.82),
                         foreground: Color(red: 0.25, green: 0.20, blue: 0.15)),
        BackgroundPreset(id: "dark", name: "夜间", background: Color(red: 0.11, green: 0.11, blue: 0.12),
                         foreground: Color(red: 0.86, green: 0.86, blue: 0.88)),
        BackgroundPreset(id: "green", name: "豆绿", background: Color(red: 0.85, green: 0.91, blue: 0.83),
                         foreground: Color(red: 0.15, green: 0.22, blue: 0.14)),
        BackgroundPreset(id: "gray", name: "浅灰", background: Color(red: 0.93, green: 0.93, blue: 0.94),
                         foreground: Color(red: 0.15, green: 0.15, blue: 0.16))
    ]
}

// MARK: - 阅读设置（持久化用 UserDefaults）

@MainActor
final class ReadingSettings: ObservableObject {
    @Published var fontFamily: FontFamily {
        didSet { defaults.set(fontFamily.rawValue, forKey: "fontFamily") }
    }
    @Published var fontSize: Double {
        didSet { defaults.set(fontSize, forKey: "fontSize") }
    }
    @Published var lineSpacing: Double {
        didSet { defaults.set(lineSpacing, forKey: "lineSpacing") }
    }
    @Published var presetID: String {
        didSet { defaults.set(presetID, forKey: "presetID") }
    }
    @Published var customBackground: CodableColor? {
        didSet { saveColor(customBackground, forKey: "customBackground") }
    }
    @Published var useCustomBackground: Bool {
        didSet { defaults.set(useCustomBackground, forKey: "useCustomBackground") }
    }
    @Published var backgroundImageName: String? {
        didSet { defaults.set(backgroundImageName, forKey: "backgroundImageName") }
    }
    @Published var imageDim: Double {
        didSet { defaults.set(imageDim, forKey: "imageDim") }
    }

    private let defaults = UserDefaults.standard

    init() {
        let familyRaw = UserDefaults.standard.string(forKey: "fontFamily") ?? ""
        self.fontFamily = FontFamily(rawValue: familyRaw) ?? .system
        self.fontSize = UserDefaults.standard.object(forKey: "fontSize") as? Double ?? 18
        self.lineSpacing = UserDefaults.standard.object(forKey: "lineSpacing") as? Double ?? 6
        self.presetID = UserDefaults.standard.string(forKey: "presetID") ?? "sepia"
        self.useCustomBackground = UserDefaults.standard.bool(forKey: "useCustomBackground")
        self.backgroundImageName = UserDefaults.standard.string(forKey: "backgroundImageName")
        self.imageDim = UserDefaults.standard.object(forKey: "imageDim") as? Double ?? 0.35
        self.customBackground = Self.loadColor(forKey: "customBackground")
    }

    var currentPreset: BackgroundPreset {
        BackgroundPreset.presets.first { $0.id == presetID } ?? BackgroundPreset.presets[1]
    }

    /// 当前背景色：图片优先 > 自定义色 > 预设
    var effectiveBackground: Color {
        if useCustomBackground, let custom = customBackground {
            return custom.color
        }
        return currentPreset.background
    }

    /// 当前前景色
    var effectiveForeground: Color {
        if useCustomBackground, let custom = customBackground {
            return custom.isDark ? Color.white : Color.black
        }
        return currentPreset.foreground
    }

    var backgroundImageURL: URL? {
        guard let name = backgroundImageName else { return nil }
        return Document.backgroundDirectory.appendingPathComponent(name)
    }

    // MARK: 背景图片

    /// 保存选择的背景图片到沙盒，返回是否成功
    @discardableResult
    func saveBackgroundImage(from url: URL) -> Bool {
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing { url.stopAccessingSecurityScopedResource() }
        }
        guard let data = try? Data(contentsOf: url),
              let image = UIImage(data: data),
              let jpeg = image.jpegData(compressionQuality: 0.7)
        else { return false }

        let name = "bg-\(UUID().uuidString).jpg"
        let destination = Document.backgroundDirectory.appendingPathComponent(name)
        guard (try? jpeg.write(to: destination, options: .atomic)) != nil else { return false }

        // 删除旧背景图
        if let oldName = backgroundImageName {
            let oldURL = Document.backgroundDirectory.appendingPathComponent(oldName)
            try? FileManager.default.removeItem(at: oldURL)
        }
        backgroundImageName = name
        return true
    }

    func clearBackgroundImage() {
        if let name = backgroundImageName {
            let url = Document.backgroundDirectory.appendingPathComponent(name)
            try? FileManager.default.removeItem(at: url)
        }
        backgroundImageName = nil
    }

    func reset() {
        fontFamily = .system
        fontSize = 18
        lineSpacing = 6
        presetID = "sepia"
        useCustomBackground = false
        customBackground = nil
        imageDim = 0.35
        clearBackgroundImage()
    }

    // MARK: 颜色存取

    private func saveColor(_ color: CodableColor?, forKey key: String) {
        guard let color else {
            defaults.removeObject(forKey: key)
            return
        }
        guard let data = try? JSONEncoder().encode(color) else { return }
        defaults.set(data, forKey: key)
    }

    private static func loadColor(forKey key: String) -> CodableColor? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(CodableColor.self, from: data)
    }
}

// MARK: - 可编码颜色

struct CodableColor: Codable {
    var red: Double
    var green: Double
    var blue: Double

    var color: Color {
        Color(red: red, green: green, blue: blue)
    }

    /// 感知亮度，用于决定前景色黑白（简化公式）
    var isDark: Bool {
        let luminance = 0.299 * red + 0.587 * green + 0.114 * blue
        return luminance < 0.5
    }

    init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    init(_ color: Color) {
        // UIColor 桥接取 RGB 分量
        let ui = UIColor(color)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: nil)
        self.red = Double(r)
        self.green = Double(g)
        self.blue = Double(b)
    }
}
