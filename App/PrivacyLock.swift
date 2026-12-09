import Foundation
import LocalAuthentication
import SwiftUI

// MARK: - 私密文件锁

@MainActor
final class PrivacyLock: ObservableObject {
    @Published private(set) var isUnlocked = false
    @Published var lockMessage: String?
    @Published var showAlert = false

    private var context: LAContext?

    /// 发起 Face ID / Touch ID 验证
    func unlock(reason: String = "验证以查看私密文件") {
        let context = LAContext()
        self.context = context
        var error: NSError?

        // 检查设备是否支持生物识别
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            // 不支持生物识别时，系统会自动回退到设备密码
            lockMessage = "此设备未设置锁屏密码，无法使用私密文件锁。请先在「设置」中设置锁屏密码。"
            showAlert = true
            isUnlocked = false
            return
        }

        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { [weak self] success, error in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if success {
                    self.isUnlocked = true
                } else {
                    self.isUnlocked = false
                    if let error {
                        self.lockMessage = Self.describe(error)
                        self.showAlert = true
                    }
                }
            }
        }
    }

    func lock() {
        isUnlocked = false
        context = nil
    }

    private static func describe(_ error: Error) -> String {
        guard let laError = error as? LAError else {
            return "验证失败：\(error.localizedDescription)"
        }
        switch laError.code {
        case .userCancel: return "已取消验证"
        case .userFallback: return "已选择使用密码"
        case .authenticationFailed: return "验证失败，请重试"
        case .passcodeNotSet: return "设备未设置锁屏密码"
        case .biometryNotAvailable: return "此设备不支持生物识别"
        case .biometryNotEnrolled: return "未录入指纹或面容，请先在系统设置中录入"
        case .biometryLockout: return "验证失败次数过多已锁定，请用设备密码解锁后重试"
        default: return "验证失败：\(laError.localizedDescription)"
        }
    }
}
