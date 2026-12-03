import Foundation

struct LocalServer: Identifiable, Equatable {
    var id: String { "\(processID):\(endpoint)" }
    let processID: Int32
    let name: String
    let endpoint: String
}

struct LocalServerMonitor {
    func snapshot() async throws -> [LocalServer] {
        let result = await ProcessRunner().run(
            executablePath: "/usr/sbin/lsof",
            arguments: ["-nP", "-iTCP", "-sTCP:LISTEN", "-Fpcn"],
            timeout: 10
        )
        guard !result.timedOut, result.exitCode == 0 || result.exitCode == 1 else {
            throw SnapshotError.failed
        }
        return Self.parse(result.standardOutput)
    }

    static func parse(_ output: String) -> [LocalServer] {
        var pid: Int32?
        var name = ""
        var servers: [LocalServer] = []
        var seen = Set<String>()
        for line in output.split(whereSeparator: \.isNewline) {
            guard let field = line.first else { continue }
            let value = String(line.dropFirst())
            switch field {
            case "p":
                pid = Int32(value)
                name = ""
            case "c":
                name = value
            case "n":
                guard let pid, !name.isEmpty, !value.isEmpty else { continue }
                let server = LocalServer(processID: pid, name: name, endpoint: value)
                if seen.insert(server.id).inserted { servers.append(server) }
            default:
                break
            }
        }
        return servers.sorted {
            if $0.name != $1.name { return $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            return $0.endpoint < $1.endpoint
        }
    }

    enum SnapshotError: Error {
        case failed
    }
}
