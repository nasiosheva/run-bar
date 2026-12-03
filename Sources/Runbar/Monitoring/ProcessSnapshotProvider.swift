import Foundation
import Darwin

protocol ProcessSnapshotProviding {
    func snapshot(matchingExecutableNames: Set<String>) async throws -> [ProcessRecord]
}

struct SystemProcessSnapshotProvider: ProcessSnapshotProviding {
    func snapshot(matchingExecutableNames: Set<String>) async throws -> [ProcessRecord] {
        guard !matchingExecutableNames.isEmpty else { return [] }
        let names = Set(matchingExecutableNames.map { $0.lowercased() })
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/bin/ps")
        process.arguments = ["-axo", "pid=,comm="]
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()

        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw SnapshotError.processListingFailed
        }

        let text = String(decoding: data, as: UTF8.self)
        return text.split(whereSeparator: \.isNewline).compactMap { line in
            let columns = line.split(maxSplits: 1, whereSeparator: \.isWhitespace)
            guard columns.count == 2,
                  let pid = Int32(columns[0]),
                  names.contains(URL(fileURLWithPath: String(columns[1])).lastPathComponent.lowercased()),
                  let path = executablePath(for: pid)
            else {
                return nil
            }
            return ProcessRecord(processID: pid, executablePath: path)
        }
    }

    private func executablePath(for pid: Int32) -> String? {
        // PROC_PIDPATHINFO_MAXSIZE is a C macro not imported by Swift.
        var buffer = [CChar](repeating: 0, count: 4_096)
        let result = proc_pidpath(pid, &buffer, UInt32(buffer.count))
        guard result > 0 else { return nil }
        return String(cString: buffer)
    }

    enum SnapshotError: Error {
        case processListingFailed
    }
}
