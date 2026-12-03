import Foundation

protocol SettingsStoring {
    func loadTargets() -> [MonitoredTarget]
    func saveTargets(_ targets: [MonitoredTarget])
}

struct JSONSettingsStore: SettingsStoring {
    private let fileURL: URL

    init(fileURL: URL? = nil, fileManager: FileManager = .default) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let supportDirectory = fileManager.urls(
                for: .applicationSupportDirectory,
                in: .userDomainMask
            )[0].appendingPathComponent("Runbar", isDirectory: true)
            self.fileURL = supportDirectory.appendingPathComponent("monitored-targets.json")
        }
    }

    func loadTargets() -> [MonitoredTarget] {
        guard let data = try? Data(contentsOf: fileURL),
              let targets = try? JSONDecoder().decode([MonitoredTarget].self, from: data)
        else {
            return []
        }
        return targets
    }

    func saveTargets(_ targets: [MonitoredTarget]) {
        do {
            let directory = fileURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(
                at: directory,
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder().encode(targets)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            NSLog("Runbar: failed to save settings (%@)", error.localizedDescription)
        }
    }
}
