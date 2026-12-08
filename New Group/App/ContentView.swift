
import SwiftUI

// MARK: - 앱의 메인 화면

struct ContentView: View {

    @State private var selectedTab = 0

    @StateObject private var gameStore = GameStore()

    @AppStorage("hasUnlockedExplore")
    private var hasUnlockedExplore = false

    private var tabSelection: Binding<Int> {
        Binding(
            get: {
                selectedTab
            },
            set: { newTab in

                // 몬스터를 선택하기 전에는 탐험 탭 진입 차단
                if newTab == 1 && !hasUnlockedExplore {
                    return
                }

                selectedTab = newTab
            }
        )
    }

    var body: some View {

        TabView(selection: tabSelection) {

            HomeView(selectedTab: $selectedTab)
                .tabItem {
                    Label("홈", systemImage: "house.fill")
                }
                .tag(0)

            ReviewView(selectedTab: $selectedTab)
                .tabItem {
                    Label("탐험", systemImage: "book.fill")
                }
                .tag(1)

            CollectionView()
                .tabItem {
                    Label("도감", systemImage: "books.vertical.fill")
                }
                .tag(2)

            TownView()
                .tabItem {
                    Label("타운", systemImage: "house.lodge.fill")
                }
                .tag(3)
        }
        .tint(AppTheme.primary)
        .environmentObject(gameStore)
    }
}

#Preview {
    ContentView()
}
