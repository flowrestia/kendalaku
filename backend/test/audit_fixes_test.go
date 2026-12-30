package test

import (
	"bytes"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/flowrestia/kendalaku/backend/internal/domain"
	"github.com/flowrestia/kendalaku/backend/internal/handler"
	"github.com/flowrestia/kendalaku/backend/internal/middleware"
	"github.com/flowrestia/kendalaku/backend/internal/service"
	"github.com/flowrestia/kendalaku/backend/pkg/jwt"
	"github.com/gin-gonic/gin"
)

func TestSanitizeCSVCell(t *testing.T) {
	cases := []struct {
		input    string
		expected string
	}{
		{"Normal text", "Normal text"},
		{"=CMD|'/C calc'!A0", "'=CMD|'/C calc'!A0"},
		{"+1+1", "'+1+1"},
		{"-1+1", "'-1+1"},
		{"@SUM(1+1)", "'@SUM(1+1)"},
		{"\tTAB", "'\tTAB"},
		{"\rCR", "'\rCR"},
		{"", ""},
	}

	for _, tc := range cases {
		got := service.SanitizeCSVCell(tc.input)
		if got != tc.expected {
			t.Errorf("SanitizeCSVCell(%q) = %q, want %q", tc.input, got, tc.expected)
		}
	}
}

func TestCORSMiddleware_OriginPolicy(t *testing.T) {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(middleware.CORSMiddleware("https://app.kendalaku.id"))
	r.GET("/ping", func(c *gin.Context) {
		c.String(http.StatusOK, "pong")
	})

	tests := []struct {
		name         string
		origin       string
		expectOrigin string
	}{
		{"localhost allowed", "http://localhost:3000", "http://localhost:3000"},
		{"127.0.0.1 allowed", "http://127.0.0.1:8080", "http://127.0.0.1:8080"},
		{"private IP 192.168 allowed", "http://192.168.1.25:5173", "http://192.168.1.25:5173"},
		{"private IP 10.x allowed", "http://10.0.0.5:8080", "http://10.0.0.5:8080"},
		{"configured CORS_ORIGINS allowed", "https://app.kendalaku.id", "https://app.kendalaku.id"},
		{"unknown external origin rejected", "https://evil.example.com", ""},
	}

	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			req, _ := http.NewRequest(http.MethodGet, "/ping", nil)
			req.Header.Set("Origin", tc.origin)
			w := httptest.NewRecorder()
			r.ServeHTTP(w, req)

			gotOrigin := w.Header().Get("Access-Control-Allow-Origin")
			if gotOrigin != tc.expectOrigin {
				t.Errorf("Origin %q -> got %q, want %q", tc.origin, gotOrigin, tc.expectOrigin)
			}
			if gotCreds := w.Header().Get("Access-Control-Allow-Credentials"); gotCreds != "" {
				t.Errorf("Expected no Access-Control-Allow-Credentials header, got %q", gotCreds)
			}
		})
	}
}

func TestExportCSV_InvalidDateValidation(t *testing.T) {
	gin.SetMode(gin.TestMode)
	tokenMaker := jwt.NewTokenMaker("test_secret_unit")
	h := handler.NewHandler(nil)
	r := handler.SetupRouter(h, tokenMaker)

	token, err := tokenMaker.GenerateToken(1, "admin@kendalaku.com", "Admin", domain.RoleAdmin, 1)
	if err != nil {
		t.Fatalf("failed to generate token: %v", err)
	}

	req, _ := http.NewRequest(http.MethodGet, "/api/v1/reports/export.csv?from=2026-99-99", nil)
	req.Header.Set("Authorization", "Bearer "+token)
	w := httptest.NewRecorder()
	r.ServeHTTP(w, req)

	if w.Code != http.StatusBadRequest {
		t.Errorf("Expected 400 BadRequest for invalid 'from' date, got %d: %s", w.Code, w.Body.String())
	}

	req2, _ := http.NewRequest(http.MethodGet, "/api/v1/reports/export.csv?from=2026-01-01&to=bad-date", nil)
	req2.Header.Set("Authorization", "Bearer "+token)
	w2 := httptest.NewRecorder()
	r.ServeHTTP(w2, req2)

	if w2.Code != http.StatusBadRequest {
		t.Errorf("Expected 400 BadRequest for invalid 'to' date, got %d: %s", w2.Code, w2.Body.String())
	}
}

