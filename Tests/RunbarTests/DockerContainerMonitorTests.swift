import XCTest
@testable import Runbar

final class DockerContainerMonitorTests: XCTestCase {
    func testParsesContainerJSONLines() throws {
        let output = """
        {"ID":"abc123","Names":"backend","State":"running","Extra":"ignored"}
        {"ID":"def456","Names":"db","State":"running"}
        """
        let containers = try DockerContainerMonitor.parse(output)
        XCTAssertEqual(containers.map(\.name), ["backend", "db"])
        XCTAssertEqual(containers.first?.state, "running")
    }

    func testEmptyOutputHasNoContainers() throws {
        XCTAssertTrue(try DockerContainerMonitor.parse("").isEmpty)
    }

    func testInvalidOutputIsNotReportedAsEmpty() {
        XCTAssertThrowsError(try DockerContainerMonitor.parse("{invalid"))
    }
}
