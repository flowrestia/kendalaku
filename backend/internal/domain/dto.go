package domain

import "time"

// Request DTO Login
type LoginRequest struct {
	Email    string `json:"email" binding:"required,email"`
	Password string `json:"password" binding:"required,min=6"`
}

// Response DTO Login
type LoginResponse struct {
	Token string `json:"token"`
	User  User   `json:"user"`
}

// Request DTO Ubah Password (Fase 7)
type ChangePasswordRequest struct {
	PasswordLama string `json:"password_lama" binding:"required"`
	PasswordBaru string `json:"password_baru" binding:"required,min=8"`
}

// Manajemen Petugas / User (Admin Only)
type CreateUserRequest struct {
	Nama     string `json:"nama" binding:"required,min=2,max=100"`
	Email    string `json:"email" binding:"required,email,max=191"`
	Role     string `json:"role" binding:"required,oneof=admin petugas"`
	Password string `json:"password" binding:"required,min=8"`
}

type UpdateUserRequest struct {
	Nama string `json:"nama" binding:"required,min=2,max=100"`
	Role string `json:"role" binding:"required,oneof=admin petugas"`
}

type UpdateUserActiveRequest struct {
	Aktif bool `json:"aktif"`
}

type AdminResetPasswordRequest struct {
	PasswordBaru string `json:"password_baru" binding:"required,min=8"`
}


// Request DTO Kategori
type CategoryRequest struct {
	Nama       string `json:"nama" binding:"required,max=100"`
	WarnaHex   string `json:"warna_hex" binding:"required,max=7"`
	Ikon       string `json:"ikon" binding:"required,max=50"`
	TenggatJam int    `json:"tenggat_jam" binding:"required,min=1"`
	Aktif      *bool  `json:"aktif"`
}

// Request DTO Buat Kendala
type CreateIssueRequest struct {
	OrderID    uint64     `json:"order_id" binding:"required"`
	CategoryID uint64     `json:"category_id" binding:"required"`
	Judul      string     `json:"judul" binding:"required,max=200"`
	Deskripsi  string     `json:"deskripsi" binding:"required"`
	Prioritas  string     `json:"prioritas" binding:"required,oneof=rendah sedang tinggi kritis"`
	AssignedTo *uint64    `json:"assigned_to"`
	TenggatAt  *time.Time `json:"tenggat_at"` // Opsional, default dihitung di service
}

// Request DTO Update Kendala
type UpdateIssueRequest struct {
	Judul      string     `json:"judul" binding:"required,max=200"`
	Deskripsi  string     `json:"deskripsi" binding:"required"`
	Prioritas  string     `json:"prioritas" binding:"required,oneof=rendah sedang tinggi kritis"`
	AssignedTo *uint64    `json:"assigned_to"`
	TenggatAt  *time.Time `json:"tenggat_at"`
}

// Request DTO Transisi Status
type TransitionStatusRequest struct {
	StatusBaru          string `json:"status_baru" binding:"required,oneof=sedang_diproses menunggu_informasi selesai ditolak"`
	CatatanTindakan     string `json:"catatan_tindakan" binding:"required"`
	CatatanPenyelesaian string `json:"catatan_penyelesaian"`
}

// Filter Query DTO untuk List Kendala
type IssueFilter struct {
	Search         string
	Status         string
	Prioritas      string
	CategoryID     uint64
	AssignedTo     uint64
	UnassignedOnly bool
	From           string
	To             string
	IsArchived     *bool
	IsOverdue      *bool
	IDs            []uint64
	SortBy         string
	Order          string
	Page           int
	Limit          int
}

// ShareTextResponse untuk GET /api/v1/share/issues
type ShareTextResponse struct {
	Text      string `json:"text"`
	Count     int    `json:"count"`
	Truncated bool   `json:"truncated"`
}

type PaginatedResult struct {
	Items      interface{} `json:"items"`
	Total      int         `json:"total"`
	Page       int         `json:"page"`
	Limit      int         `json:"limit"`
	TotalPages int         `json:"total_pages"`
}

// ---------------- DTO FASE 3: DASHBOARD & REPORT ----------------

// DashboardSummaryResponse untuk GET /api/v1/dashboard/summary
type DashboardSummaryResponse struct {
	TotalKendala              int     `json:"total"`
	Baru                      int     `json:"baru"`
	SedangDiproses            int     `json:"sedang_diproses"`
	MenungguInformasi         int     `json:"menunggu_informasi"`
	Selesai                   int     `json:"selesai"`
	Ditolak                   int     `json:"ditolak"`
	Terlambat                 int     `json:"terlambat"`
	JatuhTempoSegera          int     `json:"jatuh_tempo_segera"` // Dalam 24 jam ke depan (Fase 6)
	RataRataWaktuPenyelesaian float64 `json:"rata_rata_waktu_jam"`
	PersentaseSelesai         float64 `json:"persentase_selesai"`
}

