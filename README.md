# KendalaKu — Sistem Manajemen Penanganan Kendala Pesanan

KendalaKu adalah aplikasi pelacakan dan penanganan kendala pemrosesan pesanan (*order issue tracking system*) yang dibangun dengan backend **Go (Gin + MySQL/MariaDB)** dan frontend **Flutter (Web, Desktop, & Android)**.

---

## 1. Fitur Utama

- **Autentikasi & Hak Akses Berbasis Role (`admin` & `petugas`)**: Login JWT, proteksi akun nonaktif di login dan middleware, serta ubah kata sandi.
- **Manajemen Kendala Pesanan**: Wizard pelaporan 3 langkah dengan *auto-save* draft per pengguna, kode otomatis (`KDL-YYYYMM-XXXX`), edit kendala, arsip, dan hapus permanen (khusus admin untuk status `baru`).
- **Transisi Status & Audit Trail**: State machine transisi status yang tervalidasi, catatan penyelesaian wajib saat `selesai` (dengan template cepat), komentar kolaboratif, dan pengalihan petugas (`reassign`).
- **Filter, Pencarian, & Pengurutan**: Filter status, prioritas, kategori, rentang tanggal, arsip, jatuh tempo/terlambat, filter petugas (`me`, `unassigned`, atau user tertentu), serta pengurutan aman berbasis whitelist.
- **Dashboard & Lonceng Notifikasi**: Ringkasan statistik, grafik tren (7 hari / 30 hari / 12 bulan), donat distribusi kategori, dan panel lonceng notifikasi (*Terlambat* & *Segera Jatuh Tempo 24 Jam*).
- **Laporan & Integrasi WhatsApp**: Rekapitulasi kasus per status/kategori, ekspor CSV (dengan sanitasi formula injection), serta pratinjau & kirim ringkasan kendala ke WhatsApp.
- **Kelola Kategori & Kelola Petugas (Admin)**: Pengaturan SLA/warna/ikon kategori, serta tambah/edit/aktifkan-nonaktifkan/reset kata sandi petugas.
- **Tema & Responsivitas**: Mode terang/gelap/sistem dan pilihan gaya warna **Indigo** maupun **Courtside** (hijau–pink).

---

## 2. Arsitektur Sistem

```mermaid
flowchart LR
    UI["Flutter App\n(Web / Android / Desktop)"] -->|HTTP/JSON + JWT| Router["Gin Router & Middleware\n(CORS, Auth + ActiveCheck, RBAC)"]
    Router --> Handler["Handler Layer\n(Validasi DTO & Response)"]
    Handler --> Service["Service Layer\n(Aturan Bisnis & State Machine)"]
    Service --> Repo["Repository Layer\n(sqlx + Query Whitelist)"]
    Repo --> DB[("MySQL 8 / MariaDB\n(UTC Timestamps)")]
```

---

## 3. Prasyarat

- **Go** `1.22+` (`go version`)
- **Flutter SDK** `3.x` / Dart `3.13+` (`flutter --version`)
- **MariaDB / MySQL 8** (melalui **XAMPP** pada port `3307`, atau **Docker Compose** pada port host `3308`)
- *(Opsional)* **Docker & Docker Compose** untuk menjalankan container MySQL + Backend

---

## 4. Cara Menjalankan

### A. Backend Lokal (XAMPP MariaDB Port `3307`)

1. Jalankan MySQL/MariaDB di XAMPP pada port `3307` dan buat database:
   ```sql
   CREATE DATABASE IF NOT EXISTS kendalaku CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
   ```
   *(Atau gunakan skrip `.\scripts\reset-db.ps1`)*
2. Salin konfigurasi environment backend:
   ```powershell
   Copy-Item backend\.env.example backend\.env
   ```
   Sesuaikan `DB_PORT=3307`, `DB_USER=root`, `DB_PASSWORD=`, `DB_NAME=kendalaku`, dan `JWT_SECRET`.
