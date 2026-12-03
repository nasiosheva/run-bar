import Foundation
import Darwin

struct ProcessResult {
    let exitCode: Int32
    let timedOut: Bool
    let standardOutput: String
    let standardError: String
}

private final class ProcessRunState: @unchecked Sendable {
    private let lock = NSLock()
    private var completed = false
    private var didTimeOut = false

    func markTimedOut() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard !completed else { return false }
        didTimeOut = true
        return true
    }

    func result(exitCode: Int32, standardOutput: String, standardError: String) -> ProcessResult? {
        lock.lock()
        defer { lock.unlock() }
        guard !completed else { return nil }
        completed = true
        return ProcessResult(
            exitCode: exitCode,
            timedOut: didTimeOut,
            standardOutput: standardOutput,
            standardError: standardError
        )
    }
}

private final class ProcessOutputCapture: @unchecked Sendable {
    private let lock = NSLock()
    private var value = Data()
    private let maximumBytes = 32 * 1_024

    func append(_ data: Data) {
        lock.lock()
        let remaining = maximumBytes - value.count
        if remaining > 0 {
            value.append(data.prefix(remaining))
        }
        lock.unlock()
    }

    func text() -> String {
        lock.lock()
        defer { lock.unlock() }
        return String(decoding: value, as: UTF8.self)
    }
}

struct ProcessRunner {
    func run(
        executablePath: String,
        arguments: [String],
        timeout: TimeInterval = 5
    ) async -> ProcessResult {
        await withCheckedContinuation { continuation in
            let process = Process()
            let standardOutput = Pipe()
            let standardError = Pipe()
            let stdoutCapture = ProcessOutputCapture()
            let stderrCapture = ProcessOutputCapture()
            let state = ProcessRunState()

            process.executableURL = URL(fileURLWithPath: executablePath)
            process.arguments = arguments
            process.standardOutput = standardOutput
            process.standardError = standardError

            process.terminationHandler = { terminatedProcess in
                // Do not wait for pipe EOF: a child process may inherit a pipe
                // even after the CLI itself has exited.
                DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(100)) {
                    standardOutput.fileHandleForReading.readabilityHandler = nil
                    standardError.fileHandleForReading.readabilityHandler = nil
                    try? standardOutput.fileHandleForReading.close()
                    try? standardError.fileHandleForReading.close()
                    if let result = state.result(
                        exitCode: terminatedProcess.terminationStatus,
                        standardOutput: stdoutCapture.text(),
                        standardError: stderrCapture.text()
                    ) {
                        continuation.resume(returning: result)
                    }
                }
            }

            standardOutput.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                stdoutCapture.append(data)
                if data.isEmpty {
                    handle.readabilityHandler = nil
                }
            }
            standardError.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                stderrCapture.append(data)
                if data.isEmpty {
                    handle.readabilityHandler = nil
                }
            }

            do {
                try process.run()
            } catch {
                standardOutput.fileHandleForReading.readabilityHandler = nil
                standardError.fileHandleForReading.readabilityHandler = nil
                try? standardOutput.fileHandleForWriting.close()
                try? standardError.fileHandleForWriting.close()
                continuation.resume(returning: ProcessResult(
                    exitCode: -1,
                    timedOut: false,
                    standardOutput: "",
                    standardError: error.localizedDescription
                ))
                return
            }

            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) {
                if process.isRunning, state.markTimedOut() {
                    process.terminate()
                    DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(500)) {
                        if process.isRunning {
                            _ = kill(process.processIdentifier, SIGKILL)
                        }
                    }
                }
            }
        }
    }
}
