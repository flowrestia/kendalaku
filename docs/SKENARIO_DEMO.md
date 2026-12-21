# Skenario Demo End-to-End KendalaKu (10–12 Menit)

Dokumen ini menjadi panduan demonstrasi langsung sistem **KendalaKu** untuk sidang/presentasi magang atau demo kepada pembimbing lapangan.

---

## 1. Checklist Persiapan Sehari Sebelum Demo (H-1)

- [ ] **Reset & Seed Ulang Database**: Jalankan `.\scripts\reset-db.ps1` (buat backup dulu bila perlu), lalu jalankan `cd backend; go run ./cmd/seed` atau `SEED_RESET=true` agar tersedia tepat **40 kendala demo** dengan tenggat segar (termasuk kendala terlambat dan jatuh tempo dalam 24 jam).
- [ ] **Jalankan Semua Pengujian Otomatis**: Jalankan `.\scripts\run-tests.ps1` dengan MySQL/XAMPP aktif di port `3307`. Pastikan 0 FAIL dan 0 SKIP.
- [ ] **Backup Database Siap Pakai**: Jalankan `.\scripts\backup-db.ps1` agar file `.sql` tersimpan di `backups/` untuk pemulihan cepat jika diperlukan.
- [ ] **Cek Jaringan, IP Lokal, Hotspot & Firewall**:
  - Catat IP lokal laptop (`ipconfig`, misalnya `192.168.43.10`).
  - Pastikan Windows Firewall mengizinkan port TCP `8080` (API Go) dan `5000` (Web Flutter jika diakses dari jaringan lokal).
  - Uji akses `http://<IP_LAPTOP>:8080/health` dari browser HP di jaringan Wi-Fi/hotspot yang sama.
- [ ] **Build & Install APK di HP**:
  ```powershell
  cd mobile
  flutter build apk --release --dart-define=API_BASE_URL=http://<IP_LAPTOP>:8080/api/v1 --dart-define=DEMO_MODE=true
  ```
  Install `build/app/outputs/flutter-apk/app-release.apk` di HP dan uji login cepat.
- [ ] **Kesiapan Perangkat**: Baterai laptop & HP minimal 80%, charger dibawa, tab browser sudah menyiapkan `http://localhost:5000`.

---

## 2. Alur Demo 10–12 Menit

