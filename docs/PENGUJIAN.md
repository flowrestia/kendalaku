# Dokumentasi Pengujian KendalaKu

Dokumen ini mencatat hasil pengujian otomatis (Backend Go & Frontend Flutter) serta matriks skenario pengujian fungsional dan UI/UX untuk sistem **KendalaKu**.

---

## 1. Hasil Pengujian Otomatis Terakhir

Pengujian dijalankan terhadap codebase terbaru pada branch `feature/fase8-dokumentasi` dengan database MySQL/MariaDB aktif pada port `3307`:

| Komponen | Perintah | Hasil |
|---|---|---|
| **Backend Go (`./test`)** | `cd backend; go test -count=1 -v ./test` | **26 PASS / 0 FAIL / 0 SKIP** (`5.821s`) |
| **Flutter Static Analysis** | `cd mobile; flutter analyze` | **No issues found!** (`0` error/warning/info) |
| **Flutter Widget & Unit Tests** | `cd mobile; flutter test` | **89 PASS / 0 FAIL** (`All tests passed!`) |

### Perintah Reproduksi
- **Seluruh suite sekaligus (disarankan):**
  ```powershell
  .\scripts\run-tests.ps1
  ```
- **Manual per komponen:**
  ```powershell
  cd backend
  go test -count=1 -v ./test

  cd ..\mobile
  flutter analyze
  flutter test
  ```

---

## 2. Tabel Skenario Pengujian

> **Catatan:** Baris berjenis **Otomatis** sudah tervalidasi pada run di atas. Baris berjenis **Manual** (termasuk verifikasi end-to-end pada perangkat fisik/browser) berstatus **Belum diuji** untuk diisi saat sesi uji manual.

