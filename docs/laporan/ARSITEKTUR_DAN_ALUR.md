# Arsitektur Sistem dan Alur Proses KendalaKu

---

## 1. Arsitektur Berlapis (Layered Architecture)

### 1.1 Backend (Go + Gin + sqlx + MySQL/MariaDB)
Backend menerapkan pemisahan tanggung jawab menjadi 4 lapisan utama:

```text
HTTP Request (Flutter Web / Android / Client)
   │
   ▼
[Middleware Layer]  ──► Gin Logger, CustomRecovery (500 JSON), CORSMiddleware,
   │                    AuthMiddlewareWithActiveCheck (JWT + cek users.aktif),
   │                    RequireRole (admin / petugas)
   ▼
[Handler Layer]     ──► internal/handler/* : Validasi payload JSON/query,
   │                    mapping error ke response.APIResponse standar
   ▼
[Service Layer]     ──► internal/service/* : Aturan bisnis, state machine status,
   │                    RBAC kepemilikan kendala, generator kode, sanitasi CSV
   ▼
[Repository Layer]  ──► internal/repository/mysql/* : Query SQL terparameterisasi
   │                    (sqlx), transaksi atomik DB (BeginTxx / Commit)
   ▼
[Database MySQL]    ──► Tabel InnoDB + migrasi golang-migrate + seeder idempotent
```

### 1.2 Frontend (Flutter + Riverpod + GoRouter + Dio)
1. **Presentation Layer (`lib/features/*/presentation`)**: Layar responsif (`MainShell` sidebar >= 900px / bottom nav < 900px), widget reusable (`AppCard`, `StatCard`, `StatusPill`, `PriorityPill`, `PastelIconBox`, `GradientHeroCard`), serta dukungan tema **Indigo** & **Courtside** (Terang/Gelap).
2. **State Management (`Riverpod`)**: Provider untuk auth, daftar kendala (filter, sort, paginasi), detail, dashboard, laporan, kategori, pengguna, dan preferensi tema (`SharedPreferences`).
3. **Data & Network (`Dio` + `ErrorMapper`)**: Interceptor menyisipkan header `Authorization: Bearer <token>`, menangani `401` (auto logout), dan memetakan error jaringan/HTTP menjadi pesan Bahasa Indonesia ramah pengguna.

---

## 2. Diagram State Machine Status Kendala

Validasi transisi status dikunci di backend (`domain.IsValidStatusTransition`) dan direfleksikan pada `ModalTransisiStatus` di frontend:

```mermaid
stateDiagram-v2
    [*] --> baru : Lapor Kendala (POST /issues)
    baru --> sedang_diproses : Mulai tangani
    baru --> ditolak : Tolak laporan

    sedang_diproses --> menunggu_informasi : Butuh konfirmasi/info
    sedang_diproses --> selesai : Selesai (WAJIB catatan_penyelesaian)
    sedang_diproses --> ditolak : Tolak kendala

    menunggu_informasi --> sedang_diproses : Info diterima, lanjut proses

    selesai --> [*] : Status akhir (terkunci)
    ditolak --> [*] : Status akhir (terkunci)
```

---

## 3. Alur Transaksi & Penomoran Kode Kendala

1. **Penomoran Kode Kendala (`KDL-YYYYMM-XXXX`)**:
   - Saat `POST /api/v1/issues`, service mengambil waktu UTC saat ini (`YYYYMM`) dan menghitung nomor urut berikutnya di dalam transaksi database agar kode unik `KDL-202612-0001` terbentuk konsisten.
   - Jika `tenggat_at` tidak diisi oleh pelapor, sistem otomatis menghitung `UTC_NOW + category.tenggat_jam`.
2. **Transaksi Atomik Penanganan**:
   - **Buat Kendala**: Menyisipkan baris `order_issues` + baris awal `issue_transactions` (`status_sebelumnya=''`, `status_baru='baru'`) dalam satu transaksi.
   - **Transisi Status (`POST /issues/:id/transitions`)**: Memverifikasi hak akses (`admin` atau `petugas` pemilik `assigned_to`), memvalidasi transisi state machine, memperbarui `status` (serta `resolved_at` & `catatan_penyelesaian` bila `selesai`), dan menyisipkan log ke `issue_transactions`.
   - **Reassign (`PATCH /issues/:id/assign`)**: Memperbarui `assigned_to` ke petugas aktif dan otomatis menulis komentar sistem (`tipe='sistem'`) ke `issue_comments`.

