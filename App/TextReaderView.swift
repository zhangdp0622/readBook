import SwiftUI
import PhotosUI
import Combine

// MARK: - TXT 阅读器

struct TextReaderView: View {
    let doc: Document
    @EnvironmentObject var store: DocumentStore
    @EnvironmentObject var settings: ReadingSettings
    @Environment(\.dismiss) private var dismiss

    @StateObject private var speech = SpeechEngine()

    @State private var paragraphs: [String] = []
    @State private var chapters: [Chapter] = []
    @State private var showSettings = false
    @State private var showChapters = false
    @State private var scrollProxy: ScrollViewProxy?
    @State private var furthestParagraph = 0
    @State private var currentParagraph = 0

    // 自动翻页（间隔与设置页共用同一个 UserDefaults key）
    @AppStorage("autoPageInterval") private var autoPageInterval: Double = 8
    @State private var autoPage = false
    @State private var autoPageTimer = Timer.publish(every: 8, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                ZStack {
                    backgroundLayer

                    ScrollView {
                        ScrollViewReader { proxy in
                            LazyVStack(alignment: .leading, spacing: CGFloat(settings.lineSpacing)) {
                                ForEach(paragraphs.indices, id: \.self) { index in
                                    Text(paragraphs[index])
                                        .font(settings.fontFamily.font(size: CGFloat(settings.fontSize)))
                                        .foregroundStyle(foregroundFor(index))
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.vertical, 2)
                                        .padding(.horizontal, 8)
                                        .background(
                                            RoundedRectangle(cornerRadius: 6)
                                                .fill(highlighted(index) ? Color.yellow.opacity(0.25) : Color.clear)
                                        )
                                        .id(index)
                                        .onAppear {
                                            if index > furthestParagraph { furthestParagraph = index }
                                            currentParagraph = index
                                        }
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 12)
                            .onAppear { scrollProxy = proxy }
                        }
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .navigationTitle(doc.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button { showChapters = true } label: {
                        Image(systemName: "list.bullet")
                    }
                    .disabled(chapters.isEmpty)
                    .accessibilityLabel("目录")

                    Button { showSettings = true } label: {
                        Image(systemName: "textformat.size")
                    }
                    .accessibilityLabel("阅读设置")

                    Button { store.togglePrivate(id: doc.id) } label: {
                        Image(systemName: doc.isPrivate ? "lock.fill" : "lock.open")
                    }
                    .accessibilityLabel(doc.isPrivate ? "取消私密" : "标为私密")
                }

                ToolbarItemGroup(placement: .bottomBar) {
                    Button { toggleAutoPage() } label: {
                        Image(systemName: autoPage ? "timer.circle.fill" : "timer")
                    }
                    .tint(autoPage ? Color.accentColor : nil)
                    .accessibilityLabel(autoPage ? "停止自动翻页" : "开始自动翻页")

                    Spacer()

                    Button {
                        if speech.isSpeaking { speech.pause() } else { speech.play() }
                    } label: {
                        Image(systemName: speech.isSpeaking ? "pause.circle.fill" : "play.circle")
                    }
                    .accessibilityLabel(speech.isSpeaking ? "暂停朗读" : "开始朗读")

                    Button { speech.stop() } label: {
                        Image(systemName: "stop.circle")
                    }
                    .disabled(!speech.isSpeaking)
                    .accessibilityLabel("停止朗读")
                }
            }
            .sheet(isPresented: $showSettings) {
                ReaderSettingsView()
                    .environmentObject(settings)
                    .environmentObject(speech)
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $showChapters) {
                ChapterListView(chapters: chapters, currentParagraph: currentParagraph) { index in
                    jump(to: index)
                    showChapters = false
                }
                .presentationDetents([.medium])
            }
            // 朗读进度驱动滚动：currentParagraph 变化就滚过去
            .onChange(of: speech.currentParagraph) { _, newIndex in
                if speech.isSpeaking {
                    scrollProxy?.scrollTo(newIndex, anchor: .top)
                }
            }
            .task { loadText() }
            .onReceive(autoPageTimer) { _ in
                if autoPage && !speech.isSpeaking {
                    jump(to: currentParagraph + 1, animated: true)
                }
            }
            .onChange(of: autoPageInterval) { _, newInterval in
                autoPageTimer = Timer.publish(every: newInterval, on: .main, in: .common).autoconnect()
            }
            .onDisappear {
                autoPage = false
                speech.stop()
                saveProgress()
            }
        }
    }

    // MARK: 背景层

