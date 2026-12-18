import SwiftUI
import UIKit

struct RootView: View {
    @EnvironmentObject var store: Store
    @Environment(\.scenePhase) private var phase
    @State private var tab = 0

    init() {
        let a = UITabBarAppearance()
        a.configureWithOpaqueBackground()
        a.backgroundColor = UIColor(red: 0.039, green: 0.043, blue: 0.055, alpha: 1)
        a.shadowColor = UIColor(red: 0.141, green: 0.161, blue: 0.220, alpha: 1)
        UITabBar.appearance().standardAppearance = a
        UITabBar.appearance().scrollEdgeAppearance = a
    }

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()

            TabView(selection: $tab) {
                ScheduleView()
                    .tabItem { Label("排班", systemImage: "calendar") }
                    .tag(0)

                TransferView()
                    .tabItem { Label("传", systemImage: "arrow.up.arrow.down") }
                    .tag(1)

                CommandView()
                    .tabItem { Label("令", systemImage: "terminal") }
                    .tag(2)

                WriteView()
                    .tabItem { Label("写", systemImage: "square.and.pencil") }
                    .tag(3)
            }
            .tint(Theme.ac)
        }
        .task {
            await store.refresh()
        }
        .onChange(of: phase) { p in
            if p == .active {
                Task { await store.refresh() }
            }
        }
    }
}
