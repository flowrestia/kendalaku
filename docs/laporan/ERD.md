# Entity Relationship Diagram (ERD) & Kamus Data KendalaKu

Skema basis data **KendalaKu** menggunakan MySQL / MariaDB dengan engine `InnoDB` dan charset `utf8mb4_unicode_ci`, dibangun melalui 3 file migrasi SQL (`000001_init_schema`, `000002_issue_comments`, `000003_users_aktif`).

---

## 1. Diagram ERD (Mermaid)

```mermaid
erDiagram
    users ||--o{ order_issues : "created_by (membuat)"
    users ||--o{ order_issues : "assigned_to (ditugaskan)"
    users ||--o{ issue_transactions : "oleh_user_id (mengubah status)"
    users ||--o{ issue_comments : "user_id (berkomentar)"
    orders ||--o{ order_issues : "order_id (memiliki kendala)"
    problem_categories ||--o{ order_issues : "category_id (mengkategorikan)"
    order_issues ||--o{ issue_transactions : "issue_id (riwayat status)"
    order_issues ||--o{ issue_comments : "issue_id (komentar & log)"
    order_issues ||--o{ issue_attachments : "issue_id (lampiran)"

    users {
        bigint_unsigned id PK
        varchar_100 nama
        varchar_191 email UK
        varchar_255 password_hash
        enum role "admin | petugas"
        tinyint_1 aktif "default 1"
        datetime created_at
    }

    problem_categories {
        bigint_unsigned id PK
        varchar_100 nama
        varchar_7 warna_hex "default #4F46E5"
        varchar_50 ikon
        int tenggat_jam "default 24"
        tinyint_1 aktif "default 1"
        datetime created_at
        datetime updated_at
    }

    orders {
        bigint_unsigned id PK
        varchar_50 kode_pesanan UK
        varchar_150 nama_pelanggan
        text produk
        int jumlah "default 1"
        datetime created_at
    }

    order_issues {
        bigint_unsigned id PK
        varchar_30 kode_kendala UK
        bigint_unsigned order_id FK
        bigint_unsigned category_id FK
        varchar_200 judul
        text deskripsi
        enum prioritas "rendah | sedang | tinggi | kritis"
        enum status "baru | sedang_diproses | menunggu_informasi | selesai | ditolak"
        datetime tenggat_at
        bigint_unsigned assigned_to FK "nullable"
        text catatan_penyelesaian "nullable"
        tinyint_1 is_archived "default 0"
        bigint_unsigned created_by FK
        datetime created_at
        datetime updated_at
        datetime resolved_at "nullable"
    }

    issue_transactions {
        bigint_unsigned id PK
        bigint_unsigned issue_id FK
        varchar_30 status_sebelumnya
        varchar_30 status_baru
        text catatan_tindakan
        bigint_unsigned oleh_user_id FK
        datetime created_at
    }

    issue_comments {
        bigint_unsigned id PK
        bigint_unsigned issue_id FK
        bigint_unsigned user_id FK
        enum tipe "komentar | sistem"
        text isi
        datetime created_at
    }

    issue_attachments {
        bigint_unsigned id PK
        bigint_unsigned issue_id FK
        varchar_255 nama_file
        varchar_500 path
        datetime created_at
    }
```

---

## 2. Kamus Data Per Tabel

### 2.1 `users`
Menyimpan akun pengguna sistem (`admin` dan `petugas`).

| Kolom | Tipe Data | Constraint / Default | Keterangan |
|---|---|---|---|
| `id` | `BIGINT UNSIGNED` | `PRIMARY KEY AUTO_INCREMENT` | ID unik pengguna |
| `nama` | `VARCHAR(100)` | `NOT NULL` | Nama lengkap pengguna |
| `email` | `VARCHAR(191)` | `NOT NULL UNIQUE` | Email login unik |
| `password_hash` | `VARCHAR(255)` | `NOT NULL` | Hash bcrypt kata sandi |
| `role` | `ENUM('admin','petugas')` | `NOT NULL DEFAULT 'petugas'` | Peran hak akses |
| `aktif` | `TINYINT(1)` | `NOT NULL DEFAULT 1` | Status aktif (`1`) atau nonaktif (`0`) — migrasi `000003` |
| `created_at` | `DATETIME` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Waktu akun dibuat (UTC) |