// ---------------- DTO FASE 6: TIM, KOMENTAR & REASSIGN ----------------

type CreateCommentRequest struct {
	Isi string `json:"isi" binding:"required,min=1,max=1000"`
}

type ReassignIssueRequest struct {
	AssignedTo uint64 `json:"assigned_to" binding:"required"`
	Catatan    string `json:"catatan"`
}

// CategoryStatResponse untuk GET /api/v1/dashboard/by-category
type CategoryStatResponse struct {
	CategoryID uint64  `db:"category_id" json:"category_id"`
	Nama       string  `db:"nama" json:"nama"`
	WarnaHex   string  `db:"warna_hex" json:"warna_hex"`
	Ikon       string  `db:"ikon" json:"ikon"`
	Total      int     `db:"total" json:"total"`
	Persentase float64 `db:"persentase" json:"persentase"`
}

// TrendPointResponse untuk GET /api/v1/dashboard/trend
type TrendPointResponse struct {
	Label          string `json:"label"` // Misal "2026-10-20" atau "Okt 2026"
	Tanggal        string `json:"tanggal"`
	TotalMasuk     int    `json:"total_masuk"`
	TotalSelesai   int    `json:"total_selesai"`
}

// StatusBreakdown untuk rekap laporan
type StatusBreakdown struct {
	Baru              int `json:"baru"`
	SedangDiproses    int `json:"sedang_diproses"`
	MenungguInformasi int `json:"menunggu_informasi"`
	Selesai           int `json:"selesai"`
	Ditolak           int `json:"ditolak"`
}

// CategoryRecapItem untuk GET /api/v1/reports/recap
type CategoryRecapItem struct {
	CategoryID uint64          `json:"category_id"`
	Nama       string          `json:"nama"`
	WarnaHex   string          `json:"warna_hex"`
	Total      int             `json:"total"`
	Status     StatusBreakdown `json:"status"`
}

// ReportRecapResponse untuk GET /api/v1/reports/recap
type ReportRecapResponse struct {
	TotalKendala         int                 `json:"total_kendala"`
	KategoriPalingSering *string             `json:"kategori_paling_sering"`
	RekapStatus          StatusBreakdown     `json:"rekap_status"`
	PerKategori          []CategoryRecapItem `json:"per_kategori"`
}

// ActivityLogItem untuk GET /api/v1/activities
type ActivityLogItem struct {
	ID               uint64    `db:"id" json:"id"`
	IssueID          uint64    `db:"issue_id" json:"issue_id"`
	KodeKendala      string    `db:"kode_kendala" json:"kode_kendala"`
	JudulKendala     string    `db:"judul_kendala" json:"judul_kendala"`
	StatusSebelumnya string    `db:"status_sebelumnya" json:"status_sebelumnya"`
	StatusBaru       string    `db:"status_baru" json:"status_baru"`
	CatatanTindakan  string    `db:"catatan_tindakan" json:"catatan_tindakan"`
	OlehUserID       uint64    `db:"oleh_user_id" json:"oleh_user_id"`
	OlehUserNama     string    `db:"oleh_user_nama" json:"oleh_user_nama"`
	CreatedAt        time.Time `db:"created_at" json:"created_at"`
}

// UpdateJeejakSettingsRequest untuk PUT /api/v1/settings/jeejak
type UpdateJeejakSettingsRequest struct {
	BaseURL  string `json:"base_url" binding:"required"`
	APIKey   string `json:"api_key" binding:"required"`
	IsActive bool   `json:"is_active"`
}

// JeejakResiItem merepresentasikan 1 item data resi dari API Jeejak / mock endpoint
type JeejakResiItem struct {
	OrderCode    string `json:"order_code"`
	CustomerName string `json:"customer_name"`
	Resi         string `json:"resi"`
	Courier      string `json:"courier"`
	OrderDate    string `json:"order_date"`
	Product      string `json:"product,omitempty"`
}

// JeejakTestResponse untuk POST /api/v1/integrations/jeejak/test
type JeejakTestResponse struct {
	Connected  bool   `json:"connected"`
	StatusCode int    `json:"status_code,omitempty"`
	Message    string `json:"message"`
}

// JeejakSyncResponse untuk POST /api/v1/integrations/jeejak/sync
type JeejakSyncResponse struct {
	SyncedCount  int       `json:"synced_count"`
	LastSyncedAt time.Time `json:"last_synced_at"`
	Message      string    `json:"message"`
}

