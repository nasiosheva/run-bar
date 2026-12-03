# Kebutuhan Awal Aplikasi Pemantau CLI

Dokumen ini mencatat hasil diskusi awal tentang aplikasi macOS menu bar untuk
memantau CLI. Ini adalah bahan diskusi, bukan spesifikasi final atau keputusan
implementasi.

## Tujuan

Membantu pengguna melihat perintah CLI yang sedang berjalan dan status layanan
terkait dari satu tempat. Aplikasi ditujukan agar berguna untuk beragam CLI,
bukan hanya satu produk tertentu.

### Platform dan teknologi

- Aplikasi dibuat sebagai aplikasi menu bar macOS native menggunakan Swift.
- UI aplikasi menggunakan SwiftUI.

Repo `git-account-cli` saat ini adalah CLI Swift tanpa GUI. Dokumen ini membahas
aplikasi menu bar pendamping; belum diputuskan apakah aplikasi itu akan tinggal
di repo ini atau repo terpisah.

## Usulan nama aplikasi

**Runbar** adalah rekomendasi nama kerja. Namanya singkat dan tidak membatasi
aplikasi pada satu CLI: “Run” mencakup perintah yang sedang berjalan, sedangkan
“bar” mengarah ke menu bar macOS. Nama ini masih usulan dan belum diperiksa
ketersediaan merek dagang, nama aplikasi, atau domain.

## Kebutuhan yang sudah disepakati

### Pemantauan yang dipilih pengguna

- Aplikasi **tidak otomatis memantau semua CLI**.
- Pengguna dapat menambahkan CLI yang ingin dipantau melalui pengaturan.
- Aplikasi menyediakan rekomendasi CLI yang mungkin berguna untuk dipantau.
- Rekomendasi bersifat saran; CLI baru dipantau setelah pengguna memilihnya.

### Dua jenis informasi

Menu bar perlu membedakan dan menampilkan:

1. **Perintah CLI yang sedang berjalan**, misalnya perintah `docker` atau
   `git-account` yang masih aktif.
2. **Status layanan**, misalnya apakah layanan Colima sedang aktif.

Keduanya berbeda: sebuah layanan dapat tetap aktif meskipun perintah CLI yang
menyalakan atau memeriksanya sudah selesai.

### Contoh CLI/layanan untuk diskusi

- Colima — contoh status layanan.
- Docker CLI — contoh perintah CLI; keterkaitannya dengan layanan Docker perlu
  tetap dibedakan.
- `git-account-cli` — contoh CLI tambahan yang dapat dipilih pengguna.

Contoh-contoh ini belum berarti bahwa cara pemantauan atau integrasi khususnya
sudah ditetapkan.

## Perilaku yang diharapkan untuk dibahas

- Pengguna dapat melihat daftar CLI yang dipantau dan mengelolanya melalui
  pengaturan.
- Aplikasi memberi rekomendasi, tetapi tidak menambahkan atau memantau CLI
  tanpa persetujuan pengguna.
- Tampilan utama memisahkan perintah aktif dari status layanan agar tidak
  menyamakan proses perintah yang selesai dengan layanan yang tetap hidup.

## Pertanyaan terbuka

- Dari mana rekomendasi berasal: daftar bawaan, CLI yang terpasang di komputer,
  atau gabungan keduanya?
- Informasi apa yang perlu ditampilkan untuk setiap perintah aktif—misalnya
  nama perintah, waktu berjalan, direktori kerja, atau terminal asal?
- Status layanan apa saja yang diperlukan selain Colima, dan bagaimana tiap
  layanan dikenali?
- Bagaimana pengguna menambahkan CLI khusus yang tidak ada dalam rekomendasi?
- Apakah perlu riwayat perintah yang sudah selesai, atau cukup menampilkan yang
  sedang aktif?
- Apakah aplikasi hanya menampilkan status, atau nantinya juga menyediakan
  tindakan untuk mengelola proses/layanan?
- Batasan privasi apa yang harus berlaku untuk membaca proses, argumen perintah,
  dan direktori kerja?

## Batasan dokumen

Belum ditentukan desain UI, mekanisme deteksi proses/layanan, format konfigurasi,
dan daftar rekomendasi. Arsitektur awal dibahas terpisah di
[`ARCHITECTURE.md`](ARCHITECTURE.md); keputusan yang masih terbuka di sana
menunggu diskusi lanjutan.