3. Jalankan server Go (migrasi SQL `000001`–`000003` dan seeder idempotent berjalan otomatis saat startup):
   ```powershell
   cd backend
   go run ./cmd/api
   ```
   Backend aktif di `http://localhost:8080`.

### B. Frontend Web (`flutter run -d web-server`)

```powershell
cd mobile
flutter pub get
flutter run -d web-server --web-port 5000
```
Buka browser ke `http://localhost:5000`. Untuk mengaktifkan tombol cepat *Akun Demo* di halaman login saat demo:
```powershell
flutter run -d web-server --web-port 5000 --dart-define=DEMO_MODE=true
```

### C. Build Android / HP dengan `API_BASE_URL` dan `DEMO_MODE`

Pastikan HP dan laptop berada pada jaringan Wi-Fi/hotspot yang sama, lalu cek IP laptop (misal `192.168.1.10`):
```powershell
cd mobile
flutter build apk --release `
  --dart-define=API_BASE_URL=http://192.168.1.10:8080/api/v1 `
  --dart-define=DEMO_MODE=true
```
> Catatan: Pada build rilis tanpa `--dart-define=DEMO_MODE=true`, form login kosong dan chip *Akun Demo* disembunyikan otomatis.

### D. Menjalankan dengan Docker Compose (Port Host `3308`)

1. Salin file `.env.example` di root proyek menjadi `.env`:
   ```powershell
   Copy-Item .env.example .env
   ```
2. Isi `JWT_SECRET` (wajib non-default saat `APP_ENV=production`) dan `DB_PASSWORD` pada `.env`.
3. Jalankan container:
   ```powershell
   docker compose up --build -d
   ```
   - Backend tersedia di `http://localhost:8080`
   - MySQL container dapat diakses dari host di `127.0.0.1:3308`

---

## 5. Akun Demo Awal

| Role | Nama | Email | Kata Sandi | Hak Akses Utama |
|---|---|---|---|---|
| **Admin** | Sonny (Admin Operasional) | `admin@kendalaku.com` | `password123` | Kelola kategori, kelola petugas, arsip, hapus kendala `baru`, reassign, seluruh aksi petugas |
| **Petugas** | Rina Petugas | `petugas1@kendalaku.com` | `password123` | Lapor kendala, ubah & transisi status kendala miliknya, komentar |
| **Petugas** | Budi Penanganan | `petugas2@kendalaku.com` | `password123` | Lapor kendala, ubah & transisi status kendala miliknya, komentar |

---

## 6. Daftar Variabel `.env`

| Variabel | Lokasi | Keterangan | Contoh / Default |
|---|---|---|---|
| `APP_ENV` | `backend/.env`, `.env` | Lingkungan aplikasi (`development` / `production`). Jika `production`, `JWT_SECRET` wajib non-default. | `development` |
| `GIN_MODE` | `backend/.env` | Mode router Gin (`debug` / `release` / `test`). | `release` |
| `APP_PORT` | `backend/.env`, `.env` | Port HTTP backend Go. | `8080` |
| `DB_HOST` | `backend/.env` | Host MySQL/MariaDB. | `127.0.0.1` |
| `DB_PORT` | `backend/.env`, `.env` | Port MySQL/MariaDB (`3307` untuk XAMPP, `3308` untuk host Docker). | `3307` / `3308` |
| `DB_USER` | `backend/.env`, `.env` | Username database. | `root` |
| `DB_PASSWORD` | `backend/.env`, `.env` | Kata sandi database. | *(kosong di XAMPP)* |
| `DB_NAME` | `backend/.env`, `.env` | Nama schema database. | `kendalaku` |
| `JWT_SECRET` | `backend/.env`, `.env` | Kunci penandatanganan token JWT. | *(wajib diganti)* |
| `JWT_EXPIRY_HOURS` | `backend/.env` | Masa berlaku token JWT (jam). | `72` |
| `CORS_ORIGINS` | `backend/.env`, `.env` | Daftar origin tambahan yang diizinkan (dipisah koma). | *(kosong)* |
| `SEED_RESET` | `backend/.env` / CLI | Jika `true`, membersihkan data uji `TEST-%` dan mereset 40 data kendala demo. | `false` |

