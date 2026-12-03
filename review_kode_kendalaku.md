# Code Review & Audit Menyeluruh — Proyek KendalaKu

**Cakupan Audit:** Backend Go (`backend/`), Frontend Flutter (`mobile/`), Konfigurasi Docker (`docker-compose.yml`), dan Migrasi SQL (`backend/migrations/`).  
**Metode:** Verifikasi langsung terhadap kode sumber dan eksekusi test suite (`go test ./...` & `flutter test`).

---

## 1. Ringkasan Fitur yang Sudah Selesai & Berjalan Baik

Modul dan fitur berikut telah terimplementasi penuh di Backend maupun Frontend serta saling terhubung:

1. **Autentikasi & Manajemen Sesi (`admin` & `petugas`)**
   - Login JWT HS256 (`POST /api/v1/auth/login`), verifikasi password `bcrypt`, cek profil aktif (`GET /api/v1/auth/me`), ubah kata sandi (`PUT /api/v1/auth/password`), serta logout otomatis saat menerima `401 Unauthorized` melalui Dio `InterceptorsWrapper` (`mobile/lib/core/network/api_client.dart`).
   - Proteksi rute berbasis autentikasi di `GoRouter` (`mobile/lib/core/router/app_router.dart`) dan proteksi role di middleware `RequireRole` (`backend/internal/middleware/auth.go`).
2. **Pelaporan & Daftar Kendala Pesanan**
   - Wizard pelaporan kendala 3 langkah (`IssueWizardScreen` -> `POST /api/v1/issues`) lengkap dengan pembuatan kode atomik `KDL-YYYYMM-XXXX` (`SELECT ... FOR UPDATE`) dan perhitungan tenggat SLA otomatis.
   - Daftar kendala (`IssuesListScreen` -> `GET /api/v1/issues`) dengan pencarian, quick filter chips (*Semua, Terlambat, Prioritas Tinggi/Kritis, Milik Saya*), filter lanjutan (`FilterBottomSheet`), dan tampilan 2-panel *Master-Detail* di layar lebar ($\ge 900\text{px}$).
3. **Alur Penanganan Kendala (State Machine, Komentar, & Reassign)**
   - Transisi status tervalidasi (`StatusTransitionModal` -> `POST /api/v1/issues/:id/transitions`) dengan transaksi database (`SELECT ... FOR UPDATE`), pencatatan riwayat di `issue_transactions`, dan aturan wajib catatan penyelesaian saat status `selesai`.
   - Diskusi tim & komentar sistem (`IssueDetailScreen` -> `GET/POST /api/v1/issues/:id/comments`) serta pengalihan petugas khusus Admin (`ReassignModal` -> `PATCH /api/v1/issues/:id/assign`).
4. **Dashboard Analitik & Rekapitulasi Laporan**
   - Dashboard (`DashboardScreen`) terhubung ke `/dashboard/summary`, `/dashboard/by-category`, `/dashboard/trend`, dan `/dashboard/due-soon`.
   - Rekapitulasi laporan (`ReportsScreen` -> `/reports/recap`) berdasarkan status, kategori, dan rentang tanggal.
5. **Integrasi Share WhatsApp & Pengaturan Aplikasi**
   - Generator teks WhatsApp terformat (`GET /api/v1/share/issues` + `WhatsAppPreviewSheet`) untuk satu kendala maupun multi-pilih (*selection mode*).
   - Pengaturan tema (Sistem/Terang/Gelap), daftar petugas (`GET /api/v1/users`), log aktivitas (`GET /api/v1/activities`), serta CRUD Master Kategori khusus Admin (`ManageCategoriesScreen`).
6. **Penanganan Error Ramah & Desain Responsif**
   - `ErrorMapper` dan `ErrorView` di Flutter memastikan error teknis/exception tidak bocor ke UI; null-safe list parsing di backend (`make(..., 0)`) dan frontend (`?? const []`).

---

## 2. Fitur Belum Selesai / Setengah Jalan (Gap Analysis)

### 2.1 Tabel Database Belum Terpakai
- **Tabel `issue_attachments`** (`backend/migrations/000001_init_schema.up.sql:77-85`):
  - Tabel sudah dibuat pada migrasi awal untuk menyimpan lampiran file kendala (`issue_id`, `nama_file`, `path`), namun **belum ada** struct domain di `models.go`, belum ada query di `repository.go`, belum ada endpoint upload/download di `router.go`, dan belum ada UI lampiran di Flutter.

