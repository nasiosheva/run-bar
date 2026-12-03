import Combine
import Foundation

@MainActor
final class MonitoringCoordinator: ObservableObject {
    @Published private(set) var targets: [MonitoredTarget]
    @Published private(set) var runningCommands: [RunningCommand] = []
    @Published private(set) var serviceSnapshots: [ServiceSnapshot] = []
    @Published private(set) var recommendations: [Recommendation]
    @Published private(set) var monitoringError: String?
    @Published private(set) var hasCheckedCommands = false
    @Published private(set) var actionMessage: String?
    @Published private(set) var actionInProgress = false
    @Published var localServersEnabled: Bool {
        didSet {
            UserDefaults.standard.set(localServersEnabled, forKey: "localServersEnabled")
            if !localServersEnabled {
                localServers = []
                localServersError = nil
            } else {
                Task { await refreshLocalServers() }
            }
        }
    }
    @Published private(set) var localServers: [LocalServer] = []
    @Published private(set) var localServersError: String?
    @Published var dockerContainersEnabled: Bool {
        didSet {
            UserDefaults.standard.set(dockerContainersEnabled, forKey: "dockerContainersEnabled")
            if !dockerContainersEnabled {
                dockerContainers = []
                dockerContainersError = nil
            } else {
                Task { await refreshDockerContainers() }
            }
        }
    }
    @Published private(set) var dockerContainers: [DockerContainer] = []
    @Published private(set) var dockerContainersError: String?

    private let settingsStore: SettingsStoring
    private let commandMonitor: CommandMonitor
    private let serviceProbe: ServiceProbing
    private let serviceActions = ServiceActions()
    private var monitorTask: Task<Void, Never>?
    private var firstSeen: [String: Date] = [:]
    private var lastServiceCheck = Date.distantPast
    private var lastLocalServerCheck = Date.distantPast
    private var lastDockerCheck = Date.distantPast

    init(
        settingsStore: SettingsStoring = JSONSettingsStore(),
        commandMonitor: CommandMonitor = CommandMonitor(),
        serviceProbe: ServiceProbing = CLIServiceProbe(),
        catalog: RecommendationCatalog = RecommendationCatalog()
    ) {
        self.settingsStore = settingsStore
        self.commandMonitor = commandMonitor
        self.serviceProbe = serviceProbe
        self.localServersEnabled = UserDefaults.standard.bool(forKey: "localServersEnabled")
        self.dockerContainersEnabled = UserDefaults.standard.bool(forKey: "dockerContainersEnabled")
        let loadedTargets = settingsStore.loadTargets()
        self.targets = loadedTargets
        let selected = Set(loadedTargets.map(\.id))
        self.recommendations = catalog.recommendations().filter { !selected.contains($0.id) }
    }

    func start() {
        guard monitorTask == nil else { return }
        monitorTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refreshCommands()
                if let self, Date().timeIntervalSince(self.lastServiceCheck) >= 15 {
                    await self.refreshServices()
                }
                if let self, self.localServersEnabled,
                   Date().timeIntervalSince(self.lastLocalServerCheck) >= 15 {
                    await self.refreshLocalServers()
                }
                if let self, self.dockerContainersEnabled,
                   Date().timeIntervalSince(self.lastDockerCheck) >= 15 {
                    await self.refreshDockerContainers()
                }
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    func stop() {
        monitorTask?.cancel()
        monitorTask = nil
    }

    func supportsActions(_ target: MonitoredTarget) -> Bool {
        serviceActions.arguments(for: target, action: .stop) != nil
    }

    var stoppableTargets: [MonitoredTarget] {
        targets.filter { target in
            supportsActions(target) && serviceSnapshots.contains {
                $0.targetID == target.id && $0.status == .running
            }
        }
    }

    func perform(_ action: ServiceAction, on requestedTargets: [MonitoredTarget]) {
        guard !actionInProgress else { return }
        let selected = requestedTargets.filter { requested in
            targets.contains(requested) && supportsActions(requested)
        }
        guard !selected.isEmpty else { return }
        actionInProgress = true
        actionMessage = nil
        Task {
            var failures: [String] = []
            for target in selected {
                if let error = await serviceActions.run(target, action: action) {
                    failures.append("\(target.name): \(error)")
                }
            }
            await refreshServices()
            actionMessage = failures.isEmpty ? "Aksi selesai." : failures.joined(separator: "\n")
            actionInProgress = false
        }
    }

    func add(_ target: MonitoredTarget) {
        guard !targets.contains(where: { $0.id == target.id }) else { return }
        targets.append(target)
        settingsStore.saveTargets(targets)
        refreshRecommendations()
        Task {
            await refreshCommands()
            await refreshServices()
        }
    }

    func addCustomCommand(name: String, executablePath: String) {
        let path = URL(fileURLWithPath: executablePath).standardizedFileURL.path
        let target = MonitoredTarget(
            id: "custom-\(UUID().uuidString)",
            name: name,
            kind: .command,
            executablePath: path
        )
        add(target)
    }

    func remove(_ target: MonitoredTarget) {
        targets.removeAll { $0.id == target.id }
        settingsStore.saveTargets(targets)
        firstSeen = firstSeen.filter { !$0.key.hasPrefix("\(target.id):") }
        refreshRecommendations()
        Task {
            await refreshCommands()
            await refreshServices()
        }
    }

    private func refreshRecommendations() {
        let selected = Set(targets.map(\.id))
        recommendations = RecommendationCatalog()
            .recommendations()
            .filter { !selected.contains($0.id) }
    }

    private func refreshCommands() async {
        do {
            let commands = try await commandMonitor.runningCommands(for: targets) { [weak self] targetID, pid in
                let key = "\(targetID):\(pid)"
                if let firstSeen = self?.firstSeen[key] {
                    return firstSeen
                }
                let now = Date()
                self?.firstSeen[key] = now
                return now
            }
            runningCommands = commands
            monitoringError = nil
            hasCheckedCommands = true
            let activeKeys = Set(commands.map { "\($0.targetID):\($0.processID)" })
            firstSeen = firstSeen.filter { activeKeys.contains($0.key) }
        } catch {
            monitoringError = "Daftar proses tidak dapat dibaca."
            hasCheckedCommands = true
        }
    }

    private func refreshServices() async {
        let serviceTargets = targets.filter { $0.kind == .service }
        serviceSnapshots = await withTaskGroup(of: ServiceSnapshot.self) { group in
            for target in serviceTargets {
                group.addTask { await self.serviceProbe.check(target) }
            }
            var snapshots: [ServiceSnapshot] = []
            for await snapshot in group {
                snapshots.append(snapshot)
            }
            return snapshots.sorted { $0.name < $1.name }
        }
        lastServiceCheck = Date()
    }

    private func refreshLocalServers() async {
        guard localServersEnabled else { return }
        do {
            let servers = try await LocalServerMonitor().snapshot()
            guard localServersEnabled else { return }
            localServers = servers
            localServersError = nil
        } catch {
            guard localServersEnabled else { return }
            localServersError = "Server lokal tidak dapat diperiksa."
        }
        lastLocalServerCheck = Date()
    }

    private func refreshDockerContainers() async {
        guard dockerContainersEnabled else { return }
        do {
            let containers = try await DockerContainerMonitor().snapshot()
            guard dockerContainersEnabled else { return }
            dockerContainers = containers
            dockerContainersError = nil
        } catch {
            guard dockerContainersEnabled else { return }
            dockerContainersError = "Container tidak dapat diperiksa; pastikan Docker tersedia."
        }
        lastDockerCheck = Date()
    }
}
