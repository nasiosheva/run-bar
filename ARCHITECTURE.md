# Arsitektur Awal Runbar

Dokumen ini mengusulkan arsitektur awal untuk didiskusikan sebelum implementasi.
Arsitektur mengikuti kebutuhan di
[`CLI-MONITORING-REQUIREMENTS.md`](CLI-MONITORING-REQUIREMENTS.md): aplikasi
menu bar macOS native dengan Swift dan SwiftUI, pemantauan CLI yang dipilih
pengguna, rekomendasi opt-in, serta tampilan terpisah untuk perintah berjalan
dan status layanan.

## Prinsip arsitektur

- **Opt-in:** hanya target yang ditambahkan pengguna yang dipantau. Rekomendasi
  tidak mengaktifkan pemantauan secara otomatis.
- **Pisahkan command dan service:** perintah adalah proses dengan awal/akhir;
  layanan adalah kondisi yang diperiksa secara berkala.
- **Core generik, adapter spesifik:** alur utama tidak mengunci aplikasi pada
  Colima, Docker, atau `git-account-cli`. Integrasi khusus layanan ditempatkan
  di adapter kecil.
- **Read-only untuk MVP:** aplikasi mengamati dan melaporkan status; belum
  menghentikan proses atau mengelola layanan.
- **Privasi dan least privilege:** jangan menangkap stdout/stderr terminal atau
  menyimpan argumen mentah yang berpotensi berisi credential.

## Komponen

```text
┌──────────────────────────────┐
│ SwiftUI MenuBarExtra / Views │
│ Commands · Services · Settings│
└──────────────┬───────────────┘
               │ intents / state
┌──────────────▼───────────────┐
│ MonitoringCoordinator        │
│ lifecycle · scheduling · merge│
└───────┬───────────┬──────────┘
        │           │
┌───────▼──────┐ ┌──▼────────────────┐
│ Command      │ │ ServiceMonitor     │
│ Monitor      │ │ + ServiceProbes     │
└───────┬──────┘ └──┬────────────────┘
        │           │
┌───────▼───────────▼───────────────┐
│ Process / CLI adapters · Domain  │
└──────────────────┬───────────────┘
                   │
       ┌───────────▼─────────────┐
       │ SettingsStore · Catalog │
       └─────────────────────────┘
```

### 1. App shell dan SwiftUI

- `RunbarApp` membuat menu bar extra dan jendela Settings.
- `MenuBarExtra` menampilkan ringkasan jumlah command aktif; popover memisahkan
  bagian **Perintah** dan **Layanan**.
- Settings mengelola target yang dipantau dan menampilkan rekomendasi yang bisa
  ditambahkan secara eksplisit.
- View hanya membaca state dan mengirim intent. Deteksi proses, probing, dan
  penyimpanan tidak ditaruh di dalam View.

### 2. `MonitoringCoordinator`

Koordinator menjadi pemilik lifecycle pemantauan. Ia memuat konfigurasi,
menjalankan atau menghentikan monitor saat preferensi berubah, menjadwalkan
probe, menggabungkan hasil, lalu menerbitkan snapshot untuk SwiftUI.

Gunakan satu scheduler terpusat dengan interval yang dapat diatur per jenis
monitor; hindari timer terpisah yang tidak terkelola di setiap baris UI.

### 3. Model domain

Model awal yang disarankan:

- `MonitoredTarget`: identitas CLI, path executable atau aturan pencocokan,
  jenis pemantauan yang dipilih, dan status aktif/nonaktif.
- `RunningCommand`: target yang cocok, PID, waktu mulai (jika diketahui), dan
  metadata tampilan yang sudah disanitasi.
- `ServiceSnapshot`: ID layanan, status (`running`, `stopped`, `starting`,
  `unknown`), waktu pemeriksaan, dan ringkasan hasil.
- `Recommendation`: deskripsi CLI/layanan, alasan rekomendasi, ketersediaan
  lokal bila diketahui, dan jenis adapter yang dibutuhkan.

`unknown` adalah status yang sah: kegagalan probe tidak boleh ditampilkan seolah
layanan pasti berhenti.

### 4. Pemantauan command

`CommandMonitor` bergantung pada abstraksi `ProcessSnapshotProvider`, bukan
langsung pada API sistem. Provider mengambil snapshot proses; matcher
mencocokkan executable/aturan hanya terhadap `MonitoredTarget` yang dipilih.
Hasil dinormalisasi menjadi `RunningCommand`.

Identitas proses sebaiknya memakai PID beserta waktu mulai bila tersedia agar
PID yang didaur ulang tidak dianggap sebagai proses yang sama. Snapshot berkala
cocok untuk command yang berjalan cukup lama, tetapi dapat melewatkan command
yang sangat singkat. Akurasi, izin macOS, serta opsi integrasi shell perlu
divalidasi melalui spike teknis sebelum API provider ditetapkan.

Jangan mengasumsikan direktori kerja, terminal asal, atau seluruh argumen
tersedia dan aman untuk ditampilkan. Field tersebut opsional sampai kebutuhan
dan cara mendapatkannya disepakati.