| Waktu | Tahap | Langkah Aksi | Hasil yang Diharapkan |
|---|---|---|---|
| **00:00 – 01:00** | **1. Login Admin** | Buka aplikasi web (`http://localhost:5000`). Klik chip **Akun Demo Admin** (`admin@kendalaku.com` / `password123`) lalu klik **Masuk**. | Masuk ke `MainShell` web dengan sidebar kiri, sapaan personal `"Selamat pagi/siang/sore, Sonny"`, lonceng notifikasi ber-badge merah, dan tombol **+ Lapor Kendala** di top bar. |
| **01:00 – 02:15** | **2. Beranda & Lonceng** | Tunjukkan 4 `StatCard` (Total, Perlu Ditangani, Terlambat, Selesai), daftar **Segera Jatuh Tempo**, donat progres, kartu **Kendala Selesai Minggu Ini**, grafik tren (ubah dropdown `7 hari` / `30 hari`), lalu klik **ikon lonceng**. | Panel/sheet notifikasi terbuka menampilkan seksi **Terlambat** dan **Segera jatuh tempo (24 jam)** dengan batas 10 item per seksi. |
| **02:15 – 03:45** | **3. Lapor Kendala (Wizard)** | Klik **+ Lapor Kendala**. Pilih pesanan pada Langkah 1, pilih kategori & isi judul/deskripsi pada Langkah 2, pilih prioritas `tinggi` & petugas `Rina Petugas` pada Langkah 3, lalu kirim. *(Opsional: tutup di tengah lalu buka lagi untuk menunjukkan banner "Lanjutkan draft?")*. | Kendala baru terbuat dengan kode otomatis `KDL-YYYYMM-XXXX`, SLA dihitung otomatis dari kategori, dan muncul di daftar kendala berstatus `baru`. |
| **03:45 – 05:15** | **4. Tangani sebagai Petugas** | Logout Admin, login sebagai **Rina Petugas** (`petugas1@kendalaku.com`). Buka kendala yang baru ditugaskan, ubah status ke `sedang_diproses`, lalu kirim komentar di panel detail. | Status berubah menjadi `sedang_diproses`, timeline transaksi mencatat perpindahan status + waktu + pelaku, dan komentar tampil kronologis. |
| **05:15 – 06:15** | **5. Selesaikan dengan Template** | Klik **Ubah Status**, pilih `selesai`. Tap salah satu **template catatan penyelesaian**, lalu simpan. | Jika catatan kosong, tombol simpan menolak; setelah template dipilih dan disimpan, status menjadi `selesai` dan `resolved_at` tercatat. |
| **06:15 – 07:00** | **6. Dashboard Sinkron** | Kembali ke tab **Beranda**. | Angka `Selesai`, `Perlu Ditangani`, donat progres, dan lonceng otomatis ter-update tanpa perlu refresh manual. |
| **07:00 – 08:00** | **7. Kirim ke WhatsApp** | Buka tab **Kendala**, klik **Pilih**, centang 2–3 kendala, lalu klik **Kirim ke WhatsApp**. Toggle switch *Sertakan nama pelanggan* di pratinjau. | Teks terformat rapi (*bold* WhatsApp, maks 20 item, tanpa nama pelanggan jika switch dimatikan) siap salin/buka ke `wa.me`. |
| **08:00 – 09:00** | **8. Laporan & Ekspor CSV** | Buka tab **Laporan**, pilih preset rentang tanggal, lalu klik **Ekspor CSV**. | Rekap per status & kategori tampil; file `laporan_kendala.csv` terunduh (di web) dengan UTF-8 BOM dan aman dari formula injection. |
| **09:00 – 10:00** | **9. Kelola Petugas & Kategori** | Login kembali sebagai **Admin**. Buka **Pengaturan > Kelola Petugas** (tunjukkan tambah/nonaktifkan/reset password) dan **Kelola Kategori**. | Daftar petugas & kategori tampil dengan validasi lengkap; petugas nonaktif tidak muncul di dropdown penugasan. |
| **10:00 – 10:45** | **10. Demo Role (RBAC)** | Login sebagai **Budi Penanganan** (`petugas2@kendalaku.com`). Buka kendala milik `Rina Petugas`, lalu buka **Pengaturan**. | Tombol ubah status, edit, arsip, hapus, reassign, serta menu **Kelola Petugas** & **Kelola Kategori** tidak tersedia / ditolak `403`. |
| **10:45 – 11:30** | **11. Mode Gelap & Tema Courtside** | Buka **Pengaturan**, ubah **Gaya Warna** ke **Courtside** dan aktifkan **Mode Gelap**. | Seluruh layar langsung berubah ke palet hijau-pink Courtside gelap yang kontras dan rapi. |
| **11:30 – 12:00** | **12. Demo dari HP** | Buka aplikasi APK KendalaKu di HP (terhubung ke IP laptop). Tunjukkan daftar kendala, filter cepat, detail, dan share sheet CSV/WhatsApp. | Tampilan mobile responsif tanpa overflow, daftar kendala real-time tersinkron dengan backend yang sama. |

---

## 3. Rencana Cadangan Bila Jaringan / Hotspot Gagal

1. **Laptop tetap menjadi pusat demo (`localhost`)**:
   - Backend Go (`127.0.0.1:8080`) dan Flutter Web (`http://localhost:5000`) berjalan di mesin yang sama dan **tidak membutuhkan internet** sama sekali.
2. **Simulasi Mobile di Browser Laptop (jika HP gagal terhubung ke backend)**:
   - Buka Chrome DevTools (`F12`) -> **Toggle Device Toolbar** (`Ctrl+Shift+M`) -> pilih ukuran `360x800` atau `390x844` untuk mendemonstrasikan tata letak mobile (`BottomNavigationBar`, `GradientHeroCard`, filter chip horizontal, tanpa overflow).
3. **Jika Database Bermasalah Saat Demo**:
   - Jalankan pemulihan cepat dari file backup di `backups/` menggunakan `mysql -h 127.0.0.1 -P 3307 -u root < backups/<file>.sql`, atau jalankan ulang `cd backend; go run ./cmd/seed -reset`.
