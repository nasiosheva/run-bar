import Foundation

protocol ServiceProbing {
    func check(_ target: MonitoredTarget) async -> ServiceSnapshot
}

struct CLIServiceProbe: ServiceProbing {
    private let locator: ExecutableLocator
    private let runner: ProcessRunner

    init(locator: ExecutableLocator = ExecutableLocator(), runner: ProcessRunner = ProcessRunner()) {
        self.locator = locator
        self.runner = runner
    }

    func check(_ target: MonitoredTarget) async -> ServiceSnapshot {
        let now = Date()
        guard let path = locator.resolve(target.executablePath) else {
            return ServiceSnapshot(
                targetID: target.id,
                name: target.name,
                status: .unavailable,
                checkedAt: now,
                detail: "Executable tidak ditemukan"
            )
        }

        let result = await runner.run(executablePath: path, arguments: target.probeArguments)
        let output = "\(result.standardOutput)\n\(result.standardError)".lowercased()
        let status: ServiceStatus
        let detail: String?
        if result.timedOut {
            status = .unknown
            detail = "Pemeriksaan melewati batas waktu"
        } else if output.contains("not running")
                    || output.contains("is not running")
                    || output.contains("cannot connect to the docker daemon")
                    || output.contains("is the docker daemon running") {
            status = .stopped
            detail = "Layanan tidak aktif"
        } else if result.exitCode == 0 {
            status = .running
            detail = nil
        } else {
            status = .unknown
            detail = "Probe gagal; status layanan tidak dapat dipastikan"
        }

        return ServiceSnapshot(
            targetID: target.id,
            name: target.name,
            status: status,
            checkedAt: Date(),
            detail: detail
        )
    }
}
