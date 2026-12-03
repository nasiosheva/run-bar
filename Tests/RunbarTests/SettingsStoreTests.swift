import XCTest
@testable import Runbar

final class SettingsStoreTests: XCTestCase {
    func testPersistsSelectedTargets() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = JSONSettingsStore(
            fileURL: directory.appendingPathComponent("targets.json")
        )
        let targets = [
            MonitoredTarget(
                id: "docker-command",
                name: "Docker CLI",
                kind: .command,
                executablePath: "/opt/homebrew/bin/docker"
            ),
            MonitoredTarget(
                id: "colima-service",
                name: "Colima",
                kind: .service,
                executablePath: "/opt/homebrew/bin/colima",
                probeArguments: ["status"]
            )
        ]

        store.saveTargets(targets)

        XCTAssertEqual(store.loadTargets(), targets)
    }
}
