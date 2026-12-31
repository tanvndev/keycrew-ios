import SwiftUI

enum AppTab: Hashable {
    case home
    case playground
    case characters
    case guide
}

struct RootTabView: View {
    @State private var selectedTab: AppTab = .home

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView(selectedTab: $selectedTab)
                .tabItem {
                    Label("Trang chủ", systemImage: "house.fill")
                }
                .tag(AppTab.home)

            PlaygroundView()
                .tabItem {
                    Label("Thử gõ", systemImage: "keyboard")
                }
                .tag(AppTab.playground)

            CharactersView()
                .tabItem {
                    Label("Nhân vật", systemImage: "sparkles")
                }
                .tag(AppTab.characters)

            SetupGuideView()
                .tabItem {
                    Label("Hướng dẫn", systemImage: "checklist")
                }
                .tag(AppTab.guide)
        }
        .tint(Color("AccentColor"))
    }
}