### 2.2 Endpoint Backend yang Belum Dikonsumsi di Frontend
1. **`PUT /api/v1/issues/:id` (Edit Kendala):**
   - Backend (`handler.go:345`, `service.go:279`) dan method `KendalaRepository.updateIssue(...)` (`kendala_repository.dart:120`) **sudah ada**, tetapi **tidak pernah dipanggil** di layer UI (`mobile/lib/views/`) mana pun. Belum ada layar/dialog untuk mengedit judul, deskripsi, prioritas, atau tenggat kendala.
2. **`PATCH /api/v1/issues/:id/archive` (Arsipkan/Pulihkan Kendala):**
   - Endpoint tersedia di backend (`router.go:82`, `handler.go:377`), tetapi belum ada method di `KendalaRepository` maupun tombol/menu arsip di Flutter.
3. **`DELETE /api/v1/issues/:id` (Hapus Permanen Kendala):**
   - Endpoint tersedia di backend (`router.go:83`, `handler.go:403`), tetapi belum ada method di `KendalaRepository` maupun tombol hapus di Flutter.

### 2.3 Fitur Frontend Setengah Jalan / Terbatas Platform
1. **Ekspor CSV pada Platform Non-Web (Android/iOS/Desktop):**
   - Pada `mobile/lib/views/reports/reports_screen.dart:85-96`, `exportReportCsv()` hanya memanggil `downloadCsvWeb(...)` ketika `kIsWeb` bernilai `true`. Pada Android/iOS/Desktop, hasil string CSV dari server **tidak disimpan ke file maupun dibagikan**, namun aplikasi tetap menampilkan SnackBar `"Laporan CSV berhasil diunduh"`.
2. **Paginasi Daftar Kendala (`IssuesListScreen`):**
   - Backend `ListIssues` sudah mengembalikan metadata paginasi (`total`, `page`, `limit`, `total_pages`), namun `issuesListProvider` (`mobile/lib/providers/app_providers.dart:178`) mematok `limit: 50` pada halaman 1 tanpa mekanisme *load more* / *pagination control* di UI.
3. **Filter Rentang Tanggal & Arsip di Daftar Kendala:**
   - Backend `ListIssues` mendukung parameter `from`, `to`, dan `is_archived`, tetapi `IssueFilterState` (`app_providers.dart:110-125`) dan `FilterBottomSheet` belum menyediakan filter tersebut.

### 2.4 Pencarian `TODO`, `FIXME`, dan Kode yang Di-comment
- Hasil pemindaian di seluruh `backend/` dan `mobile/lib/`: **0 komentar `TODO`, `FIXME`, `XXX`, atau `HACK` ditemukan**. Tidak ada blok kode fitur yang sengaja di-comment.

---

## 3. Bug, Potensi Error, & Celah Keamanan

### 3.1 Backend (Go) & Infrastruktur Docker
1. **Ketidakcocokan Port MySQL di `docker-compose.yml` (Kritis):**
   - Pada `docker-compose.yml:15` tertulis `ports: - "${DB_PORT:-3307}:3307"` dan pada service `backend` (`docker-compose.yml:47`) `DB_PORT: 3307`. Namun pada `command:` container `mysql` (`docker-compose.yml:16-20`), flag `--port=3307` (atau env `MYSQL_TCP_PORT=3307`) **tidak disetel**. Image `mysql:8.0` secara default mendengarkan port `3306` di dalam container, sehingga koneksi antar-container (`mysql:3307`) akan gagal saat dijalankan via Docker Compose.
2. **Fallback `JWT_SECRET` Hardcoded & CORS Terlalu Permisif (Sedang):**
   - `backend/internal/config/config.go:43,49` dan `docker-compose.yml:51` menggunakan secret default `"kendalaku_jwt_super_secret_key_2026"` jika env kosong, tanpa memaksa fail-fast saat `APP_ENV=production`.
   - `backend/internal/middleware/auth.go:84-85` menyetel `Access-Control-Allow-Origin: *` bersamaan dengan `Access-Control-Allow-Credentials: true` (melanggar spesifikasi CORS browser untuk credentialed requests dan mengizinkan seluruh origin).
