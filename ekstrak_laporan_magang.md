# Ekstrak Analisis Kode Program — KendalaKu

**Judul Laporan Magang Industri:** *Pengembangan Sistem Manajemen Penanganan Kendala Pesanan*  
**Sumber Data:** Analisis langsung terhadap seluruh kode sumber Backend (Go) dan Frontend (Flutter/Dart) pada workspace `kendalaku`.

---

## 1. Tech Stack, Dependensi, dan Konfigurasi

### 1.1 Versi Platform & Bahasa Pemrograman
| Komponen | Versi / Spesifikasi | Sumber |
| :--- | :--- | :--- |
| **Backend Language** | Go `1.26.0` (terpasang `go1.27.1 windows/amd64`) | `backend/go.mod` |
| **Frontend Framework** | Flutter `3.47.1` (channel `stable`) | `flutter --version` |
| **Frontend Language** | Dart `3.13.1` (`sdk: ^3.13.1`) | `mobile/pubspec.yaml` |
| **Database** | MySQL `8.0` (`utf8mb4`, `utf8mb4_unicode_ci`, timezone UTC `+00:00`) | `docker-compose.yml` |
| **Web Framework / Router** | Gin (`github.com/gin-gonic/gin v1.12.0`) | `backend/go.mod` |
| **ORM / Driver Database** | `sqlx` (`github.com/jmoiron/sqlx v1.4.0`) + `go-sql-driver/mysql v1.10.1` | `backend/go.mod` |

### 1.2 Daftar Dependensi Utama

#### Backend (`backend/go.mod`)
| Package | Versi | Fungsi |
| :--- | :--- | :--- |
| `github.com/gin-gonic/gin` | `v1.12.0` | HTTP web framework, routing, middleware, dan JSON binding |
| `github.com/jmoiron/sqlx` | `v1.4.0` | Ekstensi `database/sql` untuk mapping query SQL ke struct Go |
| `github.com/go-sql-driver/mysql` | `v1.10.1` | Driver resmi koneksi database MySQL |
| `github.com/golang-jwt/jwt/v5` | `v5.3.1` | Pembuatan dan validasi token autentikasi JWT (HS256) |
| `github.com/golang-migrate/migrate/v4` | `v4.20.1` | Eksekusi migrasi skema database SQL secara terstruktur (`up`/`down`) |
| `github.com/joho/godotenv` | `v1.5.1` | Memuat variabel konfigurasi dari file `.env` |
| `golang.org/x/crypto` | `v0.58.0` | Hashing dan verifikasi kata sandi menggunakan algoritma `bcrypt` |
| `github.com/go-playground/validator/v10` | `v10.30.1` | Validasi tag struct request DTO pada Gin |

#### Frontend (`mobile/pubspec.yaml`)
| Package | Versi | Fungsi |
| :--- | :--- | :--- |
| `flutter_riverpod` | `^3.4.3` | State management reaktif dan dependency injection (`NotifierProvider`, `FutureProvider`) |
| `go_router` | `^18.1.1` | Routing deklaratif, proteksi rute (`redirect`), dan nested `ShellRoute` |
| `dio` | `^5.11.1` | HTTP client dengan dukungan `InterceptorsWrapper` dan timeout |
| `google_fonts` | `^6.2.1` | Tipografi aplikasi menggunakan font *Plus Jakarta Sans* |
| `fl_chart` | `^1.3.0` | Visualisasi grafik pada Dashboard (`PieChart` donat & `LineChart` tren) |
| `intl` | `^0.20.3` | Pemformatan tanggal/waktu dan rentang tanggal laporan |
| `shared_preferences` | `^2.5.6` | Penyimpanan lokal token JWT dan preferensi tema (`ThemeMode`) |
| `url_launcher` | `^6.3.3` | Membuka tautan eksternal `https://wa.me/...` untuk berbagi kendala ke WhatsApp |
| `cupertino_icons` | `^1.0.8` | Ikon standar bergaya iOS |

### 1.3 Mekanisme Autentikasi
Sistem menggunakan autentikasi **Stateless JWT (JSON Web Token)** dengan algoritma penandatanganan **HS256** (`github.com/golang-jwt/jwt/v5`):
1. **Password Hashing:** Kata sandi pengguna di-hash menggunakan `bcrypt` (`bcrypt.DefaultCost`) melalui `pkg/hash/hash.go` (`MakePassword` / `CheckPassword`).
2. **Token Generation:** Saat login berhasil, backend menghasilkan JWT melalui `TokenMaker.GenerateToken` (`pkg/jwt/jwt.go`) dengan payload `Claims`:
   - `user_id` (`uint64`)
   - `email` (`string`)
   - `nama` (`string`)
   - `role` (`string`: `admin` atau `petugas`)
   - `exp` (default `72` jam dari `JWT_EXPIRY_HOURS`), `iat`, dan `sub`.
3. **Token Validation (Backend):** Setiap endpoint terproteksi melewati `middleware.AuthMiddleware(tokenMaker)` yang membaca header `Authorization: Bearer <token>`, memvalidasi tanda tangan & masa berlaku token, lalu menyimpan `*jwt.Claims` ke `gin.Context` dengan key `authorization_payload`. Otorisasi berbasis role ditangani oleh `middleware.RequireRole(...)`.
4. **Penyimpanan & Interceptor (Frontend):** Di Flutter (`mobile/lib/core/network/api_client.dart`), token disimpan pada `SharedPreferences` dengan key `kendalaku_auth_token`. Dio `InterceptorsWrapper` otomatis menyisipkan header `Authorization: Bearer <token>` pada setiap request (`onRequest`). Jika server merespons `401 Unauthorized` (`onError`), interceptor memanggil `ApiClient.clearAuth()` dan `ApiClient.onUnauthorized?.call()` untuk memicu logout otomatis dan mengarahkan pengguna ke `/login`.

### 1.4 Konfigurasi Koneksi Database & API
- **Konfigurasi Backend (`backend/internal/config/config.go` & `backend/pkg/database/mysql.go`):**
  - Membaca `.env` via `godotenv.Load()` dengan nilai default: `APP_PORT=8080`, `DB_HOST=127.0.0.1`, `DB_PORT=3307`, `DB_USER=kendalaku_user`, `DB_PASSWORD=kendalaku_pass`, `DB_NAME=kendalaku_db`, `JWT_EXPIRY_HOURS=72`.
  - DSN Koneksi: `%s:%s@tcp(%s:%s)/%s?charset=utf8mb4&parseTime=true&loc=UTC` (dan tambahan `&multiStatements=true` khusus untuk `golang-migrate`).
  - Connection Pool MySQL: `SetMaxOpenConns(25)`, `SetMaxIdleConns(10)`, `SetConnMaxLifetime(15 * time.Minute)`, `SetConnMaxIdleTime(5 * time.Minute)`, serta eksekusi `SET time_zone = '+00:00'` saat inisialisasi.
  - Saat startup (`backend/cmd/api/main.go`), backend otomatis menjalankan migrasi SQL (`database.RunMigrations`) dan seeding idempotent (`database.SeedDatabase`).
