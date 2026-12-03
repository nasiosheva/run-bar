import XCTest
@testable import Runbar

final class CommandMonitorTests: XCTestCase {
    func testOnlyMatchesConfiguredCommandTargets() async throws {
        let provider = StubProcessProvider(records: [
            ProcessRecord(processID: 10, executablePath: "/opt/homebrew/bin/docker"),
            ProcessRecord(processID: 11, executablePath: "/usr/bin/git")
        ])
        let monitor = CommandMonitor(provider: provider)
        let targets = [
            MonitoredTarget(
                id: "docker",
                name: "Docker CLI",
                kind: .command,
                executablePath: "/opt/homebrew/bin/docker"
            ),
            MonitoredTarget(
                id: "git",
                name: "Git",
                kind: .command,
                executablePath: "/usr/bin/git"
            )
        ]

        let result = try await monitor.runningCommands(for: [targets[0]]) { _, _ in
            Date(timeIntervalSince1970: 1)
        }

        XCTAssertEqual(result.map(\.processID), [10])
    }

    func testDoesNotTreatServiceTargetsAsRunningCommands() async throws {
        let provider = StubProcessProvider(records: [
            ProcessRecord(processID: 10, executablePath: "/opt/homebrew/bin/colima")
        ])
        let monitor = CommandMonitor(provider: provider)
        let service = MonitoredTarget(
            id: "colima",
            name: "Colima",
            kind: .service,
            executablePath: "/opt/homebrew/bin/colima"
        )

        let result = try await monitor.runningCommands(for: [service]) { _, _ in Date() }

        XCTAssertTrue(result.isEmpty)
    }
}

private struct StubProcessProvider: ProcessSnapshotProviding {
    let records: [ProcessRecord]
    func snapshot(matchingExecutableNames: Set<String>) async throws -> [ProcessRecord] { records }
}
