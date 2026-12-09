import Foundation
import Combine
import AVFoundation

// MARK: - 角色音色预设

enum VoiceRole: String, CaseIterable, Identifiable {
    case natural = "原声"
    case loli = "萝莉音"
    case shota = "正太音"
    case youngGirl = "少女"
    case sweetGirl = "甜妹音"
    case shaoYu = "少御音"
    case youngWoman = "御姐"
    case queen = "女王音"
    case enchantress = "妖艳魅惑"
    case sexy = "性感"
    case tempting = "诱惑"
    case youkaiF = "妖孽音女"
    case auntie = "大妈音"
    case oldWoman = "老年女声"
    case child = "童声"
    case teenBoy = "少年音"
    case youngMan = "青年音"
    case gentleman = "公子音"
    case ceo = "霸总音"
    case uncle = "大叔"
    case toughGuy = "硬汉音"
    case seductiveMale = "邪魅男声"
    case gentleMan = "温润男声"
    case emperor = "帝王音"
    case oldMan = "老年男声"
    case youkaiM = "妖孽音男"
    case villain = "反派音"
    case anchor = "播报员"
    case narrator = "旁白音"
    case whisper = "耳语呢喃"
    case innerVoice = "内心独白"
    case sleepy = "慵懒午夜"

    var id: String { rawValue }

    /// 图标
    var icon: String {
        switch self {
        case .natural: return "waveform"
        case .loli: return "figure.child"
        case .shota: return "figure.child"
        case .youngGirl: return "person.fill"
        case .sweetGirl: return "heart.fill"
        case .shaoYu: return "person.fill"
        case .youngWoman: return "person.fill"
        case .queen: return "crown.fill"
        case .enchantress: return "sparkles"
        case .sexy: return "fire.fill"
        case .tempting: return "eye.fill"
        case .youkaiF: return "sparkles"
        case .auntie: return "person.fill"
        case .oldWoman: return "person.fill"
        case .child: return "figure.child"
        case .teenBoy: return "figure.child"
        case .youngMan: return "person.fill"
        case .gentleman: return "person.fill"
        case .ceo: return "briefcase.fill"
        case .uncle: return "person.fill"
        case .toughGuy: return "dumbbell.fill"
        case .seductiveMale: return "person.crop.circle.fill"
        case .gentleMan: return "person.fill"
        case .emperor: return "crown.fill"
        case .oldMan: return "person.fill"
        case .youkaiM: return "sparkles"
        case .villain: return "theatermasks.fill"
        case .anchor: return "megaphone.fill"
        case .narrator: return "book.open.fill"
        case .whisper: return "speaker.wave.1"
        case .innerVoice: return "brain"
        case .sleepy: return "moon.stars.fill"
        }
    }

    /// 音调倍率（0.5 低沉 ~ 2.0 尖细）
    var pitch: Float {
        switch self {
        case .natural: return 1
        case .loli: return 1.58
        case .shota: return 1.45
        case .youngGirl: return 1.22
        case .sweetGirl: return 1.3
        case .shaoYu: return 1.05
        case .youngWoman: return 0.88
        case .queen: return 0.78
        case .enchantress: return 0.8
        case .sexy: return 0.86
        case .tempting: return 0.72
        case .youkaiF: return 0.96
        case .auntie: return 0.8
        case .oldWoman: return 0.75
        case .child: return 1.45
        case .teenBoy: return 1.15
        case .youngMan: return 1
        case .gentleman: return 0.9
        case .ceo: return 0.68
        case .uncle: return 0.72
        case .toughGuy: return 0.62
        case .seductiveMale: return 0.66
        case .gentleMan: return 0.95
        case .emperor: return 0.7
        case .oldMan: return 0.65
        case .youkaiM: return 0.85
        case .villain: return 0.88
        case .anchor: return 1
        case .narrator: return 0.95
        case .whisper: return 0.92
        case .innerVoice: return 0.9
        case .sleepy: return 0.84
        }
    }