### 2.2 `problem_categories`
Menyimpan master kategori kendala beserta warna, ikon, dan SLA default (`tenggat_jam`).

| Kolom | Tipe Data | Constraint / Default | Keterangan |
|---|---|---|---|
| `id` | `BIGINT UNSIGNED` | `PRIMARY KEY AUTO_INCREMENT` | ID unik kategori |
| `nama` | `VARCHAR(100)` | `NOT NULL` | Nama kategori kendala |
| `warna_hex` | `VARCHAR(7)` | `NOT NULL DEFAULT '#4F46E5'` | Kode warna hex kategori |
| `ikon` | `VARCHAR(50)` | `NOT NULL DEFAULT 'warning_amber_rounded'` | Nama ikon Material |
| `tenggat_jam` | `INT` | `NOT NULL DEFAULT 24` | SLA penyelesaian dalam jam |
| `aktif` | `TINYINT(1)` | `NOT NULL DEFAULT 1` | Status aktif kategori |
| `created_at` | `DATETIME` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Waktu dibuat |
| `updated_at` | `DATETIME` | `NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | Waktu diubah |

### 2.3 `orders`
Menyimpan data pesanan simulasi yang menjadi referensi pelaporan kendala.

| Kolom | Tipe Data | Constraint / Default | Keterangan |
|---|---|---|---|
| `id` | `BIGINT UNSIGNED` | `PRIMARY KEY AUTO_INCREMENT` | ID unik pesanan |
| `kode_pesanan` | `VARCHAR(50)` | `NOT NULL UNIQUE` | Nomor pesanan (mis. `ORD-2026-0001`) |
| `nama_pelanggan` | `VARCHAR(150)` | `NOT NULL` | Nama pelanggan |
| `produk` | `TEXT` | `NOT NULL` | Daftar/nama produk |
| `jumlah` | `INT` | `NOT NULL DEFAULT 1` | Jumlah unit pesanan |
| `created_at` | `DATETIME` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Waktu pesanan dibuat |

### 2.4 `order_issues`
Tabel inti yang menyimpan laporan kendala pesanan, status terkini, prioritas, SLA, dan penugasan.

| Kolom | Tipe Data | Constraint / Default | Keterangan |
|---|---|---|---|
| `id` | `BIGINT UNSIGNED` | `PRIMARY KEY AUTO_INCREMENT` | ID unik kendala |
| `kode_kendala` | `VARCHAR(30)` | `NOT NULL UNIQUE` | Kode unik (`KDL-YYYYMM-XXXX`) |
| `order_id` | `BIGINT UNSIGNED` | `NOT NULL`, FK -> `orders(id) ON DELETE RESTRICT` | Referensi pesanan |
| `category_id` | `BIGINT UNSIGNED` | `NOT NULL`, FK -> `problem_categories(id) ON DELETE RESTRICT` | Referensi kategori |
| `judul` | `VARCHAR(200)` | `NOT NULL` | Judul ringkas kendala |
| `deskripsi` | `TEXT` | `NOT NULL` | Uraian detail kendala |
| `prioritas` | `ENUM('rendah','sedang','tinggi','kritis')` | `NOT NULL DEFAULT 'sedang'` | Tingkat keparahan |
| `status` | `ENUM('baru','sedang_diproses','menunggu_informasi','selesai','ditolak')` | `NOT NULL DEFAULT 'baru'` | Status penanganan saat ini |
| `tenggat_at` | `DATETIME` | `NOT NULL` | Batas waktu SLA (UTC) |
| `assigned_to` | `BIGINT UNSIGNED` | `NULL`, FK -> `users(id) ON DELETE RESTRICT` | Petugas yang ditugaskan |
| `catatan_penyelesaian` | `TEXT` | `NULL` | Catatan akhir saat `selesai` / `ditolak` |
| `is_archived` | `TINYINT(1)` | `NOT NULL DEFAULT 0` | Flag arsip (`1` = diarsipkan) |
| `created_by` | `BIGINT UNSIGNED` | `NOT NULL`, FK -> `users(id) ON DELETE RESTRICT` | User pelapor kendala |
| `created_at` | `DATETIME` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Waktu laporan dibuat |
| `updated_at` | `DATETIME` | `NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | Waktu pembaruan terakhir |
| `resolved_at` | `DATETIME` | `NULL` | Waktu kendala selesai ditangani |

