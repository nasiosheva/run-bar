import SwiftUI

struct MenuBarView: View {
    @EnvironmentObject private var coordinator: MonitoringCoordinator
    @Environment(\.openWindow) private var openWindow
    @State private var confirmingStopAll = false
    @State private var targetToStop: MonitoredTarget?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Runbar").font(.headline)
                Spacer()
                Button {
                    openWindow(id: "settings")
                    NSApplication.shared.activate(ignoringOtherApps: true)
                } label: {
                    Image(systemName: "gearshape")
                }
                .buttonStyle(.plain)
                .help("Pengaturan")
            }

            Divider()

            Group {
                Text("Perintah berjalan")
                    .font(.subheadline.weight(.semibold))
                if let error = coordinator.monitoringError {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.orange)
                } else if coordinator.runningCommands.isEmpty {
                    Text("Tidak ada perintah yang terpantau.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(coordinator.runningCommands) { command in
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(command.targetName)
                                Text("PID \(command.processID) · \(command.executablePath)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "terminal")
                        }
                    }
                }
            }

            Divider()

            if coordinator.targets.contains(where: { $0.kind == .command }) {
                Group {
                    Text("Target command")
                        .font(.subheadline.weight(.semibold))
                    ForEach(coordinator.targets.filter { $0.kind == .command }) { target in
                        HStack {
                            Text(target.name)
                            Spacer()
                            if !coordinator.hasCheckedCommands || coordinator.monitoringError != nil {
                                Text("Tidak diketahui")
                            } else if coordinator.runningCommands.contains(where: { $0.targetID == target.id }) {
                                Text("Aktif")
                            } else {
                                Text("Tidak terdeteksi")
                            }
                        }
                        .font(.caption)
                        Text("Stop tidak tersedia").font(.caption2).foregroundStyle(.secondary)
                    }
                }
                Divider()
            }

            if coordinator.localServersEnabled {
                Group {
                    Text("Server lokal")
                        .font(.subheadline.weight(.semibold))
                    if let error = coordinator.localServersError {
                        Text(error).foregroundStyle(.orange)
                    } else if coordinator.localServers.isEmpty {
                        Text("Tidak ada TCP listener yang terdeteksi.")
                            .foregroundStyle(.secondary)
                    } else {
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: 4) {
                                ForEach(coordinator.localServers) { server in
                                    Text("\(server.name) · PID \(server.processID) · \(server.endpoint)")
                                        .font(.caption)
                                        .textSelection(.enabled)
                                }
                            }
                        }
                        .frame(maxHeight: 150)
                    }
                }
                Divider()
            }

            if coordinator.dockerContainersEnabled {
                Group {
                    Text("Container Docker")
                        .font(.subheadline.weight(.semibold))
                    if let error = coordinator.dockerContainersError {
                        Text(error).foregroundStyle(.orange)
                    } else if coordinator.dockerContainers.isEmpty {
                        Text("Tidak ada container berjalan yang terdeteksi.")
                            .foregroundStyle(.secondary)
                    } else {
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: 4) {
                                ForEach(coordinator.dockerContainers) { container in
                                    Text("\(container.name) · \(container.state) · Stop tidak tersedia")
                                        .font(.caption)
                                }
                            }
                        }
                        .frame(maxHeight: 150)
                    }
                }
                Divider()
            }

            Group {
                Text("Layanan")
                    .font(.subheadline.weight(.semibold))
                if coordinator.serviceSnapshots.isEmpty {
                    Text("Belum ada layanan dipantau.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(coordinator.serviceSnapshots) { snapshot in
                        VStack(alignment: .leading) {
                            HStack {
                                Circle()
                                    .fill(color(for: snapshot.status))
                                    .frame(width: 8, height: 8)
                                Text(snapshot.name)
                                Spacer()
                                Text(label(for: snapshot.status))
                                    .foregroundStyle(.secondary)
                                if let target = coordinator.targets.first(where: { $0.id == snapshot.targetID }),
                                   coordinator.supportsActions(target) {
                                    if snapshot.status == .stopped {
                                        Button("Start") { coordinator.perform(.start, on: [target]) }
                                            .disabled(coordinator.actionInProgress)
                                    } else if snapshot.status == .running {
                                        Button("Stop") { targetToStop = target }
                                            .disabled(coordinator.actionInProgress)
                                    }
                                }
                            }
                            if let target = coordinator.targets.first(where: { $0.id == snapshot.targetID }),
                               !coordinator.supportsActions(target) {
                                Text("Start/Stop tidak tersedia untuk target ini.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    if !coordinator.stoppableTargets.isEmpty {
                        Button("Stop All") { confirmingStopAll = true }
                            .disabled(coordinator.actionInProgress)
                    }
                }
                if let message = coordinator.actionMessage {
                    Text(message).font(.caption)
                }
            }

            Divider()
            HStack {
                Spacer()
                Button {
                    NSApplication.shared.terminate(nil)
                } label: {
                    Image(systemName: "power")
                }
                    .help("Keluar")
                    .accessibilityLabel("Keluar")
                    .keyboardShortcut("q")
            }
        }
        .padding(14)
        .frame(width: 360)
        .task { coordinator.start() }
        .alert("Hentikan semua layanan yang didukung?", isPresented: $confirmingStopAll) {
            Button("Batal", role: .cancel) {}
            Button("Stop All", role: .destructive) {
                coordinator.perform(.stop, on: coordinator.stoppableTargets)
            }
        } message: {
            Text("Hanya layanan terpilih yang mendukung Stop. Menghentikan Colima juga menghentikan Docker dan container aktif.")
        }
        .alert("Hentikan layanan?", isPresented: Binding(
            get: { targetToStop != nil },
            set: { if !$0 { targetToStop = nil } }
        ), presenting: targetToStop) { target in
            Button("Batal", role: .cancel) { targetToStop = nil }
            Button("Stop", role: .destructive) {
                coordinator.perform(.stop, on: [target])
                targetToStop = nil
            }
        } message: { target in
            Text("Hentikan \(target.name)? Jika ini Colima, Docker dan container aktif juga akan berhenti.")
        }
    }

    private func label(for status: ServiceStatus) -> String {
        switch status {
        case .running: "Aktif"
        case .stopped: "Berhenti"
        case .unavailable: "Tidak tersedia"
        case .unknown: "Tidak diketahui"
        }
    }

    private func color(for status: ServiceStatus) -> Color {
        switch status {
        case .running: .green
        case .stopped: .gray
        case .unavailable, .unknown: .orange
        }
    }
}