    /// 语速系数（相对基准）
    var rateFactor: Float {
        switch self {
        case .natural: return 1
        case .loli: return 1.14
        case .shota: return 1.12
        case .youngGirl: return 1.06
        case .sweetGirl: return 1.08
        case .shaoYu: return 1
        case .youngWoman: return 0.92
        case .queen: return 0.85
        case .enchantress: return 0.78
        case .sexy: return 0.84
        case .tempting: return 0.7
        case .youkaiF: return 0.8
        case .auntie: return 0.9
        case .oldWoman: return 0.7
        case .child: return 1.1
        case .teenBoy: return 1.1
        case .youngMan: return 1.05
        case .gentleman: return 0.88
        case .ceo: return 0.85
        case .uncle: return 0.88
        case .toughGuy: return 0.9
        case .seductiveMale: return 0.8
        case .gentleMan: return 0.92
        case .emperor: return 0.82
        case .oldMan: return 0.68
        case .youkaiM: return 0.85
        case .villain: return 1.2
        case .anchor: return 1.18
        case .narrator: return 0.95
        case .whisper: return 0.72
        case .innerVoice: return 0.75
        case .sleepy: return 0.68
        }
    }

    /// 音量系数（0.0~1.0，降低音量模拟气声/耳语感）
    var volume: Float {
        switch self {
        case .natural: return 1
        case .loli: return 1
        case .shota: return 1
        case .youngGirl: return 1
        case .sweetGirl: return 1
        case .shaoYu: return 1
        case .youngWoman: return 1
        case .queen: return 1
        case .enchantress: return 0.92
        case .sexy: return 0.9
        case .tempting: return 0.8
        case .youkaiF: return 0.9
        case .auntie: return 1
        case .oldWoman: return 0.9
        case .child: return 1
        case .teenBoy: return 1
        case .youngMan: return 1
        case .gentleman: return 1
        case .ceo: return 1
        case .uncle: return 1
        case .toughGuy: return 1
        case .seductiveMale: return 0.94
        case .gentleMan: return 1
        case .emperor: return 1
        case .oldMan: return 0.9
        case .youkaiM: return 0.92
        case .villain: return 1
        case .anchor: return 1
        case .narrator: return 1
        case .whisper: return 0.6
        case .innerVoice: return 0.65
        case .sleepy: return 0.85
        }
    }

    /// 性别偏好：nil=不限, true=男, false=女
    var prefersMale: Bool? {
        switch self {
        case .natural: return nil
        case .loli: return false
        case .shota: return true
        case .youngGirl: return false
        case .sweetGirl: return false
        case .shaoYu: return false
        case .youngWoman: return false
        case .queen: return false
        case .enchantress: return false
        case .sexy: return false
        case .tempting: return false
        case .youkaiF: return false
        case .auntie: return false
        case .oldWoman: return false
        case .child: return nil
        case .teenBoy: return true
        case .youngMan: return true
        case .gentleman: return true
        case .ceo: return true
        case .uncle: return true
        case .toughGuy: return true
        case .seductiveMale: return true
        case .gentleMan: return true
        case .emperor: return true
        case .oldMan: return true
        case .youkaiM: return true
        case .villain: return nil
        case .anchor: return nil
        case .narrator: return nil
        case .whisper: return false
        case .innerVoice: return false
        case .sleepy: return false
        }
    }

    
    var hint: String {
        switch self {
        case .natural: return "系统默认声音"
        case .loli: return "高音调童声 · 稚嫩软萌 · 优先女声"
        case .shota: return "高音调男童 · 清脆稚嫩 · 优先男声"
        case .youngGirl: return "清亮轻快 · 优先女声"
        case .sweetGirl: return "软萌甜美 · 优先女声"
        case .shaoYu: return "青春中带成熟 · 优先女声"
        case .youngWoman: return "成熟磁性 · 优先女声"
        case .queen: return "低沉强势 · 俯视压迫感 · 优先女声"
        case .enchantress: return "低柔慵懒 · 略带气声 · 优先女声"
        case .sexy: return "性感热辣 · 略带气声 · 优先女声"
        case .tempting: return "低沉引诱 · 气声更重 · 优先女声"
        case .youkaiF: return "华丽荡漾 · 音调偏高 · 优先女声"
        case .auntie: return "厚实稳重 · 生活气息 · 优先女声"
        case .oldWoman: return "低沉缓慢 · 沙哑感 · 优先女声"
        case .child: return "高音调 · 接近童声"
        case .teenBoy: return "清爽阳光 · 优先男声"
        case .youngMan: return "自然有活力 · 男主基础声线"
        case .gentleman: return "温文儒雅带权势 · 优先男声"
        case .ceo: return "低沉自信 · 掌控感 · 优先男声"
        case .uncle: return "低沉缓慢 · 优先男声"
        case .toughGuy: return "低沉浑厚 · 力量感 · 优先男声"
        case .seductiveMale: return "低沉磁性 · 邪魅感 · 优先男声"
        case .gentleMan: return "温和平淡 · 男配声线"
        case .emperor: return "浑厚威严 · 字正腔圆 · 优先男声"
        case .oldMan: return "苍老缓慢 · 沉稳沙哑 · 优先男声"
        case .youkaiM: return "阴柔华丽 · 偏魅惑 · 优先男声"
        case .villain: return "夸张跳跃 · 情绪起伏感"
        case .anchor: return "快速清晰 · 新闻播报感"
        case .narrator: return "语流平稳 · 不抢戏 · 叙述感"
        case .whisper: return "轻声慢语 · 耳语感 · 优先女声"
        case .innerVoice: return "更轻更私密 · 沉思气声 · 优先女声"
        case .sleepy: return "极慢低柔 · 睡前氛围 · 优先女声"
        }
    }

}


