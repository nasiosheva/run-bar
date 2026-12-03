import Foundation

enum MonitorKind: String, Codable, CaseIterable, Identifiable {
    case command
    case service

    var id: String { rawValue }
}

struct MonitoredTarget: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var kind: MonitorKind
    var executablePath: String
    var probeArguments: [String] = []
}

struct RunningCommand: Identifiable, Equatable {
    var id: String { "\(targetID):\(processID)" }
    let targetID: String
    let targetName: String
    let processID: Int32
    let executablePath: String
    let firstObservedAt: Date
}

enum ServiceStatus: String, Codable {
    case running
    case stopped
    case unavailable
    case unknown
}

struct ServiceSnapshot: Identifiable {
    var id: String { targetID }
    let targetID: String
    let name: String
    let status: ServiceStatus
    let checkedAt: Date
    let detail: String?
}

struct Recommendation: Identifiable {
    let id: String
    let name: String
    let kind: MonitorKind
    let executablePath: String
    let probeArguments: [String]
    let description: String
    let isAvailable: Bool

    var target: MonitoredTarget {
        MonitoredTarget(
            id: id,
            name: name,
            kind: kind,
            executablePath: executablePath,
            probeArguments: probeArguments
        )
    }
}

struct ProcessRecord: Equatable {
    let processID: Int32
    let executablePath: String
}
