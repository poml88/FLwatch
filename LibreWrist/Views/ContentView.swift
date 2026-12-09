//
//  ContentView.swift
//  LibreWrist
//
//  Created by Peter Müller on 29.07.24.
//

import SwiftUI
import OSLog

struct ContentView: View {

//    @StateObject var watchConnector = WatchConnectivityManager()

    @State var selectedTab = "Home"
    @State private var isShowingInsulinEntry = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView (selection:$selectedTab){

            PhoneAppHomeView(selectedTab: $selectedTab)
                .tabItem {
                    Image(systemName: "house")
//                    Text ("Tab 1")
                }
                .tag("Home")

            PhoneAppNotificationsView()
                .tabItem {
                    Image(systemName: "bell.badge")
                }
                .tag("Alerts")

            PhoneAppConnectView()
//                .environmentObject(watchConnector)
                .tabItem {
                    Image(systemName: "app.connected.to.app.below.fill")
//                    Text ("Tab 2")
                }
                .tag("Connect")

            NavigationStack {
                PhoneAppSettingsView()
            }
            .tabItem {
                Image(systemName: "gear")
//                    Text ("Tab 2")
            }
            .tag("Settings")

            PhoneAppDonateView()
                .tabItem {
                    Image(systemName: "hand.thumbsup")
//                    Text ("Tab 3")
                }
                .tag("Donate")
        }
        // The "+" button of the Home Screen widgets asks for the insulin entry screen.
        .sheet(isPresented: $isShowingInsulinEntry) {
            PhoneAppInsulinDeliveryView()
        }
        .onReceive(NotificationCenter.default.publisher(for: OpenInsulinEntryIntent.requestNotification).receive(on: RunLoop.main)) { _ in
            showInsulinEntryIfRequested()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                showInsulinEntryIfRequested()
            }
        }
        .onAppear {
            showInsulinEntryIfRequested()
        }
//        .padding()
    }

    private func showInsulinEntryIfRequested() {
        guard UserDefaults.group.bool(forKey: OpenInsulinEntryIntent.requestKey) else { return }
        UserDefaults.group.set(false, forKey: OpenInsulinEntryIntent.requestKey)
        selectedTab = "Home"
        isShowingInsulinEntry = true
    }
}



#Preview {
    ContentView()
//        .environment(History.test)
//        .environment(LibreLinkUpHistory.shared)
//        .environment(SensorSettingsSingleton.shared)
//        .environment(CurrentIOBSingleton.shared)
//        .environment(InsulinDeliveryHistorySingleton.shared)
        .environment(\.locale, .init(identifier: "de"))
}
