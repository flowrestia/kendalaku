package test

import (
	"bytes"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/flowrestia/kendalaku/backend/internal/domain"
	"github.com/flowrestia/kendalaku/backend/internal/handler"
	"github.com/flowrestia/kendalaku/backend/internal/service"
	"github.com/flowrestia/kendalaku/backend/pkg/jwt"
	"github.com/gin-gonic/gin"
)

func TestIssueSortValidation_Router(t *testing.T) {
	gin.SetMode(gin.TestMode)
	tokenMaker := jwt.NewTokenMaker("test_secret_unit")
	h := handler.NewHandler(nil)
	r := handler.SetupRouter(h, tokenMaker)

	token, err := tokenMaker.GenerateToken(1, "admin@kendalaku.com", "Admin", domain.RoleAdmin, 1)
	if err != nil {
		t.Fatalf("gagal generate token: %v", err)
	}

	cases := []struct {
		name string
		path string
	}{
		{"issues invalid sort_by", "/api/v1/issues?sort_by=judul_hack_drop"},
		{"issues invalid order", "/api/v1/issues?sort_by=created_at&order=random"},
		{"issues invalid assigned_to", "/api/v1/issues?assigned_to=abc"},
		{"share invalid sort_by", "/api/v1/share/issues?sort_by=unknown_col"},
		{"share invalid order", "/api/v1/share/issues?order=up"},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			req, _ := http.NewRequest(http.MethodGet, tc.path, nil)
			req.Header.Set("Authorization", "Bearer "+token)
			w := httptest.NewRecorder()
			r.ServeHTTP(w, req)

			if w.Code != http.StatusBadRequest {
				t.Errorf("%s: got status %d, want 400. body=%s", tc.name, w.Code, w.Body.String())
			}
		})
	}
}

func TestFormatIssuesShareText_CustomSorting(t *testing.T) {
	now := time.Date(2026, 12, 7, 10, 0, 0, 0, time.UTC)
	items := []domain.OrderIssue{
		{ID: 1, KodeKendala: "KND-002", Prioritas: "rendah", Status: "baru", CreatedAt: now.Add(-2 * time.Hour), TenggatAt: now.Add(5 * time.Hour), Judul: "Rendah"},
		{ID: 2, KodeKendala: "KND-004", Prioritas: "kritis", Status: "selesai", CreatedAt: now.Add(-1 * time.Hour), TenggatAt: now.Add(1 * time.Hour), Judul: "Kritis"},
		{ID: 3, KodeKendala: "KND-001", Prioritas: "sedang", Status: "ditolak", CreatedAt: now.Add(-4 * time.Hour), TenggatAt: now.Add(3 * time.Hour), Judul: "Sedang"},
		{ID: 4, KodeKendala: "KND-003", Prioritas: "tinggi", Status: "menunggu_informasi", CreatedAt: now.Add(-3 * time.Hour), TenggatAt: now.Add(2 * time.Hour), Judul: "Tinggi"},
	}

	t.Run("prioritas desc mengikuti bobot kritis>tinggi>sedang>rendah", func(t *testing.T) {
		cloned := append([]domain.OrderIssue(nil), items...)
		res := service.FormatIssuesShareText(cloned, len(cloned), domain.IssueFilter{SortBy: "prioritas", Order: "desc"}, true, now)
		idxKritis := strings.Index(res.Text, "KND-004")
		idxTinggi := strings.Index(res.Text, "KND-003")
		idxSedang := strings.Index(res.Text, "KND-001")
		idxRendah := strings.Index(res.Text, "KND-002")
		if !(idxKritis < idxTinggi && idxTinggi < idxSedang && idxSedang < idxRendah) {
			t.Errorf("urutan prioritas desc salah:\n%s", res.Text)
		}
	})

	t.Run("prioritas asc mengikuti bobot rendah<sedang<tinggi<kritis", func(t *testing.T) {
		cloned := append([]domain.OrderIssue(nil), items...)
		res := service.FormatIssuesShareText(cloned, len(cloned), domain.IssueFilter{SortBy: "prioritas", Order: "asc"}, true, now)
		idxKritis := strings.Index(res.Text, "KND-004")
		idxTinggi := strings.Index(res.Text, "KND-003")
		idxSedang := strings.Index(res.Text, "KND-001")
		idxRendah := strings.Index(res.Text, "KND-002")
		if !(idxRendah < idxSedang && idxSedang < idxTinggi && idxTinggi < idxKritis) {
			t.Errorf("urutan prioritas asc salah:\n%s", res.Text)
		}
	})

	t.Run("kode_kendala asc", func(t *testing.T) {
		cloned := append([]domain.OrderIssue(nil), items...)
		res := service.FormatIssuesShareText(cloned, len(cloned), domain.IssueFilter{SortBy: "kode_kendala", Order: "asc"}, true, now)
		i1 := strings.Index(res.Text, "KND-001")
		i2 := strings.Index(res.Text, "KND-002")
		i3 := strings.Index(res.Text, "KND-003")
		i4 := strings.Index(res.Text, "KND-004")
		if !(i1 < i2 && i2 < i3 && i3 < i4) {
			t.Errorf("urutan kode_kendala asc salah:\n%s", res.Text)
		}
	})
}