3. **Potensi CSV Formula Injection & Header `Content-Disposition` (Sedang):**
   - `backend/internal/service/service.go:675-690` (`ExportReportCSV`) menulis langsung nilai `Judul`, `NamaPelanggan`, dan `CatatanPenyelesaian` ke CSV tanpa sanitasi awalan `=`, `+`, `-`, `@` (berisiko dieksekusi sebagai formula saat dibuka di Excel).
   - `backend/internal/handler/handler.go:617-623` menyusun header `Content-Disposition: attachment; filename=laporan_kendala_<from>_sd_<to>.csv` langsung dari query parameter `from`/`to` tanpa validasi format tanggal `YYYY-MM-DD`.
4. **Inkonsistensi Fallback Warna/Ikon pada `GetIssuesDueSoon` (Rendah):**
   - `backend/internal/repository/mysql/repository.go:684-685` mengambil `c.warna_hex` dan `c.ikon` secara langsung, berbeda dengan `GetIssueByID` (`repository.go:186-187`) dan `ListIssues` (`repository.go:360-361`) yang membungkusnya dengan `COALESCE(NULLIF(..., ''), ...)`.
5. **Query `ListIssues` & `RecordTransaction` Timezone (Info Positif):**
   - Seluruh query SQL telah menggunakan parameter binding (`?`) sehingga aman dari SQL Injection. Sesi DB menyetel `SET time_zone = '+00:00'` (`mysql.go:28`), sehingga `NOW()` dan `UTC_TIMESTAMP()` konsisten berada di UTC.

### 3.2 Frontend (Flutter)
1. **Sinkronisasi Cache Riverpod Belum Lengkap Setelah Mutasi Data (Sedang):**
   - `IssuesListScreen._openTransitionModal` (`issues_list_screen.dart:88`) hanya meng-invalidate `issuesListProvider`. Pada mode *Master-Detail* web, `issueDetailProvider(issue.id)` dan `issueTransitionsProvider(issue.id)` di panel kanan tidak ikut ter-refresh; selain itu provider dashboard (`dashboardSummaryProvider`, `dashboardCategoryStatsProvider`, `dashboardTrendProvider`, `dueSoonIssuesProvider`) dan `reportRecapProvider` juga tidak di-invalidate.
   - `IssueDetailScreen` (`issue_detail_screen.dart:59-62`) dan `IssueWizardScreen` (`issue_wizard_screen.dart:57`) meng-invalidate daftar/detail kendala, tetapi belum meng-invalidate `dashboardSummaryProvider`, `dashboardCategoryStatsProvider`, `dashboardTrendProvider`, `dueSoonIssuesProvider`, dan `reportRecapProvider`.
   - `ManageCategoriesScreen` (`manage_categories_screen.dart:187`) meng-invalidate `categoriesProvider`, tetapi belum meng-invalidate `dashboardCategoryStatsProvider`.
2. **Kredensial Demo Terisi Otomatis di Form Login (Sedang):**
   - `mobile/lib/views/auth/login_screen.dart:15-16` mengisi default `admin@kendalaku.com` dan `password123` langsung pada `TextEditingController`, serta menampilkan tombol isi cepat akun demo di layar login tanpa guard `kDebugMode`.
3. **Ekspor CSV Mobile Memberi Umpan Balik Palsu (Sedang):**
   - `mobile/lib/views/reports/reports_screen.dart:85-96` tidak menyimpan file di Android/iOS/Desktop namun tetap menampilkan pesan sukses `"Laporan CSV berhasil diunduh"`.

### 3.3 Sinkronisasi Kontrak API (Go DTO <-> Dart Model)
- **Hasil Verifikasi:** Seluruh struktur JSON antara `backend/internal/domain/{models,dto}.go` dan `mobile/lib/data/models/models.dart` (`User`, `ProblemCategory`, `Order`, `OrderIssue`, `IssueTransaction`, `DashboardSummary`, `IssueComment`, `CategoryStat`, `TrendPoint`, `ReportRecap`, `ActivityLogItem`, `ShareTextResult`) **100% cocok** dari sisi nama key maupun tipe data (termasuk ketahanan terhadap `null` pada array).
- Satu-satunya bagian yang diabaikan di client adalah field paginasi `page`, `limit`, dan `total_pages` dari `PaginatedResult` (`dto.go:83-89`), karena `KendalaRepository.getIssues` (`kendala_repository.dart:84`) hanya mengembalikan `items` dan `total`.