*Indeks*: `idx_order_issues_status`, `idx_order_issues_category`, `idx_order_issues_assigned`, `idx_order_issues_tenggat`, `idx_order_issues_created`.

### 2.5 `issue_transactions`
Audit trail perubahan status kendala (timeline penanganan).

| Kolom | Tipe Data | Constraint / Default | Keterangan |
|---|---|---|---|
| `id` | `BIGINT UNSIGNED` | `PRIMARY KEY AUTO_INCREMENT` | ID transaksi |
| `issue_id` | `BIGINT UNSIGNED` | `NOT NULL`, FK -> `order_issues(id) ON DELETE CASCADE` | Kendala terkait |
| `status_sebelumnya` | `VARCHAR(30)` | `NOT NULL` | Status sebelum transisi (`''` saat awal dibuat) |
| `status_baru` | `VARCHAR(30)` | `NOT NULL` | Status tujuan transisi |
| `catatan_tindakan` | `TEXT` | `NOT NULL` | Catatan tindakan petugas/admin |
| `oleh_user_id` | `BIGINT UNSIGNED` | `NOT NULL`, FK -> `users(id) ON DELETE RESTRICT` | Pelaku perubahan status |
| `created_at` | `DATETIME` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Waktu transisi |

*Indeks*: `idx_issue_transactions_issue`.

### 2.6 `issue_comments`
Menyimpan komentar diskusi tim dan log sistem (seperti pengalihan petugas).

| Kolom | Tipe Data | Constraint / Default | Keterangan |
|---|---|---|---|
| `id` | `BIGINT UNSIGNED` | `PRIMARY KEY AUTO_INCREMENT` | ID komentar |
| `issue_id` | `BIGINT UNSIGNED` | `NOT NULL`, FK -> `order_issues(id) ON DELETE CASCADE` | Kendala terkait |
| `user_id` | `BIGINT UNSIGNED` | `NOT NULL`, FK -> `users(id) ON DELETE RESTRICT` | Pengirim komentar / pemicu sistem |
| `tipe` | `ENUM('komentar','sistem')` | `NOT NULL DEFAULT 'komentar'` | Jenis entri diskusi |
| `isi` | `TEXT` | `NOT NULL` | Isi pesan (maks 1000 karakter via API) |
| `created_at` | `DATETIME` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Waktu kirim |

*Indeks*: `idx_issue_comments_issue`.

### 2.7 `issue_attachments`
Menyimpan metadata lampiran kendala (tersedia pada skema database untuk pengembangan lampiran).

| Kolom | Tipe Data | Constraint / Default | Keterangan |
|---|---|---|---|
| `id` | `BIGINT UNSIGNED` | `PRIMARY KEY AUTO_INCREMENT` | ID lampiran |
| `issue_id` | `BIGINT UNSIGNED` | `NOT NULL`, FK -> `order_issues(id) ON DELETE CASCADE` | Kendala terkait |
| `nama_file` | `VARCHAR(255)` | `NOT NULL` | Nama berkas asli |
| `path` | `VARCHAR(500)` | `NOT NULL` | Lokasi penyimpanan berkas |
| `created_at` | `DATETIME` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Waktu unggah |
