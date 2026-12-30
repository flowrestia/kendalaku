# Skenario Uji Coba di HP Fisik (Android)

Dokumen ini menjadi panduan lengkap persiapan build APK Android, koneksi jaringan lokal/hotspot ke backend laptop, serta daftar skenario pengujian langsung pada HP fisik.

---

## 1. Persiapan Laptop & Backend (Sebelum Build APK)

1. **Pastikan MySQL / MariaDB (XAMPP) aktif di port `3307`**:
   - Jalankan seeder bila ingin data awal segar:
     ```powershell
     cd backend
     go run ./cmd/seed -reset
     ```
2. **Jalankan Server Go API**:
   ```powershell
   cd backend
   go run ./cmd/api
   ```
   Pastikan muncul log server aktif di `:8080`.
3. **Cek IP Laptop pada Jaringan Wi-Fi / Hotspot yang Sama dengan HP**:
   ```powershell
   ipconfig
   ```
   Catat alamat **IPv4 Address** (misalnya `192.168.43.10` jika memakai hotspot HP, atau `192.168.1.15` pada Wi-Fi kantor/rumah).
4. **Izinkan Port `8080` di Windows Defender Firewall** *(jika HP gagal terhubung)*:
   - Jalankan PowerShell sebagai Administrator:
     ```powershell
     New-NetFirewallRule -DisplayName "KendalaKu API 8080" -Direction Inbound -LocalPort 8080 -Protocol TCP -Action Allow
     ```
5. **Uji Koneksi dari Browser HP**:
   - Buka Chrome di HP dan akses `http://<IP_LAPTOP>:8080/health`.
   - Harus muncul `{"service":"KendalaKu API","status":"healthy"}`.

---

## 2. Build & Install APK Android

Dari folder `mobile/`:

```powershell
cd mobile
flutter build apk --release --dart-define=API_BASE_URL=http://<IP_LAPTOP>:8080/api/v1 --dart-define=DEMO_MODE=true
```

- **Install langsung via kabel USB (USB Debugging aktif)**:
  ```powershell
  adb install -r build/app/outputs/flutter-apk/app-release.apk
  ```
- **Atau salin manual**: Kirim `mobile\build\app\outputs\flutter-apk\app-release.apk` ke HP (via kabel/WhatsApp/Drive) lalu install APK.
- *(Catatan: untuk build produksi tanpa tombol chip Akun Demo, hilangkan `--dart-define=DEMO_MODE=true`).*

---

## 3. Daftar Skenario Uji Coba di HP Fisik

| ID | Fitur / Modul | Langkah Uji di HP | Hasil yang Diharapkan | Status |
|---|---|---|---|---|
| **HP-01** | **Login & Koneksi LAN** | Buka aplikasi KendalaKu di HP, tap chip **Akun Demo Admin** (`admin@kendalaku.com`), lalu tekan **Masuk**. | Login berhasil `< 2` detik, masuk ke Beranda tanpa error koneksi. | Belum diuji |
| **HP-02** | **Beranda & Lonceng SLA** | Cek sapaan, scroll horizontal kartu statistik, daftar **Segera Jatuh Tempo**, lalu tap **ikon lonceng** di pojok kanan atas. | Lonceng menampilkan badge jumlah terlambat + jatuh tempo; panel terbuka rapi dan tap item menuju Detail. | Belum diuji |
| **HP-03** | **Wizard Lapor + Lampiran + Draft** | Tap FAB **+**, pilih pesanan (Langkah 1), isi kategori/judul/deskripsi (Langkah 2), tutup aplikasi sebentar lalu buka Wizard lagi (`Lanjutkan draft?`), lalu di Langkah 3 pilih prioritas **Kritis** dan **Pilih File** (foto JPG/PNG dari galeri HP). Kirim laporan. | Banner draft muncul dan memulihkan isian; kendala baru terbuat dan lampiran foto berhasil terunggah. | Belum diuji |
| **HP-04** | **Detail, Pratinjau & Hapus Lampiran** | Buka detail kendala yang baru dibuat, cek bagian **Lampiran**, tap ikon mata (lihat gambar) lalu coba tombol **Tambah** & **Hapus** lampiran. | Foto tampil tajam di dialog pratinjau; tombol share pada dialog berfungsi; unggah & hapus lampiran berjalan lancar. | Belum diuji |
| **HP-05** | **Transisi Status, Template & Komentar** | Ubah status ke `Sedang Diproses`, kirim komentar (pastikan keyboard HP tidak menutupi tombol kirim dan FAB tidak menghalangi), lalu ubah status ke `Selesai` menggunakan **chip template catatan**. | Komentar langsung muncul di timeline; status berubah ke `Selesai` dan angka dashboard ikut terbarui. | Belum diuji |
| **HP-06** | **Filter, Sort & Share ke WhatsApp** | Di Daftar Kendala, buka Filter sheet, pilih filter **Petugas** & urutan **Tenggat terdekat**, aktifkan mode **Pilih**, centang 2 kendala, tap **Kirim ke WhatsApp**, lalu tekan **Buka WhatsApp**. | Pratinjau format teks WA rapi (waktu WIB) dan aplikasi WhatsApp di HP langsung terbuka dengan teks terisi. | Belum diuji |
| **HP-07** | **Laporan & Ekspor CSV (Share Sheet)** | Buka tab **Laporan**, pilih rentang tanggal, lalu tap **Ekspor CSV**. | Share Sheet sistem Android terbuka (dapat disimpan ke Files atau dikirim via WhatsApp). | Belum diuji |
| **HP-08** | **Kelola Petugas & Kategori (Admin)** | Buka **Pengaturan > Kelola Petugas** dan **Kelola Kategori**. Coba tambah petugas/kategori atau nonaktifkan petugas uji. | Form validasi berjalan normal, petugas nonaktif hilang dari dropdown penugasan. | Belum diuji |
| **HP-09** | **Uji Role Petugas (`403` / Terkunci)** | Logout, login sebagai `petugas1@kendalaku.com`. Cek Pengaturan dan buka kendala yang ditugaskan ke `petugas2`. | Menu Kelola Petugas & Kategori tidak tampil; tombol Ubah Status/Edit pada kendala milik orang lain tersembunyi. | Belum diuji |
| **HP-10** | **Tema Courtside, Mode Gelap & Teks Besar** | Di Pengaturan, ubah Gaya Warna ke **Courtside** dan aktifkan **Mode Gelap**. *(Opsional: besarkan ukuran font di Setelan Android)*. Cek Beranda, Daftar, Detail, dan Wizard. | Warna hijau-pink Courtside konsisten, semua teks terbaca jelas, dan tidak ada elemen yang terpotong/overflow. | Belum diuji |