func TestIssuesSortAndAssignedFilter_Integration(t *testing.T) {
	r := setupTestRouter(t)

	// Login sebagai admin
	loginBody, _ := json.Marshal(map[string]string{
		"email":    "admin@kendalaku.com",
		"password": "password123",
	})
	req, _ := http.NewRequest(http.MethodPost, "/api/v1/auth/login", bytes.NewBuffer(loginBody))
	req.Header.Set("Content-Type", "application/json")
	w := httptest.NewRecorder()
	r.ServeHTTP(w, req)
	if w.Code != http.StatusOK {
		t.Fatalf("login gagal: %d %s", w.Code, w.Body.String())
	}
	var loginResp struct {
		Data struct {
			Token string `json:"token"`
		} `json:"data"`
	}
	if err := json.Unmarshal(w.Body.Bytes(), &loginResp); err != nil {
		t.Fatalf("unmarshal login: %v", err)
	}
	token := loginResp.Data.Token

	// Uji seluruh sort_by + order asc/desc
	sortFields := []string{"created_at", "tenggat_at", "prioritas", "status", "kode_kendala"}
	orders := []string{"asc", "desc"}
	for _, sb := range sortFields {
		for _, ord := range orders {
			t.Run(fmt.Sprintf("sort_%s_%s", sb, ord), func(t *testing.T) {
				req, _ := http.NewRequest(http.MethodGet, fmt.Sprintf("/api/v1/issues?sort_by=%s&order=%s&limit=50", sb, ord), nil)
				req.Header.Set("Authorization", "Bearer "+token)
				w := httptest.NewRecorder()
				r.ServeHTTP(w, req)
				if w.Code != http.StatusOK {
					t.Fatalf("GET /issues sort_by=%s order=%s gagal: %d %s", sb, ord, w.Code, w.Body.String())
				}

				if sb == "prioritas" {
					var listResp struct {
						Data struct {
							Items []domain.OrderIssue `json:"items"`
						} `json:"data"`
					}
					if err := json.Unmarshal(w.Body.Bytes(), &listResp); err != nil {
						t.Fatalf("unmarshal list: %v", err)
					}
					for i := 1; i < len(listResp.Data.Items); i++ {
						prev := service.PriorityRank(listResp.Data.Items[i-1].Prioritas)
						curr := service.PriorityRank(listResp.Data.Items[i].Prioritas)
						if ord == "desc" && prev < curr {
							t.Errorf("prioritas desc salah pada index %d (%s < %s)", i, listResp.Data.Items[i-1].Prioritas, listResp.Data.Items[i].Prioritas)
						}
						if ord == "asc" && prev > curr {
							t.Errorf("prioritas asc salah pada index %d (%s > %s)", i, listResp.Data.Items[i-1].Prioritas, listResp.Data.Items[i].Prioritas)
						}
					}
				}
			})
		}
	}

	// Uji sort_by tidak valid -> 400
	badReq, _ := http.NewRequest(http.MethodGet, "/api/v1/issues?sort_by=not_allowed", nil)
	badReq.Header.Set("Authorization", "Bearer "+token)
	badW := httptest.NewRecorder()
	r.ServeHTTP(badW, badReq)
	if badW.Code != http.StatusBadRequest {
		t.Errorf("sort_by invalid harus 400, dapat %d", badW.Code)
	}

	// Uji assigned_to=unassigned dan assigned_to=<user_id>
	for _, assignedParam := range []string{"unassigned", "2"} {
		fReq, _ := http.NewRequest(http.MethodGet, "/api/v1/issues?assigned_to="+assignedParam, nil)
		fReq.Header.Set("Authorization", "Bearer "+token)
		fW := httptest.NewRecorder()
		r.ServeHTTP(fW, fReq)
		if fW.Code != http.StatusOK {
			t.Fatalf("assigned_to=%s gagal: %d %s", assignedParam, fW.Code, fW.Body.String())
		}
		var listResp struct {
			Data struct {
				Items []domain.OrderIssue `json:"items"`
			} `json:"data"`
		}
		if err := json.Unmarshal(fW.Body.Bytes(), &listResp); err != nil {
			t.Fatalf("unmarshal assigned_to=%s: %v", assignedParam, err)
		}
		for _, item := range listResp.Data.Items {
			if assignedParam == "unassigned" && item.AssignedTo != nil {
				t.Errorf("assigned_to=unassigned mengembalikan item dengan assigned_to=%v", *item.AssignedTo)
			}
			if assignedParam == "2" && (item.AssignedTo == nil || *item.AssignedTo != 2) {
				t.Errorf("assigned_to=2 mengembalikan item dengan assigned_to=%v", item.AssignedTo)
			}
		}
	}
}
