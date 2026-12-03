import Foundation

struct RecommendationCatalog {
    private let locator: ExecutableLocator

    init(locator: ExecutableLocator = ExecutableLocator()) {
        self.locator = locator
    }

    func recommendations() -> [Recommendation] {
        let builtIn: [Recommendation] = [
            recommendation(
                id: "colima-service",
                name: "Colima",
                kind: .service,
                executable: "colima",
                arguments: ["status"],
                description: "Pantau status VM/runtime Colima."
            ),
            recommendation(
                id: "docker-service",
                name: "Docker daemon",
                kind: .service,
                executable: "docker",
                arguments: ["info"],
                description: "Periksa apakah daemon Docker dapat dijangkau."
            ),
            recommendation(
                id: "docker-command",
                name: "Docker CLI",
                kind: .command,
                executable: "docker",
                arguments: [],
                description: "Tampilkan proses perintah Docker yang masih berjalan."
            ),
            recommendation(
                id: "git-account-command",
                name: "git-account",
                kind: .command,
                executable: "git-account",
                arguments: [],
                description: "Tampilkan proses git-account yang masih berjalan."
            )
        ]
        let existingPaths = Set(builtIn.filter(\.isAvailable).map {
            URL(fileURLWithPath: $0.executablePath).standardizedFileURL.path
        })
        return builtIn + localExecutables(excluding: existingPaths)
    }

    private func localExecutables(excluding existingPaths: Set<String>) -> [Recommendation] {
        let paths = (ProcessInfo.processInfo.environment["PATH"] ?? "")
            .split(separator: ":").map(String.init)
            + ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin"]
        var seen = existingPaths
        var result: [Recommendation] = []
        for directory in paths where directory.hasPrefix("/") {
            guard let names = try? FileManager.default.contentsOfDirectory(atPath: directory) else { continue }
            for name in names.sorted() where !name.hasPrefix(".") {
                let url = URL(fileURLWithPath: directory).appendingPathComponent(name).standardizedFileURL
                let path = url.path
                var isDirectory: ObjCBool = false
                guard !seen.contains(path),
                      FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory),
                      !isDirectory.boolValue,
                      FileManager.default.isExecutableFile(atPath: path) else { continue }
                seen.insert(path)
                result.append(Recommendation(
                    id: "local:\(path)", name: name, kind: .command,
                    executablePath: path, probeArguments: [],
                    description: "Executable ditemukan di PATH; tambahkan untuk memantau. Start/Stop tidak tersedia.",
                    isAvailable: true
                ))
            }
        }
        return result
    }

    private func recommendation(
        id: String,
        name: String,
        kind: MonitorKind,
        executable: String,
        arguments: [String],
        description: String
    ) -> Recommendation {
        let path = locator.resolve(executable) ?? executable
        return Recommendation(
            id: id,
            name: name,
            kind: kind,
            executablePath: path,
            probeArguments: arguments,
            description: description,
            isAvailable: locator.resolve(executable) != nil
        )
    }
}