- **Konfigurasi Frontend (`mobile/lib/core/config/api_config.dart`):**
  - Mendukung injeksi URL saat build melalui `--dart-define=API_BASE_URL=...` (otomatis menambahkan suffix `/api/v1` jika belum ada).
  - Default URL otomatis berdasarkan platform:
    - Web / Desktop (Windows, macOS, Linux) / iOS: `http://localhost:8080/api/v1`
    - Android Emulator: `http://10.0.2.2:8080/api/v1`
  - Timeout koneksi & penerimaan data: masing-masing `10 detik` (`Duration(seconds: 10)`).

---

## 2. Arsitektur Sistem & Struktur Folder

### 2.1 Struktur Folder Utama

```text
kendalaku/
├── docker-compose.yml                  # Orkestrasi MySQL 8.0 & Backend API
├── backend/                            # Service Backend (Go + Gin + sqlx)
│   ├── cmd/api/main.go                 # Entrypoint server, init DB, migrasi, seeder, router
│   ├── internal/
│   │   ├── config/config.go            # Loader konfigurasi .env & DSN MySQL
│   │   ├── domain/
│   │   │   ├── models.go               # Entity struct & state machine ValidateStatusTransition
│   │   │   └── dto.go                  # Request/Response DTO & filter query struct
│   │   ├── handler/
│   │   │   ├── router.go               # Definisi rute API /api/v1, 404/405, middleware
│   │   │   └── handler.go              # HTTP handler (binding JSON, validasi, response)
│   │   ├── middleware/auth.go          # AuthMiddleware (JWT), RequireRole, CORSMiddleware
│   │   ├── repository/mysql/
│   │   │   └── repository.go           # Query SQL langsung ke MySQL via sqlx
│   │   └── service/service.go          # Logika bisnis, transaksi DB, agregasi laporan, WhatsApp text
│   ├── migrations/                     # File migrasi SQL up/down (000001 & 000002)
│   ├── pkg/
│   │   ├── database/                   # InitDB, RunMigrations, SeedDatabase
│   │   ├── hash/hash.go                # Wrapper bcrypt
│   │   ├── jwt/jwt.go                  # TokenMaker HS256
│   │   └── response/response.go        # Format JSON standar, CustomRecovery, FormatValidationError
│   └── test/                           # Integration & unit tests Go
└── mobile/                             # Aplikasi Client (Flutter Web & Mobile)
    └── lib/
        ├── main.dart                   # Entrypoint Flutter, global error handler, KendalaKuApp
        ├── core/
        │   ├── config/api_config.dart  # Base URL dinamis per platform & timeout
        │   ├── network/api_client.dart # Instance Dio & JWT/401 Interceptor
        │   ├── router/app_router.dart  # GoRouter + Auth redirect + ShellRoute
        │   ├── theme/                  # app_colors.dart & app_theme.dart (Plus Jakarta Sans)
        │   └── utils/                  # error_mapper.dart, date_util.dart, icon_util.dart, whatsapp_util.dart, web_download*.dart
        ├── data/
        │   ├── models/models.dart      # Model Dart & parser fromJson tahan null
        │   └── repositories/
        │       └── kendala_repository.dart # Pemanggilan seluruh endpoint REST API
        ├── providers/app_providers.dart # State & FutureProvider Riverpod
        └── views/
            ├── auth/                   # login_screen.dart
            ├── categories/             # manage_categories_screen.dart
            ├── dashboard/              # dashboard_screen.dart
            ├── error/                  # error_screens.dart (403, 404, 500)
            ├── issues/                 # issues_list_screen.dart, issue_detail_screen.dart, issue_wizard_screen.dart
            ├── reports/                # reports_screen.dart
            ├── settings/               # settings_screen.dart
            ├── shell/                  # main_shell.dart (Sidebar Web & BottomNav Mobile)
            └── widgets/                # design_system.dart, issue_card.dart, badges.dart, error_view.dart, filter_bottom_sheet.dart, reassign_modal.dart, status_transition_modal.dart, whatsapp_preview_sheet.dart
```

### 2.2 Alur Komunikasi Data End-to-End
1. **Antarmuka Flutter (`views/`):** Pengguna berinteraksi dengan widget (misalnya menekan tombol login, mengisi wizard kendala, atau memilih filter). Widget memanggil notifier atau provider di `app_providers.dart`.
2. **Provider & Repository (`providers/` -> `data/repositories/kendala_repository.dart`):** Provider memanggil method pada `KendalaRepository` (contoh: `getIssues(...)`, `transitionStatus(...)`).
3. **API Client & Interceptor (`core/network/api_client.dart`):** `ApiClient.dio` mengirim HTTP request ke `ApiConfig.baseUrl` (`/api/v1/...`). `InterceptorsWrapper.onRequest` membaca token dari `SharedPreferences` dan menyisipkan header `Authorization: Bearer <token>`.
4. **Router & Middleware Go (`internal/handler/router.go` & `internal/middleware/auth.go`):** Request diterima Gin, melewati `gin.Logger()`, `response.CustomRecovery()`, dan `middleware.CORSMiddleware()`. Rute terproteksi melewati `AuthMiddleware` (validasi JWT) dan jika perlu `RequireRole("admin")`.
5. **Handler (`internal/handler/handler.go`):** Handler melakukan binding JSON (`ShouldBindJSON`) atau parsing query parameter/path ID, memvalidasi format input dengan `FormatValidationError`, lalu meneruskan ke layer Service.
6. **Service (`internal/service/service.go`):** Menjalankan aturan bisnis (misalnya perhitungan SLA, validasi state machine status, hak akses kepemilikan petugas, transaksi database `BeginTx()` dengan `SELECT ... FOR UPDATE`, dan agregasi statistik).
7. **Repository & Database (`internal/repository/mysql/repository.go`):** Mengeksekusi query SQL terparameterisasi melalui `sqlx` ke MySQL 8.0 (`order_issues`, `issue_transactions`, `issue_comments`, dll.).
8. **Response Kembali ke Flutter (`pkg/response/response.go` -> `error_mapper.dart` -> UI):**
   - Backend selalu mengembalikan amplop JSON standar `APIResponse`: `{"success": true/false, "data": ..., "error": {"code": "...", "message": "..."}}` (kecuali endpoint `/reports/export.csv` yang mengembalikan stream `text/csv`).
   - Di Flutter, respons sukses diparsing oleh `Model.fromJson(...)` (dengan perlindungan null-safe list `(list as List?) ?? const []`) dan memperbarui state Riverpod sehingga UI ter-render ulang.
   - Jika terjadi error HTTP/jaringan, interceptor `Dio` meneruskan pesan ramah hasil pemetaan `ErrorMapper.map(e)` ke UI (atau mengeksekusi logout otomatis pada status `401`).

---

## 3. Skema Basis Data & Relasi Antar Tabel

Seluruh skema tabel didefinisikan pada `backend/migrations/000001_init_schema.up.sql` dan `backend/migrations/000002_issue_comments.up.sql` dengan engine `InnoDB` dan charset `utf8mb4_unicode_ci`.

