import SwiftUI

private enum AppTab: Hashable {
    case presence
    case settings
    case logs
}

struct ContentView: View {
    @EnvironmentObject private var controller: RPCController
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var updateChecker: UpdateChecker
    @Environment(\.openURL) private var openURL
    @State private var showSetupSheet = false
    @State private var selectedTab: AppTab = .presence

    var body: some View {
        ZStack {
            if !settings.hasCompletedOnboarding {
                OnboardingView {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.88)) {
                        selectedTab = .settings
                        settings.hasSeenSetupGuide = true
                        settings.hasCompletedOnboarding = true
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
                .zIndex(1)
            } else {
                TabView(selection: $selectedTab) {
                    NowPlayingView(onOpenSetup: { showSetupSheet = true })
                        .tabItem {
                            Label("Presence", systemImage: "waveform.circle.fill")
                        }
                        .tag(AppTab.presence)

                    SettingsView(onOpenSetup: { showSetupSheet = true })
                        .tabItem {
                            Label("Settings", systemImage: "gearshape.fill")
                        }
                        .tag(AppTab.settings)

                    LogsView()
                        .tabItem {
                            Label("Logs", systemImage: "terminal.fill")
                        }
                        .tag(AppTab.logs)
                }
                .sheet(isPresented: $showSetupSheet) {
                    SetupSheetView()
                }
                .transition(.opacity)
                .zIndex(0)
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.88), value: settings.hasCompletedOnboarding)
        .alert(
            "Update Available",
            isPresented: Binding(
                get: { settings.hasCompletedOnboarding && updateChecker.showUpdateAlert && updateChecker.availableUpdate != nil },
                set: { if !$0 { updateChecker.dismissCurrentAlert() } }
            ),
            presenting: updateChecker.availableUpdate
        ) { update in
            Button("Download Update") {
                openURL(update.releaseURL)
                updateChecker.dismissCurrentAlert()
            }
            Button("Later", role: .cancel) {
                updateChecker.dismissCurrentAlert()
            }
        } message: { update in
            Text("iPresence v\(update.version) is available (you have v\(updateChecker.currentVersion)). Tap Download Update to open the latest release.")
        }
    }
}