---

## 4. Status Pengujian (Testing)

### 4.1 Backend (`backend/test/`)
Dijalankan `cd backend; go test ./...` -> **PASS (`ok ... 0.339s`)**.
- **Ter-cover Unit Test (selalu berjalan tanpa DB):**
  - `status_transition_test.go`: Seluruh jalur valid & ilegal state machine transisi status + kewajiban catatan penyelesaian.
  - `metrics_test.go`: Kalkulasi persentase selesai, rata-rata jam penyelesaian, definisi `is_overdue`, dan fallback warna/ikon kategori.
  - `share_text_test.go`: Pemformatan teks WhatsApp, pengurutan prioritas/terlambat/tenggat, masking pelanggan (`include_customer=false`), dan batas 20 item (*truncated*).
  - `error_handling_test.go`: Penanganan 404/405/500 panic recovery dan format pesan validasi `FormatValidationError`.
- **Integration Test (tergantung koneksi MySQL):**
  - `integration_test.go`, `fase6_test.go`, `fase7_test.go`, dan sebagian `error_handling_test.go` menguji end-to-end endpoint lewat router Gin asli, namun otomatis melakukan `t.Skipf(...)` jika server MySQL sedang tidak berjalan.
- **Belum Ter-cover Test Backend:**
  - Pengujian khusus untuk endpoint `UpdateIssue` (`PUT /issues/:id`), `ArchiveIssue` (`PATCH /issues/:id/archive`), `DeleteIssue` (`DELETE /issues/:id`), serta sanitasi CSV pada `ExportReportCSV`.

### 4.2 Frontend (`mobile/test/`)
Dijalankan `cd mobile; flutter test` -> **63/63 test PASS**.
- **Ter-cover:**
  - `widget_test.dart`: Model parsing, utilitas tanggal/icon/WhatsApp, modal transisi status, wizard langkah 3, filter chips, dashboard, kelola kategori, sheet pengaturan, kontrol akses role (`admin` vs `petugas` non-pemilik), dan konsistensi mode gelap.
  - `error_handling_test.dart`: Unit test `ErrorMapper`, widget `ErrorView`, empty state null/`[]`, tombol "Pilih" & menu titik tiga pada kartu kendala.
  - `responsive_redesign_test.dart`: Layout Web (1280x800) `MainShell` & Master-Detail `IssuesListScreen`, layout Mobile (360x640), serta audit zero-overflow di lebar sempit `320dp` dengan `textScaler: 1.3` pada 6 layar utama.
- **Belum Ter-cover Test Frontend:**
  - Widget test untuk `LoginScreen`, `ReportsScreen` (interaksi filter tanggal & ekspor CSV), `ReassignModal`, serta halaman error `NotFoundScreen`/`ForbiddenScreen`/`ServerErrorScreen`.

---

## 5. Daftar Prioritas Perbaikan

