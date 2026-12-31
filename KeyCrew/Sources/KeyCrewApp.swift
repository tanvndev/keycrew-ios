import SwiftUI

@main
struct KeyCrewApp: App {
    @StateObject private var previewStore = PreviewStore()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(previewStore)
        }
    }
}