---

## 4. Matriks Hak Akses (Role x Aksi)

| Aksi / Fitur | Admin | Petugas (Pemilik `assigned_to`) | Petugas (Bukan Pemilik) |
|---|---|---|---|
| Login & Lihat Profil (`GET /auth/me`) | Ya | Ya | Ya |
| Ganti Password Sendiri (`PUT /auth/password`) | Ya | Ya | Ya |
| Lihat Daftar, Detail, Riwayat, Komentar, Dashboard, Laporan, Ekspor CSV, Share WA | Ya | Ya | Ya |
| Lapor Kendala Baru (`POST /issues`) | Ya | Ya | Ya |
| Kirim Komentar (`POST /issues/:id/comments`) | Ya | Ya | Ya |
| Edit Kendala (`PUT /issues/:id`) *(selama belum selesai/ditolak)* | Ya | Ya | Tidak (`403`) |
| Ubah Status (`POST /issues/:id/transitions`) | Ya | Ya | Tidak (`403`) |
| Reassign Petugas (`PATCH /issues/:id/assign`) | Ya | Tidak (`403`) | Tidak (`403`) |
| Arsipkan / Pulihkan Kendala (`PATCH /issues/:id/archive`) | Ya | Tidak (`403`) | Tidak (`403`) |
| Hapus Permanen Kendala (`DELETE /issues/:id`, hanya status `baru`) | Ya | Tidak (`403`) | Tidak (`403`) |
| Kelola Kategori (`POST/PUT/DELETE /categories`) | Ya | Tidak (`403`) | Tidak (`403`) |
| Kelola Petugas (`POST/PUT/PATCH active/reset-password /users`) | Ya | Tidak (`403`) | Tidak (`403`) |

---

## 5. Daftar Ringkas Endpoint API (`/api/v1`)

| Kelompok | Method & Path | Role | Keterangan |
|---|---|---|---|
| **Health** | `GET /health` | Publik | Cek status server |
| **Auth** | `POST /auth/login` | Publik | Autentikasi JWT (tolak user nonaktif) |
| **Auth** | `GET /auth/me`, `PUT /auth/password` | Semua Login | Profil & ganti kata sandi sendiri |
| **Users** | `GET /users` | Semua Login | Daftar user (dukung `?aktif=true`) |
| **Users** | `POST /users`, `PUT /users/:id`, `PATCH /users/:id/active`, `PUT /users/:id/reset-password` | Admin | Kelola akun petugas/admin |
| **Categories** | `GET /categories` | Semua Login | Daftar kategori (`?aktif=true`) |
| **Categories** | `POST /categories`, `PUT /categories/:id`, `DELETE /categories/:id` | Admin | Kelola kategori & SLA |
| **Orders** | `GET /orders` | Semua Login | Daftar pesanan simulasi |
| **Issues** | `GET /issues`, `GET /issues/:id`, `POST /issues` | Semua Login | Daftar (filter, sort whitelist, paginasi), detail, buat |
| **Issues** | `PUT /issues/:id`, `POST /issues/:id/transitions` | Admin / Pemilik | Edit & transisi status kendala |
| **Issues** | `PATCH /issues/:id/assign`, `PATCH /issues/:id/archive`, `DELETE /issues/:id` | Admin | Alihkan petugas, arsip, hapus (status `baru`) |
| **Issues** | `GET /issues/:id/transitions`, `GET/POST /issues/:id/comments` | Semua Login | Timeline transisi & diskusi komentar |
| **Share** | `GET /share/issues` | Semua Login | Teks ringkasan WhatsApp (maks 20 item) |
| **Dashboard** | `GET /dashboard/summary`, `by-category`, `trend`, `due-soon` | Semua Login | Analitik ringkasan, donat, tren, lonceng SLA |
| **Reports** | `GET /reports/recap`, `GET /reports/export.csv` | Semua Login | Rekap laporan & unduh CSV (sanitasi formula) |
| **Activities** | `GET /activities` | Semua Login | Audit trail aktivitas tim |