### 3.1 Daftar Tabel & Query `CREATE TABLE`

#### 1. Tabel `users`
- **Fungsi:** Menyimpan data akun pengguna sistem (`admin` dan `petugas`), kredensial login (`password_hash` bcrypt), serta role hak akses.
```sql
CREATE TABLE IF NOT EXISTS users (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(100) NOT NULL,
    email VARCHAR(191) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role ENUM('admin', 'petugas') NOT NULL DEFAULT 'petugas',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

#### 2. Tabel `problem_categories`
- **Fungsi:** Menyimpan master kategori kendala pesanan beserta atribut visual (`warna_hex`, `ikon`), standar SLA penyelesaian dalam jam (`tenggat_jam`), dan status aktif/nonaktif.
```sql
CREATE TABLE IF NOT EXISTS problem_categories (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(100) NOT NULL,
    warna_hex VARCHAR(7) NOT NULL DEFAULT '#4F46E5',
    ikon VARCHAR(50) NOT NULL DEFAULT 'warning_amber_rounded',
    tenggat_jam INT NOT NULL DEFAULT 24,
    aktif TINYINT(1) NOT NULL DEFAULT 1,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

#### 3. Tabel `orders`
- **Fungsi:** Menyimpan data pesanan simulasi pelanggan (nomor pesanan, nama pelanggan, produk, dan jumlah) yang menjadi objek pelaporan kendala.
```sql
CREATE TABLE IF NOT EXISTS orders (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    kode_pesanan VARCHAR(50) NOT NULL UNIQUE,
    nama_pelanggan VARCHAR(150) NOT NULL,
    produk TEXT NOT NULL,
    jumlah INT NOT NULL DEFAULT 1,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

#### 4. Tabel `order_issues`
- **Fungsi:** Tabel inti untuk menyimpan data kendala pesanan, kode unik (`KDL-YYYYMM-XXXX`), prioritas, status penanganan, tenggat SLA (`tenggat_at`), petugas tertugas (`assigned_to`), catatan penyelesaian, status arsip, serta jejak pembuat dan waktu penyelesaian.
```sql
CREATE TABLE IF NOT EXISTS order_issues (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    kode_kendala VARCHAR(30) NOT NULL UNIQUE,
    order_id BIGINT UNSIGNED NOT NULL,
    category_id BIGINT UNSIGNED NOT NULL,
    judul VARCHAR(200) NOT NULL,
    deskripsi TEXT NOT NULL,
    prioritas ENUM('rendah', 'sedang', 'tinggi', 'kritis') NOT NULL DEFAULT 'sedang',
    status ENUM('baru', 'sedang_diproses', 'menunggu_informasi', 'selesai', 'ditolak') NOT NULL DEFAULT 'baru',
    tenggat_at DATETIME NOT NULL,
    assigned_to BIGINT UNSIGNED NULL,
    catatan_penyelesaian TEXT NULL,
    is_archived TINYINT(1) NOT NULL DEFAULT 0,
    created_by BIGINT UNSIGNED NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    resolved_at DATETIME NULL,
    
    CONSTRAINT fk_issues_order FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE RESTRICT,
    CONSTRAINT fk_issues_category FOREIGN KEY (category_id) REFERENCES problem_categories(id) ON DELETE RESTRICT,
    CONSTRAINT fk_issues_assigned FOREIGN KEY (assigned_to) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT fk_issues_creator FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE RESTRICT,
    
    INDEX idx_order_issues_status (status),
    INDEX idx_order_issues_category (category_id),
    INDEX idx_order_issues_assigned (assigned_to),
    INDEX idx_order_issues_tenggat (tenggat_at),
    INDEX idx_order_issues_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

#### 5. Tabel `issue_transactions`
- **Fungsi:** Menyimpan audit trail/riwayat setiap perubahan status penanganan kendala (status sebelumnya, status baru, catatan tindakan petugas, dan pelaku perubahan).
```sql
CREATE TABLE IF NOT EXISTS issue_transactions (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    issue_id BIGINT UNSIGNED NOT NULL,
    status_sebelumnya VARCHAR(30) NOT NULL,
    status_baru VARCHAR(30) NOT NULL,
    catatan_tindakan TEXT NOT NULL,
    oleh_user_id BIGINT UNSIGNED NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT fk_trans_issue FOREIGN KEY (issue_id) REFERENCES order_issues(id) ON DELETE CASCADE,
    CONSTRAINT fk_trans_user FOREIGN KEY (oleh_user_id) REFERENCES users(id) ON DELETE RESTRICT,
    
    INDEX idx_issue_transactions_issue (issue_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

#### 6. Tabel `issue_attachments`
- **Fungsi:** Disiapkan pada migrasi awal untuk menyimpan metadata lampiran file kendala (`nama_file`, `path`). *(Catatan: Pada kode backend dan frontend saat ini, tabel ini sudah tersedia di skema SQL namun belum memiliki endpoint upload/download aktif).*
```sql
CREATE TABLE IF NOT EXISTS issue_attachments (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    issue_id BIGINT UNSIGNED NOT NULL,
    nama_file VARCHAR(255) NOT NULL,
    path VARCHAR(500) NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT fk_attach_issue FOREIGN KEY (issue_id) REFERENCES order_issues(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

#### 7. Tabel `issue_comments`
- **Fungsi:** Menyimpan komentar diskusi tim (`tipe = 'komentar'`) maupun catatan aktivitas sistem otomatis seperti pengalihan petugas (`tipe = 'sistem'`) pada sebuah kendala.
```sql
CREATE TABLE IF NOT EXISTS issue_comments (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    issue_id BIGINT UNSIGNED NOT NULL,
    user_id BIGINT UNSIGNED NOT NULL,
    tipe ENUM('komentar', 'sistem') NOT NULL DEFAULT 'komentar',
    isi TEXT NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_comments_issue FOREIGN KEY (issue_id) REFERENCES order_issues(id) ON DELETE CASCADE,
    CONSTRAINT fk_comments_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE RESTRICT,

    INDEX idx_issue_comments_issue (issue_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

### 3.2 Relasi Antar Tabel (Bahan ERD)
Seluruh relasi pada basis data KendalaKu berbentuk **One-to-Many (1:N)**:

| Tabel Induk (1) | Tabel Anak (N) | Kolom Penghubung (FK -> PK) | Perilaku `ON DELETE` | Keterangan Bisnis |
| :--- | :--- | :--- | :--- | :--- |
| `orders` | `order_issues` | `order_issues.order_id` -> `orders.id` | `RESTRICT` | Satu pesanan dapat memiliki banyak laporan kendala. |
| `problem_categories` | `order_issues` | `order_issues.category_id` -> `problem_categories.id` | `RESTRICT` | Satu kategori masalah mengelompokkan banyak kendala. |
| `users` | `order_issues` | `order_issues.created_by` -> `users.id` | `RESTRICT` | Satu pengguna (pelapor) dapat membuat banyak kendala. |
| `users` | `order_issues` | `order_issues.assigned_to` -> `users.id` | `RESTRICT` | Satu petugas dapat ditugaskan menangani banyak kendala (nullable). |
| `order_issues` | `issue_transactions` | `issue_transactions.issue_id` -> `order_issues.id` | `CASCADE` | Satu kendala memiliki banyak riwayat transisi status. |
| `users` | `issue_transactions` | `issue_transactions.oleh_user_id` -> `users.id` | `RESTRICT` | Satu pengguna dapat melakukan banyak aksi transisi status. |
| `order_issues` | `issue_comments` | `issue_comments.issue_id` -> `order_issues.id` | `CASCADE` | Satu kendala memiliki banyak komentar/log sistem. |
| `users` | `issue_comments` | `issue_comments.user_id` -> `users.id` | `RESTRICT` | Satu pengguna dapat menulis banyak komentar. |
| `order_issues` | `issue_attachments` | `issue_attachments.issue_id` -> `order_issues.id` | `CASCADE` | Satu kendala dapat memiliki banyak lampiran file. |

---

## 4. Daftar Aktor (Role), Endpoint API, dan Alur Bisnis

### 4.1 Daftar Aktor (Role) & Hak Akses
Berdasarkan `domain.RoleAdmin`, `domain.RolePetugas`, `middleware.RequireRole`, dan pengecekan kepemilikan di `service.go`:

1. **`admin` (Administrator Operasional)**
   - Akses penuh ke seluruh fitur baca, dashboard, laporan, ekspor CSV, share WhatsApp, dan komentar.
   - **Eksklusif Admin:**
     - Mengelola master kategori masalah (Tambah, Ubah, Hapus kategori).
     - Mengarsipkan/memulihkan kendala (`PATCH /issues/:id/archive`).
     - Menghapus permanen kendala berstatus `baru` (`DELETE /issues/:id`).
     - Mengalihkan penugasan kendala ke petugas lain (`PATCH /issues/:id/assign`).
     - Mengubah data atau memproses transisi status kendala milik siapa saja.
2. **`petugas` (Petugas Penanganan)**
   - Dapat melihat dashboard, daftar kendala, detail kendala, pesanan, kategori, laporan/ekspor CSV, log aktivitas, komentar, dan share WhatsApp.
   - Dapat melaporkan kendala baru (`POST /issues`) dan menambahkan komentar pada kendala (`POST /issues/:id/comments`).
   - **Pembatasan Kepemilikan:** Pada `PUT /issues/:id` dan `POST /issues/:id/transitions`, petugas **hanya** diizinkan mengubah atau memproses kendala yang ditugaskan kepada dirinya sendiri (`existing.AssignedTo == userID`). Jika bukan miliknya, backend mengembalikan `403 Forbidden`.
   - Tidak dapat mengakses endpoint khusus Admin (kategori CUD, arsip, hapus kendala, reassign).

### 4.2 Daftar Lengkap Endpoint API (`backend/internal/handler/router.go`)

Base URL: `/api/v1` (kecuali `/health`).

| No | Method | Path | Deskripsi Fungsi | Role Diizinkan |
| :--- | :--- | :--- | :--- | :--- |
| 1 | `GET` | `/health` | Health check status server API | Publik |
| 2 | `POST` | `/api/v1/auth/login` | Autentikasi pengguna dan penerbitan token JWT | Publik |
| 3 | `GET` | `/api/v1/auth/me` | Mengambil profil pengguna yang sedang login | `admin`, `petugas` |
| 4 | `PUT` | `/api/v1/auth/password` | Mengubah kata sandi akun pengguna saat ini | `admin`, `petugas` |
| 5 | `GET` | `/api/v1/users` | Mengambil daftar seluruh pengguna/petugas | `admin`, `petugas` |
| 6 | `GET` | `/api/v1/categories` | Mengambil daftar kategori masalah (opsional `?aktif=true`) | `admin`, `petugas` |
| 7 | `POST` | `/api/v1/categories` | Menambah kategori masalah baru | `admin` |
| 8 | `PUT` | `/api/v1/categories/:id` | Memperbarui data kategori masalah | `admin` |
| 9 | `DELETE` | `/api/v1/categories/:id` | Menghapus kategori (ditolak jika sudah dipakai kendala) | `admin` |
| 10 | `GET` | `/api/v1/orders` | Mengambil daftar pesanan simulasi | `admin`, `petugas` |
| 11 | `GET` | `/api/v1/issues` | Daftar kendala dengan filter, pencarian, dan paginasi | `admin`, `petugas` |
| 12 | `POST` | `/api/v1/issues` | Membuat laporan kendala baru + kode otomatis & riwayat awal | `admin`, `petugas` |
| 13 | `GET` | `/api/v1/issues/:id` | Mengambil detail lengkap satu kendala (termasuk status overdue) | `admin`, `petugas` |
| 14 | `PUT` | `/api/v1/issues/:id` | Memperbarui judul, deskripsi, prioritas, penugasan, tenggat | `admin`, `petugas` (pemilik) |
| 15 | `PATCH` | `/api/v1/issues/:id/archive` | Mengarsipkan atau memulihkan kendala | `admin` |
| 16 | `DELETE` | `/api/v1/issues/:id` | Menghapus permanen kendala (hanya jika status `baru`) | `admin` |
| 17 | `PATCH` | `/api/v1/issues/:id/assign` | Mengalihkan penugasan kendala ke petugas lain + log sistem | `admin` |
| 18 | `GET` | `/api/v1/issues/:id/comments` | Mengambil daftar komentar & log sistem pada kendala | `admin`, `petugas` |
| 19 | `POST` | `/api/v1/issues/:id/comments` | Menambahkan komentar baru pada kendala | `admin`, `petugas` |
| 20 | `GET` | `/api/v1/share/issues` | Menghasilkan teks ringkasan kendala terformat untuk WhatsApp | `admin`, `petugas` |
| 21 | `POST` | `/api/v1/issues/:id/transitions` | Menjalankan transisi status kendala + mencatat riwayat | `admin`, `petugas` (pemilik) |
| 22 | `GET` | `/api/v1/issues/:id/transitions` | Mengambil riwayat transisi status satu kendala | `admin`, `petugas` |
| 23 | `GET` | `/api/v1/dashboard/summary` | Statistik ringkasan kendala (total, per status, terlambat, rata-rata jam) | `admin`, `petugas` |
| 24 | `GET` | `/api/v1/dashboard/by-category` | Statistik distribusi jumlah & persentase kendala per kategori | `admin`, `petugas` |
| 25 | `GET` | `/api/v1/dashboard/trend` | Data tren masuk vs selesai (`period`: `7d`, `30d`, `12m`) | `admin`, `petugas` |
| 26 | `GET` | `/api/v1/dashboard/due-soon` | Daftar kendala aktif yang akan jatuh tempo dalam N jam (`hours=24`) | `admin`, `petugas` |
| 27 | `GET` | `/api/v1/reports/recap` | Rekapitulasi laporan berdasarkan status, kategori, dan rentang tanggal | `admin`, `petugas` |
| 28 | `GET` | `/api/v1/reports/export.csv` | Mengunduh file laporan dalam format CSV (UTF-8 BOM) | `admin`, `petugas` |
| 29 | `GET` | `/api/v1/activities` | Mengambil log aktivitas transaksi terbaru lintas kendala | `admin`, `petugas` |

### 4.3 Daftar Halaman (Screen) & Modal Flutter
| Nama Screen / Komponen | Rute (`GoRouter`) | Fungsi Utama |
| :--- | :--- | :--- |
| `LoginScreen` | `/login` | Form login email & kata sandi + tombol cepat akun demo |
| `MainShell` | `ShellRoute` | Kerangka navigasi responsif (Sidebar + TopBar di Web $\ge 900\text{px}$, BottomNavigationBar di Mobile) |
| `DashboardScreen` | `/dashboard` | Ringkasan KPI, grafik progres donat, distribusi kategori, grafik tren, jadwal jatuh tempo |
| `IssuesListScreen` | `/issues` | Daftar kendala (layout 2-panel master-detail di Web, list + filter chips di Mobile, mode pilih multi-item) |
| `IssueWizardScreen` | `/issues/create` | Form wizard 3 langkah (Pilih Pesanan -> Kategori & Deskripsi -> Prioritas & Petugas) |
| `IssueDetailScreen` / `IssueDetailPane` | `/issues/:id` | Detail kendala, info pesanan, SLA, timeline riwayat & diskusi tim, kolom komentar sticky |
| `ReportsScreen` | `/reports` | Rekapitulasi laporan per status & kategori, filter rentang tanggal, ekspor CSV |
| `SettingsScreen` | `/settings` | Profil akun, ubah kata sandi, pengatur tema (Sistem/Terang/Gelap), daftar petugas, log aktivitas, logout |
| `ManageCategoriesScreen` | `/categories` | CRUD Master Kategori Masalah & SLA (Admin) |
| `NotFoundScreen`, `ForbiddenScreen`, `ServerErrorScreen` | errorBuilder, `/403`, `/500` | Halaman error ramah dengan tombol kembali ke beranda |
| Modal & Bottom Sheet | - | `StatusTransitionModal`, `ReassignModal`, `FilterBottomSheet`, `WhatsAppPreviewSheet` |

### 4.4 Alur Bisnis Langkah demi Langkah

#### 1. Login, Logout, dan Kelola Akun
- **Login:**
  1. **Aksi Pengguna:** Pengguna mengisi email & kata sandi di `LoginScreen` dan menekan tombol *"Masuk ke Dashboard"*.
  2. **Proses Sistem (Frontend):** Validasi lokal field tidak kosong -> `AuthNotifier.login()` memanggil `KendalaRepository.login()` -> `POST /api/v1/auth/login`.
  3. **Proses Sistem (Backend):** `Handler.Login` melakukan `ShouldBindJSON(&LoginRequest)` -> `Service.Login` memanggil `repo.GetUserByEmail(email)` -> `hash.CheckPassword(password, user.PasswordHash)` (bcrypt) -> `tokenMaker.GenerateToken(...)` membuat JWT HS256.
  4. **Query Database:** `SELECT id, nama, email, password_hash, role, created_at FROM users WHERE email = ?`
  5. **Respons & Redirect:** Token disimpan ke `SharedPreferences`, state `authProvider` menjadi `isAuthenticated = true`, `GoRouter` mengarahkan ke halaman utama.
- **Cek Sesi & Logout:**
  - Saat aplikasi dibuka, `AuthNotifier.checkInitialAuth()` membaca token dari `SharedPreferences` dan memanggil `GET /api/v1/auth/me` (`SELECT ... FROM users WHERE id = ?`). Jika gagal/401, `ApiClient.clearAuth()` menghapus token lokal dan mengembalikan ke `/login`.
  - Saat Logout, `AuthNotifier.logout()` menghapus token & data user di `SharedPreferences` dan me-reset `AuthState`.
- **Ubah Kata Sandi:**
  1. Pengguna membuka dialog *"Ubah Kata Sandi"* di `SettingsScreen`, mengisi password lama, baru ($\ge 8$ karakter), dan konfirmasi.
  2. Frontend mengirim `PUT /api/v1/auth/password`.
  3. Backend memvalidasi panjang $\ge 8$, memastikan password baru $\neq$ password lama, memverifikasi password lama dengan `bcrypt`, lalu melakukan `hash.HashPassword` dan `UPDATE users SET password_hash = ? WHERE id = ?`.

#### 2. CRUD Data Kendala Pesanan
- **Create (Lapor Kendala):**
  1. Pengguna melalui 3 langkah di `IssueWizardScreen`: pilih `order`, pilih `category` + isi `judul` & `deskripsi`, pilih `prioritas` + opsional `assigned_to`.
  2. Frontend mengirim `POST /api/v1/issues`.
  3. Backend (`Service.CreateIssue`) memverifikasi eksistensi `order` dan `category` aktif, menghitung `tenggat_at = UTC_NOW + category.TenggatJam`, membuka transaksi DB (`BeginTx`), mengunci & menghasilkan kode berurutan `KDL-YYYYMM-XXXX` via `SELECT kode_kendala ... FOR UPDATE`, menyimpan ke `order_issues` dengan status awal `baru`, serta mencatat entri awal ke `issue_transactions`, lalu `tx.Commit()`.
- **Read (Daftar & Detail):**
  - Daftar (`GET /api/v1/issues`): Mendukung filter `search`, `status`, `prioritas`, `category_id`, `assigned_to` (termasuk `"me"`), `from`, `to`, `is_archived`, `is_overdue`, `ids`, serta paginasi `page` & `limit`. Query melakukan `JOIN` ke `orders`, `problem_categories`, dan `users`, serta menghitung kolom virtual `is_overdue`.
  - Detail (`GET /api/v1/issues/:id`): Mengambil 1 baris detail lengkap berdasarkan ID.
- **Update (`PUT /api/v1/issues/:id`):**
  - Memeriksa hak akses (Admin atau Petugas tertugas) dan memastikan status bukan `selesai`/`ditolak`, lalu menjalankan `UPDATE order_issues SET judul = ?, deskripsi = ?, prioritas = ?, assigned_to = ?, tenggat_at = COALESCE(?, tenggat_at), updated_at = NOW() WHERE id = ?`.
- **Archive & Delete (`PATCH /api/v1/issues/:id/archive` & `DELETE /api/v1/issues/:id`):**
  - Khusus `admin`. Arsip mengubah `is_archived` (0/1). Hapus permanen (`DELETE FROM order_issues WHERE id = ?`) hanya diizinkan jika kendala masih berstatus `baru`.

#### 3. Transaksi Penanganan Kendala (State Machine, Komentar & Reassign)
- **Transisi Status (`POST /api/v1/issues/:id/transitions`):**
  1. Petugas pemilik kendala atau Admin membuka `StatusTransitionModal`, memilih status tujuan yang valid, mengisi `catatan_tindakan`, dan jika memilih `selesai` wajib mengisi `catatan_penyelesaian`.
  2. Backend membuka transaksi database (`BeginTx`) dan mengunci baris kendala dengan `SELECT ... FROM order_issues WHERE id = ? FOR UPDATE`.
  3. Sistem memvalidasi hak akses (Admin atau `assigned_to == userID`) dan memvalidasi aturan transisi state machine di `domain.ValidateStatusTransition`:
     - `baru` $\rightarrow$ `sedang_diproses` atau `ditolak`
     - `sedang_diproses` $\rightarrow$ `menunggu_informasi`, `selesai`, atau `ditolak`
     - `menunggu_informasi` $\rightarrow$ `sedang_diproses`
     - `selesai` / `ditolak` $\rightarrow$ status akhir (tidak dapat diubah lagi)
     - Jika ke `selesai`: `catatan_penyelesaian` wajib diisi dan `resolved_at` diisi waktu UTC saat ini.
  4. Dalam transaksi yang sama, backend menjalankan `UPDATE order_issues` dan `INSERT INTO issue_transactions`, lalu `tx.Commit()`.
- **Komentar & Pengalihan Petugas (Reassign):**
  - `POST /api/v1/issues/:id/comments`: Menyimpan komentar ke `issue_comments` dengan `tipe = 'komentar'`.
  - `PATCH /api/v1/issues/:id/assign` (khusus Admin): Dalam satu transaksi DB (`FOR UPDATE`), memvalidasi kendala belum selesai/ditolak dan target user memiliki role `petugas`, memperbarui `assigned_to`, serta menyisipkan catatan sistem ke `issue_comments` (`tipe = 'sistem'`, format: `"Dipindahkan dari X ke Y..."`).

#### 4. Pengolahan Data & Rekapitulasi (`/reports/recap`)
1. Pengguna memilih rentang tanggal (atau preset: Semua, Hari Ini, 7 Hari, Bulan Ini) di `ReportsScreen`.
2. Frontend mengirim `GET /api/v1/reports/recap?from=YYYY-MM-DD&to=YYYY-MM-DD`.
3. Backend (`GetIssuesForReport`) mengambil seluruh kendala tidak terarsip pada rentang `created_at` tersebut, lalu `Service.GetReportRecap` mengagregasi di memori:
   - Total seluruh kendala.
   - Breakdown jumlah per status (`baru`, `sedang_diproses`, `menunggu_informasi`, `selesai`, `ditolak`).
   - Breakdown per kategori masalah (total dan rincian status per kategori) serta menentukan `kategori_paling_sering`.

#### 5. Fitur Tambahan
- **Dashboard Analitik (`DashboardScreen`):** Mengonsumsi 4 endpoint paralel (`/dashboard/summary`, `/dashboard/by-category`, `/dashboard/trend?period=7d|30d|12m`, `/dashboard/due-soon?hours=24`) untuk menampilkan rasio penyelesaian, rata-rata jam penanganan (`TIMESTAMPDIFF(SECOND, created_at, resolved_at)`), grafik donat kategori, grafik garis tren masuk vs selesai, dan daftar kendala mendesak.
- **Ekspor CSV (`GET /api/v1/reports/export.csv`):** Menghasilkan file CSV dengan UTF-8 BOM (`0xEF, 0xBB, 0xBF`) berisi 14 kolom laporan kendala; pada Flutter Web langsung memicu unduhan file `laporan_kendala.csv` melalui `downloadCsvWeb`.
- **Share ke WhatsApp (`GET /api/v1/share/issues` + `WhatsAppPreviewSheet`):** Backend mengurutkan kendala (terlambat dulu, lalu prioritas `kritis > tinggi > sedang > rendah`, lalu tenggat terdekat, maksimal 20 item) menjadi teks terformat WhatsApp (`*bold*`, WIB UTC+7), dengan opsi menyembunyikan nama pelanggan (`include_customer=false`). Frontend menyediakan pratinjau, salin teks, atau buka langsung via `https://wa.me/?text=...`.
- **Kelola Kategori (`ManageCategoriesScreen`):** CRUD kategori masalah khusus Admin dengan proteksi penghapusan jika kategori sudah direferensikan oleh `order_issues`.

---

## 5. Potongan Kode Program Utama

### 5.1 Fitur Login & Autentikasi

**Backend — `backend/internal/service/service.go`**
```go
func (s *Service) Login(req domain.LoginRequest) (*domain.LoginResponse, error) {
	user, err := s.repo.GetUserByEmail(req.Email)
	if err != nil {
		return nil, errors.New("email atau kata sandi tidak sesuai")
	}

	if !hash.CheckPassword(req.Password, user.PasswordHash) {
		return nil, errors.New("email atau kata sandi tidak sesuai")
	}

	token, err := s.tokenMaker.GenerateToken(user.ID, user.Email, user.Nama, user.Role, s.jwtExpiry)
	if err != nil {
		return nil, fmt.Errorf("gagal membuat token autentikasi: %w", err)
	}

	return &domain.LoginResponse{
		Token: token,
		User:  *user,
	}, nil
}
```

**Frontend — `mobile/lib/data/repositories/kendala_repository.dart` & `mobile/lib/core/network/api_client.dart`**
```dart
// kendala_repository.dart
Future<Map<String, dynamic>> login(String email, String password) async {
  final response = await apiClient.dio.post(
    '/auth/login',
    data: {'email': email, 'password': password},
  );
  final data = response.data['data'] as Map<String, dynamic>;
  final token = data['token'] as String;
  await ApiClient.saveToken(token);
  final user = User.fromJson(data['user'] as Map<String, dynamic>);
  return {'token': token, 'user': user};
}

// api_client.dart (Interceptor)
onRequest: (options, handler) async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString(tokenKey);
  if (token != null && token.isNotEmpty) {
    options.headers['Authorization'] = 'Bearer $token';
  }
  return handler.next(options);
},
```

### 5.2 Fitur Pembuatan Kendala Pesanan (Create Issue)

**Backend — `backend/internal/service/service.go`**
```go
func (s *Service) CreateIssue(req domain.CreateIssueRequest, creatorID uint64) (*domain.OrderIssue, error) {
	if _, err := s.repo.GetOrderByID(req.OrderID); err != nil {
		return nil, errors.New("pesanan simulasi tidak ditemukan")
	}

	category, err := s.repo.GetCategoryByID(req.CategoryID)
	if err != nil {
		return nil, errors.New("kategori masalah tidak ditemukan")
	}
	if !category.Aktif {
		return nil, errors.New("kategori masalah sedang nonaktif dan tidak dapat digunakan")
	}

	now := time.Now().UTC()
	tenggatAt := now.Add(time.Duration(category.TenggatJam) * time.Hour)
	if req.TenggatAt != nil && !req.TenggatAt.IsZero() {
		tenggatAt = req.TenggatAt.UTC()
	}

	tx, err := s.repo.BeginTx()
	if err != nil {
		return nil, fmt.Errorf("gagal memulai transaksi database: %w", err)
	}
	defer tx.Rollback()

	kodeKendala, err := s.repo.GenerateNextIssueCode(tx)
	if err != nil {
		return nil, fmt.Errorf("gagal membuat kode kendala: %w", err)
	}

	issue := &domain.OrderIssue{
		KodeKendala: kodeKendala,
		OrderID:     req.OrderID,
		CategoryID:  req.CategoryID,
		Judul:       req.Judul,
		Deskripsi:   req.Deskripsi,
		Prioritas:   req.Prioritas,
		Status:      domain.StatusBaru,
		TenggatAt:   tenggatAt,
		AssignedTo:  req.AssignedTo,
		CreatedBy:   creatorID,
	}

	issueID, err := s.repo.CreateIssue(tx, issue)
	if err != nil {
		return nil, fmt.Errorf("gagal menyimpan data kendala: %w", err)
	}

	if err = s.repo.RecordTransaction(tx, issueID, "", domain.StatusBaru, "Kendala dilaporkan ke sistem KendalaKu", creatorID); err != nil {
		return nil, fmt.Errorf("gagal mencatat riwayat kendala: %w", err)
	}

	if err := tx.Commit(); err != nil {
		return nil, fmt.Errorf("gagal commit transaksi database: %w", err)
	}

	return s.repo.GetIssueByID(issueID)
}
```

**Frontend — `mobile/lib/views/issues/issue_wizard_screen.dart`**
```dart
void _submitIssue() async {
  if (_selectedOrder == null || _selectedCategory == null) return;
  if (_judulController.text.trim().isEmpty || _deskripsiController.text.trim().isEmpty) return;

  setState(() => _isSaving = true);
  try {
    final repo = ref.read(repositoryProvider);
    final newIssue = await repo.createIssue(
      orderId: _selectedOrder!.id,
      categoryId: _selectedCategory!.id,
      judul: _judulController.text.trim(),
      deskripsi: _deskripsiController.text.trim(),
      prioritas: _selectedPrioritas,
      assignedTo: _selectedPetugas?.id,
    );
    ref.invalidate(issuesListProvider);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kendala ${newIssue.kodeKendala} berhasil dilaporkan!'),
          backgroundColor: AppColors.statusResolved,
        ),
      );
      context.go('/issues');
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorMapper.getMessage(e)), backgroundColor: AppColors.statusRejected),
      );
    }
  } finally {
    if (mounted) setState(() => _isSaving = false);
  }
}
```

### 5.3 Fitur Transaksi Penanganan Kendala (State Machine & Update Status)

**Backend — `backend/internal/domain/models.go` & `backend/internal/service/service.go`**
```go
// models.go — Validasi State Machine
func ValidateStatusTransition(statusLama, statusBaru, catatanPenyelesaian string) error {
	if statusLama == statusBaru {
		return errors.New("status baru sama dengan status saat ini")
	}
	if statusLama == StatusSelesai || statusLama == StatusDitolak {
		return errors.New("kendala telah berada pada status akhir (selesai/ditolak) dan tidak dapat diubah lagi")
	}

	valid := false
	switch statusLama {
	case StatusBaru:
		valid = statusBaru == StatusSedangDiproses || statusBaru == StatusDitolak
	case StatusSedangDiproses:
		valid = statusBaru == StatusMenungguInformasi || statusBaru == StatusSelesai || statusBaru == StatusDitolak
	case StatusMenungguInformasi:
		valid = statusBaru == StatusSedangDiproses
	default:
		return errors.New("status awal kendala tidak dikenali")
	}

	if !valid {
		return errors.New("transisi status dari '" + statusLama + "' ke '" + statusBaru + "' tidak diizinkan")
	}
	if statusBaru == StatusSelesai && catatanPenyelesaian == "" {
		return errors.New("catatan penyelesaian wajib diisi jika status diubah menjadi selesai")
	}
	return nil
}
```

**Frontend — `mobile/lib/views/widgets/status_transition_modal.dart`**
```dart
static List<String> getValidNextStatuses(String currentStatus) {
  switch (currentStatus.toLowerCase()) {
    case 'baru':
      return ['sedang_diproses', 'ditolak'];
    case 'sedang_diproses':
      return ['menunggu_informasi', 'selesai', 'ditolak'];
    case 'menunggu_informasi':
      return ['sedang_diproses'];
    case 'selesai':
    case 'ditolak':
    default:
      return [];
  }
}
```

### 5.4 Fitur Pengolahan Data & Rekapitulasi Laporan

**Backend — `backend/internal/service/service.go`**
```go
func (s *Service) GetReportRecap(from, to string) (*domain.ReportRecapResponse, error) {
	issues, err := s.repo.GetIssuesForReport(from, to)
	if err != nil {
		return nil, fmt.Errorf("gagal mengambil data laporan: %w", err)
	}

	var rekapStatus domain.StatusBreakdown
	categoryMap := make(map[uint64]*domain.CategoryRecapItem)

	for _, it := range issues {
		switch it.Status {
		case domain.StatusBaru:
			rekapStatus.Baru++
		case domain.StatusSedangDiproses:
			rekapStatus.SedangDiproses++
		case domain.StatusMenungguInformasi:
			rekapStatus.MenungguInformasi++
		case domain.StatusSelesai:
			rekapStatus.Selesai++
		case domain.StatusDitolak:
			rekapStatus.Ditolak++
		}
		// Agregasi per kategori ...
	}

	perKategori := make([]domain.CategoryRecapItem, 0)
	var topCategory *string
	maxCount := -1
	for _, item := range categoryMap {
		perKategori = append(perKategori, *item)
		if item.Total > maxCount {
			maxCount = item.Total
			catName := item.Nama
			topCategory = &catName
		}
	}

	return &domain.ReportRecapResponse{
		TotalKendala:         len(issues),
		KategoriPalingSering: topCategory,
		RekapStatus:          rekapStatus,
		PerKategori:          perKategori,
	}, nil
}
```

**Frontend — `mobile/lib/data/repositories/kendala_repository.dart`**
```dart
Future<ReportRecap> getReportRecap({String? from, String? to}) async {
  final q = <String, dynamic>{};
  if (from != null && from.isNotEmpty) q['from'] = from;
  if (to != null && to.isNotEmpty) q['to'] = to;
  final response = await apiClient.dio.get('/reports/recap', queryParameters: q);
  final data = response.data['data'] as Map<String, dynamic>;
  return ReportRecap.fromJson(data);
}
```

---

## 6. Aturan Validasi & Respons Sistem (Untuk Pengujian Black Box)

### 6.1 Daftar Aturan Validasi Input

| Fitur / Entitas | Field | Aturan Validasi Backend (`dto.go`, `service.go`, `response.go`) | Aturan Validasi Frontend (Flutter) |
| :--- | :--- | :--- | :--- |
| **Login** | `email` | Wajib diisi, format email valid (`required,email`) | Tidak boleh kosong (`Email dan kata sandi wajib diisi`) |
| **Login** | `password` | Wajib diisi, minimal 6 karakter (`required,min=6`) | Tidak boleh kosong |
| **Ubah Password** | `password_lama` | Wajib diisi (`required`), harus cocok dengan hash bcrypt di DB | Wajib diisi |
| **Ubah Password** | `password_baru` | Wajib diisi, minimal 8 karakter (`min=8`), tidak boleh sama dengan `password_lama` | Minimal 8 karakter, harus berbeda dari password lama, dan cocok dengan konfirmasi |
| **Kategori** | `nama` | Wajib diisi, maksimal 100 karakter (`required,max=100`) | Wajib diisi |
| **Kategori** | `warna_hex`, `ikon` | Wajib diisi (`max=7` untuk warna, `max=50` untuk ikon) | Dipilih dari palet warna & ikon yang tersedia (default `#4F46E5`) |
| **Kategori** | `tenggat_jam` | Wajib diisi, bilangan bulat $\ge 1$ (`required,min=1`) | Wajib angka bulat positif ($> 0$) |
| **Hapus Kategori** | `id` | Ditolak jika kategori masih digunakan pada `order_issues` | Konfirmasi hapus; menampilkan pesan error server jika ditolak |
| **Buat/Ubah Kendala** | `order_id`, `category_id` | Wajib diisi (`required`), pesanan & kategori harus ada dan kategori harus `aktif = true` | Step 1 wajib memilih pesanan; Step 2 wajib memilih kategori |
| **Buat/Ubah Kendala** | `judul` | Wajib diisi, maksimal 200 karakter (`required,max=200`) | Tidak boleh kosong |
| **Buat/Ubah Kendala** | `deskripsi` | Wajib diisi (`required`) | Tidak boleh kosong |
| **Buat/Ubah Kendala** | `prioritas` | Wajib diisi, salah satu dari: `rendah`, `sedang`, `tinggi`, `kritis` | Dipilih melalui opsi prioritas |
| **Hapus Kendala** | `id` | Hanya `admin` dan hanya jika `status == 'baru'` | Aksi dibatasi sesuai role |
| **Transisi Status** | `status_baru` | Wajib salah satu dari `sedang_diproses`, `menunggu_informasi`, `selesai`, `ditolak` + sesuai state machine | Hanya opsi status tujuan yang valid yang ditampilkan pada modal |
| **Transisi Status** | `catatan_tindakan` | Wajib diisi (`required`) | Wajib diisi pada `TextFormField` |
| **Transisi Status** | `catatan_penyelesaian` | Wajib diisi jika `status_baru == 'selesai'` | Muncul dan wajib diisi hanya ketika status `selesai` dipilih |
| **Komentar** | `isi` | Wajib diisi setelah trim spasi, panjang 1–1000 karakter (`min=1,max=1000`) | `maxLength: 1000`, tombol kirim aktif saat teks tidak kosong |
| **Reassign** | `assigned_to` | Wajib diisi, target user harus ada & memiliki role `petugas`, kendala belum `selesai`/`ditolak` | Wajib memilih petugas tujuan sebelum submit |
| **Tren Dashboard** | `period` | Hanya menerima `7d` (default), `30d`, atau `12m` | Pilihan segmented button `7 Hari`, `30 Hari`, `12 Bln` |

### 6.2 Skenario Pengujian Black Box (Respons Sukses & Pesan Error)

| No | Fitur | Skenario Uji | HTTP Status & Respons Backend / UI |
| :--- | :--- | :--- | :--- |
| 1 | **Login** | **Positif:** Email dan kata sandi valid (`admin@kendalaku.com` / `password123`) | `200 OK` — `{"success": true, "data": {"token": "<jwt>", "user": {...}}, "error": null}` -> Masuk ke aplikasi |
| 2 | **Login** | **Negatif:** Kata sandi salah | `401 Unauthorized` — `{"success": false, "error": {"code": "UNAUTHORIZED", "message": "email atau kata sandi tidak sesuai"}}` |
| 3 | **Login** | **Negatif:** Format email tidak valid | `400 Bad Request` — `message: "Format email tidak valid"` |
| 4 | **Ubah Password** | **Positif:** Password lama benar, password baru $\ge 8$ karakter & berbeda | `200 OK` — `message: "Kata sandi berhasil diperbarui"` |
| 5 | **Ubah Password** | **Negatif:** Password baru $< 8$ karakter atau sama dengan password lama | `422 Unprocessable Entity` — `"Kata sandi baru minimal 8 karakter"` / `"kata sandi baru tidak boleh sama dengan kata sandi lama"` |
| 6 | **Buat Kendala** | **Positif:** Pesanan valid, kategori aktif, judul/deskripsi terisi | `201 Created` — Data kendala dengan `kode_kendala` otomatis (`KDL-YYYYMM-XXXX`), `status: "baru"` |
| 7 | **Buat Kendala** | **Negatif:** Kategori yang dipilih berstatus nonaktif | `422 Unprocessable Entity` — `code: "CREATE_ISSUE_FAILED"`, `message: "kategori masalah sedang nonaktif dan tidak dapat digunakan"` |
| 8 | **Update / Hapus Kendala** | **Negatif:** Petugas mencoba mengubah kendala milik petugas lain | `403 Forbidden` — `message: "Anda tidak memiliki hak akses untuk mengubah atau memproses kendala ini"` (UI: `"Kamu tidak punya akses untuk aksi ini"`) |
| 9 | **Hapus Kendala** | **Negatif:** Admin mencoba menghapus permanen kendala berstatus `sedang_diproses` atau `selesai` | `422 Unprocessable Entity` — `message: "hanya kendala dengan status 'baru' yang boleh dihapus permanen. Kendala berstatus lain hanya boleh diarsipkan."` |
| 10 | **Transisi Status** | **Positif:** Transisi `sedang_diproses` -> `selesai` dengan `catatan_tindakan` & `catatan_penyelesaian` | `200 OK` — Status menjadi `selesai`, `resolved_at` terisi, riwayat tercatat di `issue_transactions` |
| 11 | **Transisi Status** | **Negatif:** Transisi ilegal (mis. `baru` langsung ke `selesai`) atau `selesai` tanpa catatan penyelesaian | `422 Unprocessable Entity` — `code: "INVALID_STATUS_TRANSITION"`, pesan: `"transisi status dari 'baru' ke 'selesai' tidak diizinkan"` / `"catatan penyelesaian wajib diisi jika status diubah menjadi selesai"` |
| 12 | **Reassign Petugas** | **Negatif:** Admin mengalihkan kendala yang sudah `selesai` atau menugaskan ke akun `admin` | `422 Unprocessable Entity` — `code: "REASSIGN_FAILED"`, pesan: `"kendala telah berstatus selesai atau ditolak..."` / `"kendala hanya dapat dialihkan ke pengguna dengan role petugas"` |
| 13 | **Kelola Kategori** | **Negatif:** Admin menghapus kategori yang sudah dipakai oleh kendala | `422 Unprocessable Entity` — `code: "DELETE_CATEGORY_RESTRICTED"`, pesan: `"kategori tidak boleh dihapus karena telah digunakan pada N kendala pesanan, silakan nonaktifkan saja"` |
| 14 | **Penanganan Error Jaringan (Frontend)** | **Negatif:** Server mati / timeout / koneksi terputus / 500 | `ErrorMapper` menampilkan pesan ramah tanpa nama kelas exception: `"Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi."` atau `"Terjadi gangguan di server. Coba beberapa saat lagi."` |