| ID | Modul | Skenario | Langkah | Hasil yang Diharapkan | Jenis | Status |
|---|---|---|---|---|---|---|
| **UJI-01** | Autentikasi | Login dengan kredensial valid | Masukkan email & password akun demo (`admin@kendalaku.com` / `password123`) lalu kirim `POST /auth/login`. | Status `200 OK`, token JWT & profil user dikembalikan, masuk ke Beranda. | Otomatis | Lulus |
| **UJI-02** | Autentikasi | Login dengan password salah | Kirim `POST /auth/login` dengan password keliru. | Status `401 UNAUTHORIZED` dengan pesan Bahasa Indonesia ramah pengguna. | Otomatis | Lulus |
| **UJI-03** | Autentikasi | Login akun nonaktif ditolak | Nonaktifkan user (`aktif = 0`), lalu coba login atau akses endpoint dengan token lama. | Login ditolak `401` tanpa membocorkan detail; token lama ditolak `401` oleh middleware. | Otomatis | Lulus |
| **UJI-04** | Autentikasi | Ganti kata sandi sendiri valid | Kirim `PUT /auth/password` dengan `password_lama` benar dan `password_baru` >= 8 karakter berbeda. | Status `200 OK`, pesan sukses tampil, login berikutnya memakai password baru. | Otomatis | Lulus |
| **UJI-05** | Autentikasi | Ganti kata sandi dengan password lama salah | Kirim `PUT /auth/password` dengan `password_lama` salah atau `password_baru` < 8 karakter. | Status `422 UNPROCESSABLE_ENTITY` dengan pesan validasi jelas. | Otomatis | Lulus |
| **UJI-06** | Kelola Petugas | Admin membuat user baru | Admin membuka Pengaturan > Kelola Petugas, tambah user (`nama`, `email` unik, `role`, `password` >= 8). | Status `201 Created`, user tampil di daftar dengan badge role & status aktif. | Otomatis | Lulus |
| **UJI-07** | Kelola Petugas | Email duplikat ditolak | Admin mencoba membuat user baru dengan email yang sudah terdaftar. | Status `422 UNPROCESSABLE_ENTITY` dengan pesan email sudah terdaftar. | Otomatis | Lulus |
| **UJI-08** | Kelola Petugas | Admin tidak boleh menonaktifkan / menurunkan role diri sendiri | Admin mengirim `PATCH /users/:id/active` (`aktif=false`) atau `PUT /users/:id` (`role=petugas`) ke ID miliknya. | Status `422 UNPROCESSABLE_ENTITY`, aksi ditolak sistem. | Otomatis | Lulus |
| **UJI-09** | Kelola Petugas | Admin aktif terakhir tidak boleh dinonaktifkan | Upayakan menonaktifkan satu-satunya admin aktif di sistem. | Status `422 UNPROCESSABLE_ENTITY`, ditolak demi menjaga akses admin. | Otomatis | Lulus |
| **UJI-10** | Kelola Petugas | Role petugas dilarang kelola user | Petugas mengakses menu Pengaturan atau memanggil `POST/PUT/PATCH /users`. | Menu Kelola Petugas tersembunyi di UI; endpoint mengembalikan `403 FORBIDDEN`. | Otomatis | Lulus |
| **UJI-11** | Kelola Petugas | Petugas nonaktif hilang dari dropdown penugasan | Nonaktifkan salah satu petugas, buka Wizard / Modal Reassign / Filter Petugas. | Petugas nonaktif tidak muncul di dropdown (`GET /users?aktif=true`). | Otomatis | Lulus |
| **UJI-12** | Kendala (Wizard) | Buat kendala baru lengkap | Pilih pesanan, kategori, judul, deskripsi, prioritas, lalu kirim `POST /issues`. | Status `201 Created`, kode `KDL-YYYYMM-XXXX` terbentuk, status awal `baru`, SLA dihitung otomatis. | Otomatis | Lulus |
| **UJI-13** | Wizard Draft | Draft tersimpan otomatis dan dapat dilanjutkan / dibuang | Isi sebagian form Lapor Kendala, tutup layar, lalu buka kembali wizard dengan akun yang sama. | Banner `"Lanjutkan draft?"` muncul; tombol Lanjutkan memulihkan isian, tombol Buang menghapus draft. | Otomatis | Lulus |
| **UJI-14** | Wizard Draft | Draft terikat user ID & dibersihkan saat logout | Simpan draft di akun A, logout, lalu login ke akun B dan buka wizard. | Draft akun A tidak muncul di akun B. | Otomatis | Lulus |
| **UJI-15** | State Machine | Transisi status valid (`baru` -> `sedang_diproses` -> `menunggu_informasi` -> `sedang_diproses` -> `selesai`) | Lakukan transisi bertahap via `POST /issues/:id/transitions`. | Setiap langkah mengembalikan `200 OK` dan menambah entri di `issue_transactions`. | Otomatis | Lulus |
| **UJI-16** | State Machine | Transisi status ilegal ditolak | Coba ubah langsung `baru` -> `selesai` atau ubah status dari `selesai`/`ditolak`. | Status `422 INVALID_STATUS_TRANSITION`; opsi ilegal tidak tampil di modal UI. | Otomatis | Lulus |
| **UJI-17** | State Machine | Status `selesai` tanpa catatan penyelesaian ditolak | Pilih status `selesai` dengan `catatan_penyelesaian` kosong lalu kirim. | Backend membalas `422`; tombol simpan di UI memvalidasi agar catatan diisi (bisa pakai template). | Otomatis | Lulus |
| **UJI-18** | Hak Akses (RBAC) | Petugas non-pemilik ditolak mengubah kendala orang lain | Petugas B mencoba `PUT /issues/:id` atau `POST /issues/:id/transitions` pada kendala milik Petugas A. | Backend membalas `403 FORBIDDEN`; tombol aksi & edit disembunyikan di UI. | Otomatis | Lulus |
| **UJI-19** | Reassign | Admin mengalihkan petugas pada kendala aktif | Admin pilih "Alihkan Petugas" pada kendala `baru`/`sedang_diproses` ke petugas aktif lain. | `assigned_to` diperbarui dan komentar sistem otomatis ditambahkan di timeline komentar. | Otomatis | Lulus |
| **UJI-20** | Komentar | Kirim & tampilkan komentar di detail kendala | Tulis komentar pada kolom komentar detail kendala lalu tekan Kirim. | Status `201 Created`, komentar tampil kronologis di timeline, tombol kirim tidak tertutup FAB. | Otomatis | Lulus |
| **UJI-21** | Hapus & Arsip | Hapus permanen hanya untuk status `baru` oleh Admin | Admin mencoba `DELETE /issues/:id` pada kendala `baru` vs kendala `sedang_diproses`/`selesai`. | Status `baru` terhapus `200 OK`; status lain ditolak `422` (UI hanya tampilkan opsi Arsipkan). | Otomatis | Lulus |
| **UJI-22** | Hapus & Arsip | Arsipkan dan tampilkan arsip | Admin mengarsipkan kendala `selesai`, lalu aktifkan filter `"Tampilkan arsip"`. | Kendala hilang dari daftar aktif dan muncul saat filter arsip aktif; Petugas mendapat `403`. | Otomatis | Lulus |
| **UJI-23** | Filter & Sorting | Filter petugas (`assigned_to=me` / `unassigned` / ID) & sorting | Pilih filter petugas dan urutan (mis. Prioritas tertinggi) di `FilterBottomSheet`. | Chip filter aktif tampil di atas daftar; parameter `assigned_to`, `sort_by`, `order` terkirim sesuai. | Otomatis | Lulus |
| **UJI-24** | Filter & Sorting | `sort_by` di luar whitelist ditolak | Kirim `GET /issues?sort_by=kolom_ilegal` atau `order=random`. | Status `400 BAD_REQUEST` dengan pesan ramah tanpa eksekusi SQL berbahaya. | Otomatis | Lulus |
| **UJI-25** | Daftar Kosong | Empty state saat tidak ada kendala / hasil filter kosong | Buka daftar kendala ketika hasil `GET /issues` kosong (`[]`). | UI menampilkan `EmptyState` informatif (bukan error atau layar putih kosong). | Otomatis | Lulus |
| **UJI-26** | Dashboard Sinkron | Angka dashboard & lonceng ikut berubah setelah mutasi | Ubah status kendala menjadi `selesai`, lalu cek Beranda dan Lonceng. | Helper `invalidateAfterIssueMutation` memperbarui metrik summary, donat, tren, due-soon, & laporan. | Otomatis | Lulus |
| **UJI-27** | Lonceng & Due Soon | Lonceng notifikasi menampilkan terlambat & jatuh tempo 24 jam | Buka panel/sheet lonceng saat ada kendala terlambat/jatuh tempo segera vs saat 0. | Badge menunjukkan total terlambat+due soon (hilang jika 0); tap item membuka halaman detail. | Otomatis | Lulus |
| **UJI-28** | Laporan & CSV | Sanitasi CSV formula injection | Ekspor CSV berisi judul berawalan `=CMD(...)`, `+`, `-`, `@`. | Sel diawali apostrof (`'`) pada output `GET /reports/export.csv`. | Otomatis | Lulus |
| **UJI-29** | Laporan & CSV | Validasi format tanggal `from`/`to` pada ekspor CSV | Kirim `GET /reports/export.csv?from=2026-99-99` atau `to=abc`. | Status `400 BAD_REQUEST` sebelum query database dijalankan. | Otomatis | Lulus |
| **UJI-30** | WhatsApp Share | Format pesan, batas 20 item, & opsi tanpa nama pelanggan | Panggil `GET /share/issues` dengan > 20 item dan `include_customer=false`. | Maks 20 item tampil dengan penanda `truncated: true`; nama pelanggan tidak disertakan saat `false`. | Otomatis | Lulus |
| **UJI-31** | Penanganan Error | Respon 404, 405, dan 500 JSON konsisten | Akses route tidak ada, metode HTTP salah, atau simulasi panic di handler. | Server membalas JSON standar `{success:false, data:null, error:{code, message}}` tanpa stack trace. | Otomatis | Lulus |
| **UJI-32** | Responsif & Overflow | Layar sempit `320dp`/`360dp` dengan `textScaler 1.3` | Render Beranda, Daftar, Detail, Wizard, Laporan, Pengaturan, Kelola Kategori/Petugas, & modal. | `tester.takeException()` bernilai `null` (bebas RenderFlex overflow). | Otomatis | Lulus |
| **UJI-33** | Layout Web | Web `1280x800` menampilkan sidebar & master-detail | Render `MainShell` dan `IssuesListScreen` pada lebar `>= 900px`. | Sidebar kiri tampil, hanya ada 1 tombol `+ Lapor Kendala` di top bar (FAB tersembunyi), master-detail aktif. | Otomatis | Lulus |
| **UJI-34** | Tema & Mode Gelap | Pergantian Mode Gelap & Gaya Warna Courtside tersimpan | Pilih tema Courtside & Mode Gelap di Pengaturan, lalu muat ulang provider. | Warna Courtside (hijau-pink) diterapkan tanpa indigo tersisa; preferensi tersimpan di `SharedPreferences`. | Otomatis | Lulus |
| **UJI-35** | End-to-End Web | Login Admin hingga selesai kendala di Chrome (`localhost:5000`) | Jalankan backend + Flutter web, login Admin, buat kendala, ubah status ke `selesai`. | Seluruh alur berjalan lancar di browser tanpa error CORS atau console error. | Manual | Belum diuji |
| **UJI-36** | End-to-End HP | Koneksi APK Android ke backend via Wi-Fi/Hotspot | Install APK `--dart-define=DEMO_MODE=true`, login, dan buka daftar kendala. | Aplikasi terhubung ke IP laptop, data tampil real-time dan responsif. | Manual | Belum diuji |
| **UJI-37** | Ekspor CSV Mobile | Bagikan file CSV lewat Share Sheet Android | Buka tab Laporan di HP, klik Ekspor CSV, lalu pilih WhatsApp / Files. | File `.csv` tersimpan di direktori sementara dan Share Sheet sistem terbuka normal. | Manual | Belum diuji |
| **UJI-38** | WhatsApp Intent | Buka aplikasi WhatsApp langsung dari Pratinjau | Pada halaman Daftar/Detail di HP, klik **Kirim ke WhatsApp** lalu tekan **Buka WhatsApp**. | Aplikasi WhatsApp terbuka dengan teks ringkasan kendala sudah terisi di kolom pesan. | Manual | Belum diuji |
| **UJI-39** | Kelola Kategori | Tambah, ubah SLA, dan coba hapus kategori terpakai di UI | Login Admin, buka Kelola Kategori, tambah kategori baru, lalu coba hapus kategori yang punya kendala. | Kategori baru tersimpan; hapus kategori terpakai menampilkan pesan error ramah. | Manual | Belum diuji |
| **UJI-40** | Keamanan Production | Validasi server gagal start jika `JWT_SECRET` default di production | Set `APP_ENV=production` dengan `JWT_SECRET` kosong/default lalu jalankan `cmd/api`. | Server langsung berhenti (`log.Fatal`) dan menolak berjalan dengan secret tidak aman. | Manual | Belum diuji |
| **UJI-41** | Skrip Demo | Uji `reset-db.ps1`, `backup-db.ps1`, dan `cmd/seed -reset` | Jalankan backup, reset DB dengan konfirmasi `y`, lalu jalankan seeder. | Backup `.sql` terbentuk di `backups/`, DB ter-reset bersih dengan tepat 40 kendala demo segar. | Manual | Belum diuji |
