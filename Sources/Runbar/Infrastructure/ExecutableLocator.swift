import Foundation

struct ExecutableLocator {
    private let searchPaths: [String]

    init(environment: [String: String] = ProcessInfo.processInfo.environment) {
        let paths = environment["PATH"]?.split(separator: ":").map(String.init) ?? []
        // GUI apps often inherit a shorter PATH than terminal sessions.
        searchPaths = paths + ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin"]
    }

    func resolve(_ executable: String) -> String? {
        if executable.hasPrefix("/") {
            return FileManager.default.isExecutableFile(atPath: executable) ? executable : nil
        }

        for directory in searchPaths {
            let candidate = URL(fileURLWithPath: directory)
                .appendingPathComponent(executable)
                .path
            if FileManager.default.isExecutableFile(atPath: candidate) {
                return candidate
            }
        }
        return nil
    }
}