### 5. Status layanan dan probes

`ServiceMonitor` menjalankan probe read-only dengan timeout dan interval
terbatas. Kontrak konseptual:

```swift
protocol ServiceProbe {
    var serviceID: String { get }
    func checkStatus() async -> ServiceSnapshot
}
```

Setiap probe terisolasi; kegagalan satu probe tidak menghentikan monitor lain.
Contoh adapter yang dapat dievaluasi:

- `ColimaServiceProbe` untuk status layanan Colima.
- `DockerServiceProbe` untuk keterjangkauan daemon Docker.

Status Colima dan daemon Docker tetap merupakan entri terpisah. Keberadaan
executable `docker` saja tidak membuktikan daemon sedang berjalan. Command probe
harus menggunakan executable dan argumen yang eksplisit, tanpa interpolasi
shell, tanpa hak administrator, dan dengan batas waktu.

### 6. Rekomendasi dan penambahan target

`RecommendationCatalog` menghasilkan saran; ia tidak mengaktifkan pemantauan.
Sumber katalog dapat berupa rekomendasi bawaan, deteksi executable yang
terpasang, atau gabungan keduanya. Pemilihan sumber masih terbuka.

Setelah pengguna menerima rekomendasi, target masuk ke konfigurasi pemantauan
yang sama seperti target yang ditambahkan manual. CLI khusus yang belum ada di
katalog perlu dapat ditambahkan lewat Settings, tetapi bentuk inputnya belum
ditentukan.

### 7. Penyimpanan

`SettingsStore` menyimpan daftar target yang disetujui pengguna dan preferensi
monitoring. Untuk MVP, gunakan model `Codable` berversi di Application Support
dengan penulisan atomik; tidak perlu database atau dependency eksternal untuk
konfigurasi sederhana.

Jangan menyimpan riwayat command, raw arguments, output terminal, atau data
credential pada MVP. Jika riwayat diminta, tentukan retensi dan kontrol privasi
secara terpisah.

## Struktur source yang diusulkan

```text
Sources/Runbar/
  RunbarApp.swift
  App/
    MonitoringCoordinator.swift
    AppState.swift
  Domain/
    MonitoredTarget.swift
    RunningCommand.swift
    ServiceSnapshot.swift
    Recommendation.swift
  Monitoring/
    CommandMonitor.swift
    ProcessSnapshotProvider.swift
    ProcessMatcher.swift
    ServiceMonitor.swift
    ServiceProbe.swift
    Probes/
      ColimaServiceProbe.swift
      DockerServiceProbe.swift
  Catalog/
    RecommendationCatalog.swift
  Persistence/
    SettingsStore.swift
  UI/
    MenuBar/
    Settings/
```

Nama dan pembagian file ini bersifat awal; implementasi dapat dimulai sebagai
satu SwiftPM macOS executable target dan dipisah menjadi modul jika kompleksitas
bertambah.

## Alur data

1. Saat aplikasi mulai, `SettingsStore` memuat target yang telah dipilih.
2. `MonitoringCoordinator` mengaktifkan monitor yang sesuai dengan konfigurasi.
3. `CommandMonitor` mengambil snapshot proses dan mencocokkannya dengan target
   terpilih; `ServiceMonitor` menjalankan probe yang terdaftar.
4. Hasil valid menjadi snapshot domain dan diterbitkan ke SwiftUI.
5. Pengguna menambah/menghapus target; konfigurasi disimpan dan coordinator
   memperbarui monitor tanpa memulai ulang aplikasi.
6. Katalog rekomendasi hanya mengirim saran ke Settings. Pemantauan baru dimulai
   setelah pengguna menyetujuinya.

## Tahapan implementasi yang disarankan

1. **Spike proses macOS:** buktikan cara mendeteksi proses CLI milik pengguna,
   batas izin/sandbox, dan risiko command singkat terlewat.
2. **Kerangka SwiftUI:** buat app menu bar, popover, Settings, dan state contoh.
3. **Opt-in configuration:** implementasikan model target dan penyimpanan.
4. **Command monitoring:** implementasikan provider di balik abstraksi dan uji
   hanya target pilihan pengguna.
5. **Service probes:** tambahkan probe Colima dan pemeriksaan daemon Docker
   secara terpisah.
6. **Rekomendasi:** tambahkan katalog saran dengan tombol persetujuan eksplisit.

## Keputusan yang masih perlu dibahas

- Apakah rekomendasi berasal dari katalog bawaan, pemindaian executable lokal,
  atau gabungan keduanya?
- Apakah command monitoring berbasis snapshot proses cukup, atau perlu helper/
  integrasi shell opsional untuk menangkap command singkat dengan lebih andal?
- Apakah MVP menampilkan direktori kerja dan terminal asal?
- Interval pemeriksaan layanan dan kebutuhan status/layanan selain Colima apa?
- Bagaimana pengguna mendefinisikan CLI khusus: path executable, nama command,
  pola argumen, atau pilihan yang lebih sederhana?
- Apakah app akan disandbox dan didistribusikan melalui Mac App Store?
- Apakah riwayat atau tindakan kontrol diperlukan setelah MVP?