| Prioritas | Nama Masalah | Lokasi File & Baris | Dampak Jika Tidak Diperbaiki | Rekomendasi Perbaikan Singkat |
| :--- | :--- | :--- | :--- | :--- |
| **Kritis** | Port MySQL di Docker Compose tidak konsisten (`3307` vs default `3306`) | `docker-compose.yml:15,16-20,47` | Container `backend` gagal terhubung ke container `mysql` saat dijalankan dengan `docker compose up` | Tambahkan `--port=3307` pada `command:` service `mysql` atau ubah port internal ke `3306` (`"${DB_PORT:-3307}:3306"` dan `DB_PORT: 3306` di `backend`). |
| **Kritis** | Ekspor CSV di Mobile (Android/iOS/Desktop) tidak menyimpan/membagikan file | `mobile/lib/views/reports/reports_screen.dart:85-96` | Pengguna mobile melihat notifikasi "berhasil diunduh" padahal tidak ada file CSV yang tersimpan | Simpan `csvContent` ke direktori sementara/unduhan (`path_provider`) lalu bagikan via `share_plus`, atau sembunyikan/sesuaikan tombol di non-web. |
| **Sedang** | Cache Riverpod Dashboard & Detail tidak ter-invalidate setelah mutasi kendala | `mobile/lib/views/issues/issues_list_screen.dart:88`<br>`mobile/lib/views/issues/issue_detail_screen.dart:59-62`<br>`mobile/lib/views/issues/issue_wizard_screen.dart:57` | Data di panel detail kanan (Web Master-Detail), Dashboard, dan Laporan menampilkan angka/status lama sampai di-refresh manual | Buat helper invalidasi terpusat atau invalidate `issueDetailProvider`, `issueTransitionsProvider`, `dashboardSummaryProvider`, `dashboardCategoryStatsProvider`, `dashboardTrendProvider`, `dueSoonIssuesProvider`, dan `reportRecapProvider` saat mutasi berhasil. |
| **Sedang** | Fallback `JWT_SECRET` hardcoded di production & header CORS `*` + `Credentials: true` | `backend/internal/config/config.go:43,49`<br>`docker-compose.yml:51`<br>`backend/internal/middleware/auth.go:84-85` | Risiko pemalsuan token JWT jika lupa set env di production; konfigurasi CORS tidak standar untuk browser | Wajibkan `JWT_SECRET` non-default saat `APP_ENV == "production"`, dan batasi `Access-Control-Allow-Origin` ke domain frontend yang diizinkan (atau hapus `Allow-Credentials: true` jika tetap `*`). |
| **Sedang** | Potensi CSV Formula Injection & `Content-Disposition` tanpa validasi tanggal | `backend/internal/service/service.go:675-690`<br>`backend/internal/handler/handler.go:606-625` | Sel Excel berawalan `=`, `+`, `-`, `@` dapat memicu eksekusi formula berbahaya; input `from`/`to` sembarang masuk ke header HTTP | Sanitasi sel CSV yang diawali `=`, `+`, `-`, `@` dengan prefix apostrof `'`; validasi `from`/`to` dengan `time.Parse("2006-01-02", ...)` sebelum dipakai di header/query. |
| **Sedang** | Endpoint `PUT /issues/:id`, `PATCH /issues/:id/archive`, dan `DELETE /issues/:id` belum terhubung ke UI | `backend/internal/handler/router.go:81-83`<br>`mobile/lib/data/repositories/kendala_repository.dart:120` | Admin/Petugas tidak bisa mengedit detail kendala, mengarsipkan kendala lama, atau menghapus kendala baru yang salah input dari aplikasi | Tambahkan UI Edit Kendala, serta aksi Arsip/Hapus (khusus Admin sesuai aturan backend) pada menu Detail/Kartu Kendala. |
| **Sedang** | Kredensial demo pre-filled & tombol quick-fill tampil di `LoginScreen` tanpa guard debug | `mobile/lib/views/auth/login_screen.dart:15-16,43-48` | Membuka kredensial akun admin/petugas di build rilis produksi | Bungkus nilai default & panel akun demo dengan `if (kDebugMode)` agar kosong di mode release. |
| **Rendah** | Paginasi daftar kendala mentok di 50 item & filter tanggal/arsip belum ada di UI | `mobile/lib/providers/app_providers.dart:110-125,178` | Jika jumlah kendala aktif melebihi 50, kendala halaman ke-2 dst. tidak dapat diakses di daftar | Implementasikan state `page` / *infinite scroll* di `IssuesListScreen` dan tambahkan filter rentang tanggal / arsip di `FilterBottomSheet`. |
| **Rendah** | Tabel `issue_attachments` belum memiliki implementasi fitur | `backend/migrations/000001_init_schema.up.sql:77-85` | Tabel kosong di database tanpa fungsi aktif di aplikasi | Implementasikan endpoint upload/list lampiran foto bukti kendala atau dokumentasikan sebagai skema cadangan pengembangan lanjutan. |
| **Rendah** | `GetIssuesDueSoon` belum memakai `COALESCE(NULLIF(..., ''), ...)` untuk warna & ikon | `backend/internal/repository/mysql/repository.go:684-685` | Berpotensi mengembalikan string kosong jika ada kategori tanpa warna/ikon | Samakan query dengan `GetIssueByID` menggunakan `COALESCE(NULLIF(c.warna_hex, ''), '#4F46E5')`. |
