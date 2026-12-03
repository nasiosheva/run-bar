import XCTest
@testable import Runbar

final class ProcessRunnerTests: XCTestCase {
    func testCapturesOutputWithoutShellInterpolation() async {
        let result = await ProcessRunner().run(
            executablePath: "/usr/bin/printf",
            arguments: ["%s", "safe output"]
        )

        XCTAssertEqual(result.exitCode, 0)
        XCTAssertFalse(result.timedOut)
        XCTAssertEqual(result.standardOutput, "safe output")
    }

    func testTimeoutTerminatesLongRunningCommand() async {
        let startedAt = Date()
        let result = await ProcessRunner().run(
            executablePath: "/bin/sleep",
            arguments: ["5"],
            timeout: 0.1
        )

        XCTAssertTrue(result.timedOut)
        XCTAssertLessThan(Date().timeIntervalSince(startedAt), 2)
    }

    func testChildHoldingOutputPipeDoesNotHangCompletion() async {
        let startedAt = Date()
        let result = await ProcessRunner().run(
            executablePath: "/bin/sh",
            arguments: ["-c", "sleep 0.3 & exit 0"],
            timeout: 2
        )

        XCTAssertEqual(result.exitCode, 0)
        XCTAssertLessThan(Date().timeIntervalSince(startedAt), 1)
    }
}