    @ViewBuilder
    private var backgroundLayer: some View {
        if let imageURL = settings.backgroundImageURL,
           let image = UIImage(contentsOfFile: imageURL.path) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .edgesIgnoringSafeArea(.all)
                .overlay(Color.black.opacity(settings.imageDim))
        } else {
            settings.effectiveBackground
                .edgesIgnoringSafeArea(.all)
        }
    }

    private func foregroundFor(_ index: Int) -> Color {
        if settings.backgroundImageURL != nil { return Color.white }
        return settings.effectiveForeground
    }

    private func highlighted(_ index: Int) -> Bool {
        speech.isSpeaking && speech.currentParagraph == index
    }

    // MARK: 加载与跳转

    private func loadText() {
        let raw = DocumentStore.decodeText(at: doc.fileURL)
        paragraphs = raw
            .components(separatedBy: CharacterSet.newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        if paragraphs.isEmpty { paragraphs = ["（空文件）"] }

        chapters = DocumentStore.extractChapters(from: paragraphs)
        speech.configure(paragraphs: paragraphs, startAt: 0)

        if doc.progress > 0, doc.progress < 1 {
            let target = Int(Double(paragraphs.count - 1) * doc.progress)
            furthestParagraph = target
            currentParagraph = target
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                scrollProxy?.scrollTo(target, anchor: .top)
            }
        }
    }

    private func jump(to index: Int, animated: Bool = false) {
        let clamped = min(max(index, 0), paragraphs.count - 1)
        currentParagraph = clamped
        if animated {
            withAnimation(.easeOut(duration: 0.25)) {
                scrollProxy?.scrollTo(clamped, anchor: .top)
            }
        } else {
            scrollProxy?.scrollTo(clamped, anchor: .top)
        }
    }

    private func saveProgress() {
        guard paragraphs.count > 1 else { return }
        let value = Double(furthestParagraph) / Double(paragraphs.count - 1)
        store.updateProgress(id: doc.id, value)
    }

    // MARK: 自动翻页

    private func toggleAutoPage() {
        autoPage.toggle()
    }
}

// MARK: - 目录

private struct ChapterListView: View {
    let chapters: [Chapter]
    let currentParagraph: Int
    let onSelect: (Int) -> Void

    var body: some View {
        NavigationStack {
            List(chapters) { chapter in
                Button {
                    onSelect(chapter.id)
                } label: {
                    HStack {
                        Image(systemName: chapter.id == currentParagraph ? "bookmark.fill" : "bookmark")
                            .foregroundStyle(Color.accentColor)
                        Text(chapter.title)
                            .foregroundStyle(Color.primary)
                            .lineLimit(2)
                    }
                }
                .buttonStyle(.plain)
            }
            .navigationTitle("目录（\(chapters.count)）")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - 阅读设置

private struct ReaderSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var settings: ReadingSettings
    @EnvironmentObject var speech: SpeechEngine
    @State private var selectedPhoto: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            Form {
                voiceSection
                fontSection
                spacingSection
                backgroundSection
                backgroundImageSection
                autoPageSection
                resetSection
            }
            .navigationTitle("阅读设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .onChange(of: selectedPhoto) { _, newItem in
                guard let newItem else { return }
                Task {
                    guard let data = try? await newItem.loadTransferable(type: Data.self),
                          let image = UIImage(data: data),
                          let jpeg = image.jpegData(compressionQuality: 0.7)
                    else { return }
                    let name = "bg-\(UUID().uuidString).jpg"
                    let url = Document.backgroundDirectory.appendingPathComponent(name)
                    guard (try? jpeg.write(to: url, options: .atomic)) != nil else { return }
                    if let old = settings.backgroundImageName {
                        try? FileManager.default.removeItem(at: Document.backgroundDirectory.appendingPathComponent(old))
                    }
                    settings.backgroundImageName = name
                }
            }
        }
    }

    // MARK: 分段（拆开避免 body 类型检查超时）

    private var voiceSection: some View {
        Section("朗读音色") {
            VoiceRolePicker()
            VoicePreviewRow()
        }
    }

    private var fontSection: some View {
        Section("字体") {
            Picker("字体族", selection: $settings.fontFamily) {
                ForEach(FontFamily.allCases) { family in
                    Text(family.rawValue).tag(family)
                }
            }
            HStack {
                Image(systemName: "textformat.size.smaller")
                Slider(value: $settings.fontSize, in: 12...40, step: 1)
                Image(systemName: "textformat.size.larger")
            }
            Text("静夜思 · 床前明月光，疑是地上霜。")
                .font(settings.fontFamily.font(size: CGFloat(min(settings.fontSize, 24))))
                .padding(.vertical, 4)
        }
    }

    private var spacingSection: some View {
        Section("行距") {
            Slider(value: $settings.lineSpacing, in: 0...24, step: 1)
        }
    }