// MARK: - 可选声音

struct VoiceOption: Identifiable, Hashable {
    let identifier: String
    let name: String
    let language: String
    let isMale: Bool

    var id: String { identifier }

    var displayName: String {
        let gender = isMale ? "男声" : "女声"
        return "\(name) · \(gender)"
    }
}

// MARK: - 朗读引擎

final class SpeechEngine: NSObject, ObservableObject {
    @Published private(set) var isSpeaking = false
    @Published private(set) var currentParagraph = 0
    @Published var autoAdvance = true

    // 音色设置（持久化）
    @Published var role: VoiceRole {
        didSet { defaults.set(role.rawValue, forKey: "voiceRole") }
    }
    @Published var voiceIdentifier: String? {
        didSet {
            if let value = voiceIdentifier {
                defaults.set(value, forKey: "voiceIdentifier")
            } else {
                defaults.removeObject(forKey: "voiceIdentifier")
            }
        }
    }
    @Published var pitchOverride: Float? {
        didSet {
            if let value = pitchOverride {
                defaults.set(value, forKey: "pitchOverride")
            } else {
                defaults.removeObject(forKey: "pitchOverride")
            }
        }
    }
    @Published var rateFactor: Float {
        didSet { defaults.set(rateFactor, forKey: "rateFactor") }
    }

    /// 试听中标志：试听结束不触发正文自动翻页
    private var isPreviewing = false

    private let synthesizer = AVSpeechSynthesizer()
    private var paragraphs: [String] = []
    /// 朗读完一段后的回调（由阅读器设置，用于同步高亮/滚动/进度）
    var onParagraphDone: ((Int) -> Void)?

    private let defaults = UserDefaults.standard

    override init() {
        let roleRaw = UserDefaults.standard.string(forKey: "voiceRole") ?? ""
        self.role = VoiceRole(rawValue: roleRaw) ?? .natural
        self.voiceIdentifier = UserDefaults.standard.string(forKey: "voiceIdentifier")
        self.pitchOverride = UserDefaults.standard.object(forKey: "pitchOverride") as? Float
        self.rateFactor = UserDefaults.standard.object(forKey: "rateFactor") as? Float ?? 1.0
        super.init()
        synthesizer.delegate = self
    }

