import Foundation

struct DockerContainer: Identifiable, Decodable, Equatable {
    let id: String
    let name: String
    let state: String

    enum CodingKeys: String, CodingKey {
        case id = "ID"
        case name = "Names"
        case state = "State"
    }
}

struct DockerContainerMonitor {
    func snapshot() async throws -> [DockerContainer] {
        guard let executable = ExecutableLocator().resolve("docker") else {
            throw SnapshotError.unavailable
        }
        let result = await ProcessRunner().run(
            executablePath: executable,
            arguments: ["container", "ls", "--format", "{{json .}}", "--no-trunc"],
            timeout: 10
        )
        guard !result.timedOut, result.exitCode == 0 else { throw SnapshotError.unavailable }
        return try Self.parse(result.standardOutput)
    }

    static func parse(_ output: String) throws -> [DockerContainer] {
        try output.split(whereSeparator: \.isNewline).map {
            try JSONDecoder().decode(DockerContainer.self, from: Data($0.utf8))
        }
    }

    enum SnapshotError: Error {
        case unavailable
    }
}
