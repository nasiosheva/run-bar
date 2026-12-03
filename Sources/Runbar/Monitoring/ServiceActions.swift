import Foundation

enum ServiceAction {
    case start
    case stop
}

struct ServiceActions {
    func arguments(for target: MonitoredTarget, action: ServiceAction) -> [String]? {
        guard target.id == "colima-service", target.kind == .service,
              URL(fileURLWithPath: target.executablePath).lastPathComponent == "colima" else {
            return nil
        }
        switch action {
        case .start: return ["start"]
        case .stop: return ["stop"]
        }
    }

    func run(_ target: MonitoredTarget, action: ServiceAction) async -> String? {
        guard let arguments = arguments(for: target, action: action),
              let path = ExecutableLocator().resolve(target.executablePath) else {
            return "Aksi tidak tersedia."
        }
        let result = await ProcessRunner().run(executablePath: path, arguments: arguments, timeout: 180)
        if result.timedOut { return "Aksi melewati batas waktu; periksa status layanan." }
        if result.exitCode != 0 { return "Aksi gagal (kode \(result.exitCode)); periksa layanan." }
        return nil
    }
}
