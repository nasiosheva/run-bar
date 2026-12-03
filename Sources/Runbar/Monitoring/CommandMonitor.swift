import Foundation

struct CommandMonitor {
    private let provider: ProcessSnapshotProviding

    init(provider: ProcessSnapshotProviding = SystemProcessSnapshotProvider()) {
        self.provider = provider
    }

    func runningCommands(
        for targets: [MonitoredTarget],
        firstObservedAt: (String, Int32) -> Date
    ) async throws -> [RunningCommand] {
        let commandTargets = targets.filter { $0.kind == .command }
        let executableNames = Set(commandTargets.map {
            URL(fileURLWithPath: $0.executablePath).lastPathComponent.lowercased()
        })
        let processRecords = try await provider.snapshot(matchingExecutableNames: executableNames)

        return processRecords.flatMap { process in
            commandTargets.compactMap { target in
                guard Self.matches(process.executablePath, target.executablePath) else { return nil }
                return RunningCommand(
                    targetID: target.id,
                    targetName: target.name,
                    processID: process.processID,
                    executablePath: process.executablePath,
                    firstObservedAt: firstObservedAt(target.id, process.processID)
                )
            }
        }
    }

    private static func matches(_ processPath: String, _ targetPath: String) -> Bool {
        URL(fileURLWithPath: processPath).standardizedFileURL.path
            .caseInsensitiveCompare(URL(fileURLWithPath: targetPath).standardizedFileURL.path) == .orderedSame
    }
}