---

## 7. Ringkasan Endpoint API

Dokumentasi lengkap kontrak request/response tersedia di [docs/API_SPEC.md](docs/API_SPEC.md).

| Kelompok | Endpoint | Keterangan |
|---|---|---|
| **Auth & Profil** | `POST /api/v1/auth/login`, `GET /api/v1/auth/me`, `PUT /api/v1/auth/password` | Login JWT, profil aktif, ubah sandi |
| **Petugas (Admin)** | `GET /api/v1/users`, `POST /api/v1/users`, `PUT /api/v1/users/:id`, `PATCH /api/v1/users/:id/active`, `PUT /api/v1/users/:id/reset-password` | Daftar user (`?aktif=true`), kelola akun petugas/admin |
| **Master Data** | `GET/POST/PUT/DELETE /api/v1/categories`, `GET /api/v1/orders` | Kategori masalah (CRUD admin) & pesanan simulasi |
| **Kendala** | `GET/POST /api/v1/issues`, `GET/PUT/DELETE /api/v1/issues/:id`, `PATCH /api/v1/issues/:id/archive` | CRUD kendala, filter, sorting whitelist, arsip |
| **Penanganan** | `POST/GET /api/v1/issues/:id/transitions`, `PATCH /api/v1/issues/:id/assign`, `GET/POST /api/v1/issues/:id/comments` | Transisi status, reassign (admin), komentar |
| **Dashboard & Laporan** | `GET /api/v1/dashboard/{summary,by-category,trend,due-soon}`, `GET /api/v1/reports/{recap,export.csv}`, `GET /api/v1/activities`, `GET /api/v1/share/issues` | Analitik, ekspor CSV, riwayat, teks WhatsApp |

---

## 8. Cara Menjalankan Pengujian

1. **Otomatis seluruh suite (PowerShell dari root proyek):**
   ```powershell
   .\scripts\run-tests.ps1
   ```
   *(Skrip akan memverifikasi koneksi MySQL pada port `3307`, menjalankan `go test -count=1 -v ./test`, `flutter analyze`, dan `flutter test`, lalu gagal jika ada FAIL atau SKIP).*
2. **Manual per bagian:**
   ```powershell
   cd backend; go test -count=1 -v ./test
   cd ..\mobile; flutter analyze; flutter test
   ```
3. **Seeder ulang data demo:**
   ```powershell
   cd backend; go run ./cmd/seed -reset
   ```

---

## 9. Troubleshooting

| Masalah | Penyebab Umum | Solusi |
|---|---|---|
| **Port `3307` / `8080` bentrok** | MariaDB lain atau proses lama masih memakai port. | Cek proses dengan `netstat -ano \| findstr 3307`, hentikan proses lama atau gunakan `DB_PORT=3308` di Docker Compose. |
| **Dirty migration** | Migrasi gagal di tengah jalan sehingga `schema_migrations.dirty = 1`. | Jalankan `.\scripts\reset-db.ps1` untuk membuat ulang database bersih, lalu jalankan ulang server/seeder. |
| **Timeout saat login / koneksi error di Web** | Backend Go belum berjalan atau `CORS_ORIGINS` tidak mengizinkan origin. | Pastikan `go run ./cmd/api` berjalan di port `8080` dan origin berasal dari `localhost` / IP privat / `CORS_ORIGINS`. |
| **HP Android tidak bisa terhubung** | `--dart-define=API_BASE_URL` masih mengarah ke `localhost` atau diblokir Windows Firewall. | Gunakan IP LAN laptop (mis. `http://192.168.x.x:8080/api/v1`), pastikan HP & laptop di hotspot/Wi-Fi yang sama, dan izinkan port `8080` di Windows Defender Firewall. |