    private var backgroundSection: some View {
        Section("背景颜色") {
            Picker("预设", selection: $settings.presetID) {
                ForEach(BackgroundPreset.presets) { preset in
                    Text(preset.name).tag(preset.id)
                }
            }
            Toggle("使用自定义背景色", isOn: $settings.useCustomBackground)
            ColorPicker("自定义颜色", selection: Binding(
                get: { settings.customBackground?.color ?? settings.effectiveBackground },
                set: { newColor in
                    settings.customBackground = CodableColor(newColor)
                    settings.useCustomBackground = true
                }
            ))
        }
    }

    private var backgroundImageSection: some View {
        Section("背景图片") {
            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                Label("从相册选择图片", systemImage: "photo")
            }
            if settings.backgroundImageURL != nil {
                Button(role: .destructive) {
                    settings.clearBackgroundImage()
                } label: {
                    Label("移除背景图片", systemImage: "photo.slash")
                }
                VStack(alignment: .leading) {
                    Text("遮罩深度：\(Int(settings.imageDim * 100))%")
                    Slider(value: $settings.imageDim, in: 0...0.8, step: 0.05)
                }
            }
        }
    }

    private var autoPageSection: some View {
        Section("自动翻页") {
            AutoPageIntervalRow()
        }
    }

    private var resetSection: some View {
        Section {
            Button("恢复默认") { settings.reset() }
        }
    }
}

/// 自动翻页间隔（与主阅读器共用 UserDefaults key）
private struct AutoPageIntervalRow: View {
    @AppStorage("autoPageInterval") private var interval: Double = 8

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Text("间隔：\(Int(interval)) 秒")
                Spacer()
            }
            Slider(value: $interval, in: 2...30, step: 1)
        }
    }
}

// MARK: - 朗读音色设置

/// 角色预设 + 音调语速微调 + 试听
private struct VoiceRolePicker: View {
    @EnvironmentObject var speech: SpeechEngine

    private var voices: [VoiceOption] { SpeechEngine.chineseVoices() }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("角色预设").font(.caption).foregroundStyle(Color.secondary)
            roleGrid
            Text(speech.role.hint)
                .font(.caption2)
                .foregroundStyle(Color.secondary)
            pitchControl
            rateControl
            voiceSourceControl
        }
        .padding(.vertical, 4)
    }

    // MARK: 分段（拆开避免 body 类型检查超时）

    private var roleGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 8)], spacing: 8) {
            ForEach(VoiceRole.allCases) { role in
                Button {
                    speech.applyRole(role)
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: role.icon)
                            .font(.title3)
                        Text(role.rawValue)
                            .font(.caption)
                    }
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(speech.role == role ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.08))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(speech.role == role ? Color.accentColor : Color.clear, lineWidth: 1.5)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("音色预设：\(role.rawValue)")
            }
        }
    }

    private var pitchControl: some View {
        VStack(alignment: .leading) {
            HStack {
                Text("音调")
                Spacer()
                Text(String(format: "%.2f", speech.pitchOverride ?? speech.role.pitch))
                    .foregroundStyle(Color.secondary)
                    .monospacedDigit()
            }
            Slider(
                value: Binding(
                    get: { speech.pitchOverride ?? speech.role.pitch },
                    set: { speech.pitchOverride = $0 }
                ),
                in: 0.5...2.0,
                step: 0.05
            )
        }
    }

    private var rateControl: some View {
        VStack(alignment: .leading) {
            HStack {
                Text("语速")
                Spacer()
                Text(String(format: "%.2f×", speech.rateFactor))
                    .foregroundStyle(Color.secondary)
                    .monospacedDigit()
            }
            Slider(value: $speech.rateFactor, in: 0.6...1.6, step: 0.05)
        }
    }

    @ViewBuilder
    private var voiceSourceControl: some View {
        if !voices.isEmpty {
            Picker("系统声音", selection: $speech.voiceIdentifier) {
                Text("自动匹配（按角色性别）").tag(nil as String?)
                ForEach(voices) { voice in
                    Text(voice.displayName).tag(voice.identifier as String?)
                }
            }
        } else {
            Text("未找到中文声音，请使用系统默认朗读")
                .font(.caption2)
                .foregroundStyle(Color.secondary)
        }
    }
}

/// 试听按钮
private struct VoicePreviewRow: View {
    @EnvironmentObject var speech: SpeechEngine

    var body: some View {
        Button {
            speech.preview()
        } label: {
            HStack {
                Image(systemName: "speaker.wave.3.fill")
                Text("试听当前音色")
                Spacer()
                Image(systemName: "play.fill")
                    .font(.caption)
            }
        }
        .accessibilityLabel("试听当前音色")
    }
}
