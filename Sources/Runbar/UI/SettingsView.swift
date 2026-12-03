import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var coordinator: MonitoringCoordinator
    @State private var customName = ""
    @State private var customPath = ""
    @State private var recommendationSearch = ""

    private var filteredRecommendations: [Recommendation] {
        let query = recommendationSearch.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return coordinator.recommendations }
        return coordinator.recommendations.filter {
            $0.name.localizedCaseInsensitiveContains(query)
                || $0.executablePath.localizedCaseInsensitiveContains(query)
        }
    }

    private var visibleRecommendations: [Recommendation] {
        Array(filteredRecommendations.prefix(20))
    }

    var body: some View {
        Form {
            Section("Server lokal") {
                Toggle("Tampilkan proses yang mendengarkan port TCP", isOn: $coordinator.localServersEnabled)
                Text("Menampilkan proses dan port yang terdeteksi, termasuk layanan sistem. Tidak menjalankan atau menghentikan proses.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("Docker") {
                Toggle("Tampilkan container Docker yang berjalan", isOn: $coordinator.dockerContainersEnabled)
                Text("Menggunakan Docker context aktif; tidak menjalankan atau menghentikan container.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("Sedang dipantau") {
                if coordinator.targets.isEmpty {
                    Text("Belum ada CLI atau layanan yang dipilih.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(coordinator.targets) { target in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(target.name)
                                Text("\(target.kind.rawValue) · \(target.executablePath)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                if !coordinator.supportsActions(target) {
                                    Text("Start/Stop tidak tersedia untuk target ini.")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Button("Hapus") { coordinator.remove(target) }
                                .buttonStyle(.borderless)
                        }
                    }
                }
            }

            Section("Rekomendasi") {
                TextField("Cari nama atau path", text: $recommendationSearch)
                if filteredRecommendations.isEmpty {
                    Text("Tidak ada rekomendasi yang cocok.")
                        .foregroundStyle(.secondary)
                }
                ForEach(visibleRecommendations) { recommendation in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(recommendation.name)
                            Text(recommendation.description)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if !recommendation.isAvailable {
                            Text("Tidak ditemukan")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Button("Tambah") { coordinator.add(recommendation.target) }
                            .disabled(!recommendation.isAvailable)
                    }
                }
                if filteredRecommendations.count > visibleRecommendations.count {
                    Text("Menampilkan 20 dari \(filteredRecommendations.count) hasil. Persempit pencarian untuk melihat lainnya.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Tambah CLI") {
                TextField("Nama", text: $customName)
                TextField("Path executable", text: $customPath)
                HStack {
                    Spacer()
                    Button("Tambah CLI") {
                        coordinator.addCustomCommand(name: customName, executablePath: customPath)
                        customName = ""
                        customPath = ""
                    }
                    .disabled(customName.trimmingCharacters(in: .whitespaces).isEmpty || customPath.isEmpty)
                }
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(minWidth: 560, minHeight: 420)
        .onAppear { coordinator.start() }
    }
}