    /// 设备上全部中文声音
    static func chineseVoices() -> [VoiceOption] {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("zh") }
            .map { voice in
                VoiceOption(
                    identifier: voice.identifier,
                    name: voice.name,
                    language: voice.language,
                    isMale: voice.gender == .male
                )
            }
            .sorted { $0.name < $1.name }
    }

    /// 按当前角色+手动选择解析出最终声音
    private func resolvedVoice() -> AVSpeechSynthesisVoice? {
        // 用户手动指定了声音，优先用
        if let identifier = voiceIdentifier,
           let voice = AVSpeechSynthesisVoice(identifier: identifier) {
            return voice
        }
        // 角色性别偏好自动匹配
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix("zh") }
        if let wantsMale = role.prefersMale {
            if let matched = voices.first(where: { ($0.gender == .male) == wantsMale }) {
                return matched
            }
        }
        return voices.first { $0.language == "zh-CN" } ?? voices.first
    }

    private var effectivePitch: Float {
        pitchOverride ?? role.pitch
    }

    /// 配置要朗读的全部段落，并从指定段落开始
    func configure(paragraphs: [String], startAt index: Int) {
        self.paragraphs = paragraphs
        currentParagraph = min(max(index, 0), max(paragraphs.count - 1, 0))
    }

    /// 开始/继续朗读
    func play() {
        if synthesizer.isPaused {
            synthesizer.continueSpeaking()
            isSpeaking = true
            return
        }
        guard !paragraphs.isEmpty else { return }
        speakCurrent()
    }

    /// 暂停
    func pause() {
        guard synthesizer.isSpeaking else { return }
        synthesizer.pauseSpeaking(at: .immediate)
        isSpeaking = false
    }

    /// 停止
    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
    }

    /// 跳到指定段落并从那里朗读
    func jump(to index: Int, autoPlay: Bool = true) {
        stop()
        currentParagraph = min(max(index, 0), max(paragraphs.count - 1, 0))
        onParagraphDone?(currentParagraph)
        if autoPlay { speakCurrent() }
    }

    /// 试听音色（不打断正文段落计数）
    func preview() {
        synthesizer.stopSpeaking(at: .immediate)
        isPreviewing = true
        let sample = "床前明月光，疑是地上霜。举头望明月，低头思故乡。"
        speak(text: sample, pitch: effectivePitch, rateFactor: rateFactor, volume: role.volume, voice: resolvedVoice())
        isSpeaking = true
    }

    /// 应用角色预设（同时清除手动音调覆盖，让角色生效）
    func applyRole(_ newRole: VoiceRole) {
        role = newRole
        pitchOverride = nil
        voiceIdentifier = nil
    }

    private func speakCurrent() {
        guard currentParagraph < paragraphs.count else {
            stop()
            return
        }
        let text = paragraphs[currentParagraph]
        guard !text.isEmpty else {
            advance()
            return
        }
        speak(text: text, pitch: effectivePitch, rateFactor: rateFactor, volume: role.volume, voice: resolvedVoice())
        isSpeaking = true
        onParagraphDone?(currentParagraph)
    }

    private func speak(text: String, pitch: Float, rateFactor: Float, volume: Float, voice: AVSpeechSynthesisVoice?) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice ?? AVSpeechSynthesisVoice(language: "zh-CN")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * rateFactor * 2
        utterance.pitchMultiplier = pitch
        utterance.volume = volume
        synthesizer.speak(utterance)
    }

    private func advance() {
        let next = currentParagraph + 1
        if next < paragraphs.count {
            currentParagraph = next
            speakCurrent()
        } else {
            stop()
        }
    }
}

// MARK: - AVSpeechSynthesizerDelegate

extension SpeechEngine: AVSpeechSynthesizerDelegate {
    func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        // AVSpeech 代理回调在后台线程，UI 状态更新切回主线程
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if self.isPreviewing {
                self.isPreviewing = false
                return
            }
            guard self.isSpeaking else { return }
            if self.autoAdvance {
                self.advance()
            } else {
                self.isSpeaking = false
            }
        }
    }

    func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didCancel utterance: AVSpeechUtterance
    ) {
        DispatchQueue.main.async { [weak self] in
            self?.isSpeaking = false
        }
    }
}
