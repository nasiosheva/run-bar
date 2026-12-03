import XCTest
@testable import Runbar

final class ServiceActionsTests: XCTestCase {
    func testColimaHasExplicitStartAndStopCommands() {
        let target = MonitoredTarget(
            id: "colima-service", name: "Colima", kind: .service,
            executablePath: "/opt/homebrew/bin/colima", probeArguments: ["status"]
        )
        let actions = ServiceActions()
        XCTAssertEqual(actions.arguments(for: target, action: .start), ["start"])
        XCTAssertEqual(actions.arguments(for: target, action: .stop), ["stop"])
    }

    func testOtherTargetsCannotUseServiceActions() {
        let actions = ServiceActions()
        let docker = MonitoredTarget(
            id: "docker-service", name: "Docker", kind: .service,
            executablePath: "/opt/homebrew/bin/docker"
        )
        let spoofed = MonitoredTarget(
            id: "colima-service", name: "Other", kind: .service,
            executablePath: "/bin/echo"
        )
        XCTAssertNil(actions.arguments(for: docker, action: .stop))
        XCTAssertNil(actions.arguments(for: spoofed, action: .start))
    }
}
