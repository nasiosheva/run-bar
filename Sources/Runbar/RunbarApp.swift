import SwiftUI
import AppKit

@main
@MainActor
struct RunbarApp: App {
    @StateObject private var coordinator: MonitoringCoordinator

    init() {
        let coordinator = MonitoringCoordinator()
        _coordinator = StateObject(wrappedValue: coordinator)
        NSApplication.shared.setActivationPolicy(.accessory)
        coordinator.start()
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarView()
                .environmentObject(coordinator)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "waveform.path.ecg")
                if !coordinator.runningCommands.isEmpty {
                    Text("\(coordinator.runningCommands.count)")
                }
            }
        }
        .menuBarExtraStyle(.window)

        Window("Pengaturan Runbar", id: "settings") {
            SettingsView()
                .environmentObject(coordinator)
        }
        .windowResizability(.contentSize)
    }
}
