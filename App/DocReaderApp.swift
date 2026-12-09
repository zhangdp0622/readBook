import SwiftUI

@main
struct DocReaderApp: App {
    @StateObject private var store = DocumentStore()
    @StateObject private var settings = ReadingSettings()
    @StateObject private var privacy = PrivacyLock()

    var body: some Scene {
        WindowGroup {
            LibraryView()
                .environmentObject(store)
                .environmentObject(settings)
                .environmentObject(privacy)
                // 处理微信/浏览器「用其他应用打开」或文件 App 分享进来的文档
                .onOpenURL { url in
                    store.importDocument(from: url)
                }
        }
    }
}
