import XCTest
@testable import Runbar

final class LocalServerMonitorTests: XCTestCase {
    func testParsesAndDeduplicatesListeners() {
        let output = """
        p123
        cnode
        n127.0.0.1:3000
        n127.0.0.1:3000
        n*:8080
        p456
        cpython3
        n[::1]:8000
        """
        let servers = LocalServerMonitor.parse(output)
        XCTAssertEqual(servers.count, 3)
        XCTAssertTrue(servers.contains(LocalServer(processID: 123, name: "node", endpoint: "127.0.0.1:3000")))
        XCTAssertTrue(servers.contains(LocalServer(processID: 456, name: "python3", endpoint: "[::1]:8000")))
    }

    func testIgnoresIncompleteRecords() {
        XCTAssertTrue(LocalServerMonitor.parse("n*:3000\np12\nn*:4000\n").isEmpty)
    }
}