func TestIssueMutationsAndPermissions_Integration(t *testing.T) {
	r := setupTestRouter(t)

	login := func(email, password string) (string, uint64) {
		b, _ := json.Marshal(map[string]string{"email": email, "password": password})
		req, _ := http.NewRequest(http.MethodPost, "/api/v1/auth/login", bytes.NewBuffer(b))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		if w.Code != http.StatusOK {
			t.Fatalf("Login %s failed (%d): %s", email, w.Code, w.Body.String())
		}
		var resp struct {
			Data struct {
				Token string `json:"token"`
				User  struct {
					ID uint64 `json:"id"`
				} `json:"user"`
			} `json:"data"`
		}
		_ = json.Unmarshal(w.Body.Bytes(), &resp)
		return resp.Data.Token, resp.Data.User.ID
	}

	adminToken, _ := login("admin@kendalaku.com", "password123")
	petugas1Token, petugas1ID := login("petugas1@kendalaku.com", "password123")
	petugas2Token, _ := login("petugas2@kendalaku.com", "password123")

	var createdIssueIDs []uint64
	t.Cleanup(func() {
		// Bersihkan data uji via DELETE untuk status baru, atau arsipkan jika sudah selesai
		for _, id := range createdIssueIDs {
			reqDel, _ := http.NewRequest(http.MethodDelete, fmt.Sprintf("/api/v1/issues/%d", id), nil)
			reqDel.Header.Set("Authorization", "Bearer "+adminToken)
			wDel := httptest.NewRecorder()
			r.ServeHTTP(wDel, reqDel)
			if wDel.Code != http.StatusOK {
				reqArch, _ := http.NewRequest(http.MethodPatch, fmt.Sprintf("/api/v1/issues/%d/archive", id), bytes.NewBufferString(`{"is_archived":true}`))
				reqArch.Header.Set("Authorization", "Bearer "+adminToken)
				reqArch.Header.Set("Content-Type", "application/json")
				wArch := httptest.NewRecorder()
				r.ServeHTTP(wArch, reqArch)
			}
		}
	})

	// Ambil order_id valid pertama dari /api/v1/orders
	reqOrd, _ := http.NewRequest(http.MethodGet, "/api/v1/orders", nil)
	reqOrd.Header.Set("Authorization", "Bearer "+adminToken)
	wOrd := httptest.NewRecorder()
	r.ServeHTTP(wOrd, reqOrd)
	var ordResp struct {
		Data []struct {
			ID uint64 `json:"id"`
		} `json:"data"`
	}
	_ = json.Unmarshal(wOrd.Body.Bytes(), &ordResp)
	if len(ordResp.Data) == 0 {
		t.Fatalf("tidak ada pesanan simulasi di database")
	}
	validOrderID := ordResp.Data[0].ID

	createIssue := func(judul string, assignedTo uint64) uint64 {
		payload := map[string]interface{}{
			"order_id":    validOrderID,
			"category_id": 1,
			"judul":       judul,
			"deskripsi":   "Deskripsi pengujian audit",
			"prioritas":   "sedang",
			"assigned_to": assignedTo,
		}
		b, _ := json.Marshal(payload)
		req, _ := http.NewRequest(http.MethodPost, "/api/v1/issues", bytes.NewBuffer(b))
		req.Header.Set("Authorization", "Bearer "+adminToken)
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		if w.Code != http.StatusCreated {
			t.Fatalf("CreateIssue failed (%d): %s", w.Code, w.Body.String())
		}
		var resp struct {
			Data struct {
				ID uint64 `json:"id"`
			} `json:"data"`
		}
		_ = json.Unmarshal(w.Body.Bytes(), &resp)
		createdIssueIDs = append(createdIssueIDs, resp.Data.ID)
		return resp.Data.ID
	}

	issueID := createIssue("=AuditFormulaInjection", petugas1ID)

	// 1. Petugas non-pemilik (petugas2) PUT -> 403 Forbidden
	updBody := `{"judul":"Diubah Non Pemilik","deskripsi":"Ubah","prioritas":"tinggi"}`
	reqPutNonOwner, _ := http.NewRequest(http.MethodPut, fmt.Sprintf("/api/v1/issues/%d", issueID), bytes.NewBufferString(updBody))
	reqPutNonOwner.Header.Set("Authorization", "Bearer "+petugas2Token)
	reqPutNonOwner.Header.Set("Content-Type", "application/json")
	wPutNonOwner := httptest.NewRecorder()
	r.ServeHTTP(wPutNonOwner, reqPutNonOwner)
	if wPutNonOwner.Code != http.StatusForbidden {
		t.Errorf("Expected 403 for non-owner petugas PUT, got %d", wPutNonOwner.Code)
	}

	// 2. Petugas pemilik (petugas1) PUT -> 200 OK
	updOwnerBody := fmt.Sprintf(`{"judul":"=AuditFormulaUpdated","deskripsi":"Diperbarui pemilik","prioritas":"tinggi","assigned_to":%d}`, petugas1ID)
	reqPutOwner, _ := http.NewRequest(http.MethodPut, fmt.Sprintf("/api/v1/issues/%d", issueID), bytes.NewBufferString(updOwnerBody))
	reqPutOwner.Header.Set("Authorization", "Bearer "+petugas1Token)
	reqPutOwner.Header.Set("Content-Type", "application/json")
	wPutOwner := httptest.NewRecorder()
	r.ServeHTTP(wPutOwner, reqPutOwner)
	if wPutOwner.Code != http.StatusOK {
		t.Errorf("Expected 200 for owner petugas PUT, got %d: %s", wPutOwner.Code, wPutOwner.Body.String())
	}

	// 3. Export CSV harus mensanitasi judul '=AuditFormulaUpdated menjadi ''=AuditFormulaUpdated
	reqCSV, _ := http.NewRequest(http.MethodGet, "/api/v1/reports/export.csv", nil)
	reqCSV.Header.Set("Authorization", "Bearer "+adminToken)
	wCSV := httptest.NewRecorder()
	r.ServeHTTP(wCSV, reqCSV)
	if wCSV.Code != http.StatusOK {
		t.Errorf("Expected 200 for export CSV, got %d", wCSV.Code)
	}
	if !strings.Contains(wCSV.Body.String(), "'=AuditFormulaUpdated") {
		t.Errorf("Expected sanitized CSV cell '=AuditFormulaUpdated, not found in CSV output")
	}

	// 4. Petugas Archive -> 403 Forbidden
	reqArchPetugas, _ := http.NewRequest(http.MethodPatch, fmt.Sprintf("/api/v1/issues/%d/archive", issueID), bytes.NewBufferString(`{"is_archived":true}`))
	reqArchPetugas.Header.Set("Authorization", "Bearer "+petugas1Token)
	reqArchPetugas.Header.Set("Content-Type", "application/json")
	wArchPetugas := httptest.NewRecorder()
	r.ServeHTTP(wArchPetugas, reqArchPetugas)
	if wArchPetugas.Code != http.StatusForbidden {
		t.Errorf("Expected 403 for petugas archive, got %d", wArchPetugas.Code)
	}

	// 5. Petugas Delete -> 403 Forbidden
	reqDelPetugas, _ := http.NewRequest(http.MethodDelete, fmt.Sprintf("/api/v1/issues/%d", issueID), nil)
	reqDelPetugas.Header.Set("Authorization", "Bearer "+petugas1Token)
	wDelPetugas := httptest.NewRecorder()
	r.ServeHTTP(wDelPetugas, reqDelPetugas)
	if wDelPetugas.Code != http.StatusForbidden {
		t.Errorf("Expected 403 for petugas DELETE, got %d", wDelPetugas.Code)
	}

	// 6. Transisi ke ditolak -> DELETE oleh Admin harus ditolak (422)
	reqTrans, _ := http.NewRequest(http.MethodPost, fmt.Sprintf("/api/v1/issues/%d/transitions", issueID), bytes.NewBufferString(`{"status_baru":"ditolak","catatan_tindakan":"Tolak uji"}`))
	reqTrans.Header.Set("Authorization", "Bearer "+adminToken)
	reqTrans.Header.Set("Content-Type", "application/json")
	wTrans := httptest.NewRecorder()
	r.ServeHTTP(wTrans, reqTrans)
	if wTrans.Code != http.StatusOK {
		t.Fatalf("Expected 200 for transition to ditolak, got %d", wTrans.Code)
	}

	reqDelDone, _ := http.NewRequest(http.MethodDelete, fmt.Sprintf("/api/v1/issues/%d", issueID), nil)
	reqDelDone.Header.Set("Authorization", "Bearer "+adminToken)
	wDelDone := httptest.NewRecorder()
	r.ServeHTTP(wDelDone, reqDelDone)
	if wDelDone.Code != http.StatusUnprocessableEntity {
		t.Errorf("Expected 422 when deleting non-'baru' issue, got %d", wDelDone.Code)
	}

	// 7. Admin Archive -> 200 OK
	reqArchAdmin, _ := http.NewRequest(http.MethodPatch, fmt.Sprintf("/api/v1/issues/%d/archive", issueID), bytes.NewBufferString(`{"is_archived":true}`))
	reqArchAdmin.Header.Set("Authorization", "Bearer "+adminToken)
	reqArchAdmin.Header.Set("Content-Type", "application/json")
	wArchAdmin := httptest.NewRecorder()
	r.ServeHTTP(wArchAdmin, reqArchAdmin)
	if wArchAdmin.Code != http.StatusOK {
		t.Errorf("Expected 200 for admin archive, got %d", wArchAdmin.Code)
	}

	// 8. Admin Delete issue baru -> 200 OK
	baruID := createIssue("Uji Hapus Permanen", petugas1ID)
	reqDelBaru, _ := http.NewRequest(http.MethodDelete, fmt.Sprintf("/api/v1/issues/%d", baruID), nil)
	reqDelBaru.Header.Set("Authorization", "Bearer "+adminToken)
	wDelBaru := httptest.NewRecorder()
	r.ServeHTTP(wDelBaru, reqDelBaru)
	if wDelBaru.Code != http.StatusOK {
		t.Errorf("Expected 200 for admin DELETE on 'baru' issue, got %d: %s", wDelBaru.Code, wDelBaru.Body.String())
	}
}
