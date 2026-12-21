package test

import (
	"bytes"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"testing"
	"time"

	"github.com/flowrestia/kendalaku/backend/internal/config"
	"github.com/flowrestia/kendalaku/backend/internal/domain"
	"github.com/flowrestia/kendalaku/backend/internal/handler"
	"github.com/flowrestia/kendalaku/backend/internal/middleware"
	"github.com/flowrestia/kendalaku/backend/pkg/database"
	"github.com/flowrestia/kendalaku/backend/pkg/jwt"
	"github.com/gin-gonic/gin"
	"github.com/joho/godotenv"
)

func TestUserManagementRBAC_Router(t *testing.T) {
	gin.SetMode(gin.TestMode)
	tokenMaker := jwt.NewTokenMaker("test_secret_unit")
	h := handler.NewHandler(nil)
	r := handler.SetupRouter(h, tokenMaker)

	petugasToken, err := tokenMaker.GenerateToken(2, "petugas1@kendalaku.com", "Rina", domain.RolePetugas, 1)
	if err != nil {
		t.Fatalf("gagal generate token petugas: %v", err)
	}

	endpoints := []struct {
		method string
		path   string
		body   string
	}{
		{http.MethodPost, "/api/v1/users", `{"nama":"Baru","email":"baru@test.com","role":"petugas","password":"password123"}`},
		{http.MethodPut, "/api/v1/users/2", `{"nama":"Ubah","role":"petugas"}`},
		{http.MethodPatch, "/api/v1/users/2/active", `{"aktif":false}`},
		{http.MethodPut, "/api/v1/users/2/reset-password", `{"password_baru":"password123"}`},
	}

	for _, ep := range endpoints {
		t.Run(ep.method+" "+ep.path, func(t *testing.T) {
			req, _ := http.NewRequest(ep.method, ep.path, bytes.NewBufferString(ep.body))
			req.Header.Set("Authorization", "Bearer "+petugasToken)
			req.Header.Set("Content-Type", "application/json")
			w := httptest.NewRecorder()
			r.ServeHTTP(w, req)

			if w.Code != http.StatusForbidden {
				t.Errorf("%s %s oleh petugas: got %d, want 403. body=%s", ep.method, ep.path, w.Code, w.Body.String())
			}
		})
	}
}

func TestInactiveTokenRejected_Middleware(t *testing.T) {
	gin.SetMode(gin.TestMode)
	tokenMaker := jwt.NewTokenMaker("test_secret_unit")

	r := gin.New()
	r.Use(middleware.AuthMiddlewareWithActiveCheck(tokenMaker, func(userID uint64) (bool, error) {
		return userID != 99, nil
	}))
	r.GET("/ping", func(c *gin.Context) {
		c.String(http.StatusOK, "ok")
	})

	activeToken, _ := tokenMaker.GenerateToken(1, "admin@kendalaku.com", "Admin", domain.RoleAdmin, 1)
	inactiveToken, _ := tokenMaker.GenerateToken(99, "nonaktif@kendalaku.com", "Nonaktif", domain.RolePetugas, 1)

	req1, _ := http.NewRequest(http.MethodGet, "/ping", nil)
	req1.Header.Set("Authorization", "Bearer "+activeToken)
	w1 := httptest.NewRecorder()
	r.ServeHTTP(w1, req1)
	if w1.Code != http.StatusOK {
		t.Errorf("token user aktif harus 200, dapat %d", w1.Code)
	}

	req2, _ := http.NewRequest(http.MethodGet, "/ping", nil)
	req2.Header.Set("Authorization", "Bearer "+inactiveToken)
	w2 := httptest.NewRecorder()
	r.ServeHTTP(w2, req2)
	if w2.Code != http.StatusUnauthorized {
		t.Errorf("token user nonaktif harus 401, dapat %d", w2.Code)
	}
}

func TestCreateUserValidation_Router(t *testing.T) {
	gin.SetMode(gin.TestMode)
	tokenMaker := jwt.NewTokenMaker("test_secret_unit")
	h := handler.NewHandler(nil)
	r := handler.SetupRouter(h, tokenMaker)

	adminToken, _ := tokenMaker.GenerateToken(1, "admin@kendalaku.com", "Admin", domain.RoleAdmin, 1)

	cases := []struct {
		name string
		body string
	}{
		{"password kurang dari 8 karakter", `{"nama":"Test","email":"t@test.com","role":"petugas","password":"123"}`},
		{"role tidak valid", `{"nama":"Test","email":"t@test.com","role":"superadmin","password":"password123"}`},
		{"email tidak valid", `{"nama":"Test","email":"bukan-email","role":"petugas","password":"password123"}`},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			req, _ := http.NewRequest(http.MethodPost, "/api/v1/users", bytes.NewBufferString(tc.body))
			req.Header.Set("Authorization", "Bearer "+adminToken)
			req.Header.Set("Content-Type", "application/json")
			w := httptest.NewRecorder()
			r.ServeHTTP(w, req)

			if w.Code != http.StatusUnprocessableEntity {
				t.Errorf("%s: got %d, want 422. body=%s", tc.name, w.Code, w.Body.String())
			}
		})
	}
}

func TestUsersManagement_Integration(t *testing.T) {
	r := setupTestRouter(t)

	_ = godotenv.Load(filepath.Join("..", ".env"))
	cfg := config.LoadConfig()
	db, err := database.InitDB(cfg.DSN())
	if err != nil {
		t.Skipf("Lewati integration test karena database tidak terjangkau: %v", err)
	}

	// Login sebagai admin demo (tidak diubah)
	loginBody, _ := json.Marshal(map[string]string{
		"email":    "admin@kendalaku.com",
		"password": "password123",
	})
	req, _ := http.NewRequest(http.MethodPost, "/api/v1/auth/login", bytes.NewBuffer(loginBody))
	req.Header.Set("Content-Type", "application/json")
	w := httptest.NewRecorder()
	r.ServeHTTP(w, req)
	if w.Code != http.StatusOK {
		t.Fatalf("login admin gagal: %d %s", w.Code, w.Body.String())
	}
	var adminLogin struct {
		Data struct {
			Token string      `json:"token"`
			User  domain.User `json:"user"`
		} `json:"data"`
	}
	if err := json.Unmarshal(w.Body.Bytes(), &adminLogin); err != nil {
		t.Fatalf("unmarshal login: %v", err)
	}
	adminToken := adminLogin.Data.Token
	adminID := adminLogin.Data.User.ID

	testEmail := fmt.Sprintf("uji_petugas_%d@kendalaku.test", time.Now().UnixNano())
	var createdUserID uint64
	t.Cleanup(func() {
		if createdUserID > 0 {
			_, _ = db.Exec("DELETE FROM users WHERE id = ?", createdUserID)
		}
	})

	// 1. Admin tambah petugas baru
	createPayload, _ := json.Marshal(map[string]string{
		"nama":     "Petugas Uji",
		"email":    testEmail,
		"role":     "petugas",
		"password": "password123",
	})
	cReq, _ := http.NewRequest(http.MethodPost, "/api/v1/users", bytes.NewBuffer(createPayload))
	cReq.Header.Set("Authorization", "Bearer "+adminToken)
	cReq.Header.Set("Content-Type", "application/json")
	cW := httptest.NewRecorder()
	r.ServeHTTP(cW, cReq)
	if cW.Code != http.StatusCreated {
		t.Fatalf("POST /users gagal: %d %s", cW.Code, cW.Body.String())
	}
	var createResp struct {
		Data domain.User `json:"data"`
	}
	if err := json.Unmarshal(cW.Body.Bytes(), &createResp); err != nil {
		t.Fatalf("unmarshal create user: %v", err)
	}
	createdUserID = createResp.Data.ID
	if !createResp.Data.Aktif {
		t.Errorf("user baru harus aktif=true")
	}

	// 2. Email duplikat -> 422
	dupReq, _ := http.NewRequest(http.MethodPost, "/api/v1/users", bytes.NewBuffer(createPayload))
	dupReq.Header.Set("Authorization", "Bearer "+adminToken)
	dupReq.Header.Set("Content-Type", "application/json")
	dupW := httptest.NewRecorder()
	r.ServeHTTP(dupW, dupReq)
	if dupW.Code != http.StatusUnprocessableEntity {
		t.Errorf("email duplikat harus 422, dapat %d", dupW.Code)
	}

	// 3. Login user baru untuk dapat token
	uLoginBody, _ := json.Marshal(map[string]string{"email": testEmail, "password": "password123"})
	uReq, _ := http.NewRequest(http.MethodPost, "/api/v1/auth/login", bytes.NewBuffer(uLoginBody))
	uReq.Header.Set("Content-Type", "application/json")
	uW := httptest.NewRecorder()
	r.ServeHTTP(uW, uReq)
	if uW.Code != http.StatusOK {
		t.Fatalf("login petugas uji gagal: %d", uW.Code)
	}
	var uLoginResp struct {
		Data struct {
			Token string `json:"token"`
		} `json:"data"`
	}
	_ = json.Unmarshal(uW.Body.Bytes(), &uLoginResp)
	userToken := uLoginResp.Data.Token

	// 4. Admin tidak boleh menonaktifkan atau menurunkan role dirinya sendiri
	selfDeact, _ := http.NewRequest(http.MethodPatch, fmt.Sprintf("/api/v1/users/%d/active", adminID), bytes.NewBufferString(`{"aktif":false}`))
	selfDeact.Header.Set("Authorization", "Bearer "+adminToken)
	selfDeact.Header.Set("Content-Type", "application/json")
	sdW := httptest.NewRecorder()
	r.ServeHTTP(sdW, selfDeact)
	if sdW.Code != http.StatusUnprocessableEntity {
		t.Errorf("admin menonaktifkan diri sendiri harus 422, dapat %d", sdW.Code)
	}

	selfDemote, _ := http.NewRequest(http.MethodPut, fmt.Sprintf("/api/v1/users/%d", adminID), bytes.NewBufferString(`{"nama":"Admin","role":"petugas"}`))
	selfDemote.Header.Set("Authorization", "Bearer "+adminToken)
	selfDemote.Header.Set("Content-Type", "application/json")
	sdmW := httptest.NewRecorder()
	r.ServeHTTP(sdmW, selfDemote)
	if sdmW.Code != http.StatusUnprocessableEntity {
		t.Errorf("admin menurunkan role diri sendiri harus 422, dapat %d", sdmW.Code)
	}

	// 5. Nonaktifkan petugas uji -> login ditolak & token lama ditolak middleware & tidak muncul di ?aktif=true
	deactReq, _ := http.NewRequest(http.MethodPatch, fmt.Sprintf("/api/v1/users/%d/active", createdUserID), bytes.NewBufferString(`{"aktif":false}`))
	deactReq.Header.Set("Authorization", "Bearer "+adminToken)
	deactReq.Header.Set("Content-Type", "application/json")
	dW := httptest.NewRecorder()
	r.ServeHTTP(dW, deactReq)
	if dW.Code != http.StatusOK {
		t.Fatalf("nonaktifkan user gagal: %d %s", dW.Code, dW.Body.String())
	}

	loginInactiveReq, _ := http.NewRequest(http.MethodPost, "/api/v1/auth/login", bytes.NewBuffer(uLoginBody))
	loginInactiveReq.Header.Set("Content-Type", "application/json")
	liW := httptest.NewRecorder()
	r.ServeHTTP(liW, loginInactiveReq)
	if liW.Code != http.StatusUnauthorized {
		t.Errorf("login user nonaktif harus 401, dapat %d", liW.Code)
	}

	meReq, _ := http.NewRequest(http.MethodGet, "/api/v1/auth/me", nil)
	meReq.Header.Set("Authorization", "Bearer "+userToken)
	meW := httptest.NewRecorder()
	r.ServeHTTP(meW, meReq)
	if meW.Code != http.StatusUnauthorized {
		t.Errorf("token milik user nonaktif harus 401, dapat %d", meW.Code)
	}

	activeListReq, _ := http.NewRequest(http.MethodGet, "/api/v1/users?aktif=true", nil)
	activeListReq.Header.Set("Authorization", "Bearer "+adminToken)
	alW := httptest.NewRecorder()
	r.ServeHTTP(alW, activeListReq)
	if alW.Code == http.StatusOK {
		var alResp struct {
			Data []domain.User `json:"data"`
		}
		_ = json.Unmarshal(alW.Body.Bytes(), &alResp)
		for _, u := range alResp.Data {
			if u.ID == createdUserID {
				t.Errorf("user nonaktif tidak boleh muncul di GET /users?aktif=true")
			}
		}
	}

	// 6. Reset password dan aktifkan kembali -> bisa login dengan password baru
	resetReq, _ := http.NewRequest(http.MethodPut, fmt.Sprintf("/api/v1/users/%d/reset-password", createdUserID), bytes.NewBufferString(`{"password_baru":"newpass1234"}`))
	resetReq.Header.Set("Authorization", "Bearer "+adminToken)
	resetReq.Header.Set("Content-Type", "application/json")
	rW := httptest.NewRecorder()
	r.ServeHTTP(rW, resetReq)
	if rW.Code != http.StatusOK {
		t.Fatalf("reset password gagal: %d %s", rW.Code, rW.Body.String())
	}

	reactReq, _ := http.NewRequest(http.MethodPatch, fmt.Sprintf("/api/v1/users/%d/active", createdUserID), bytes.NewBufferString(`{"aktif":true}`))
	reactReq.Header.Set("Authorization", "Bearer "+adminToken)
	reactReq.Header.Set("Content-Type", "application/json")
	raW := httptest.NewRecorder()
	r.ServeHTTP(raW, reactReq)
	if raW.Code != http.StatusOK {
		t.Fatalf("aktifkan user gagal: %d", raW.Code)
	}

	newLoginBody, _ := json.Marshal(map[string]string{"email": testEmail, "password": "newpass1234"})
	nlReq, _ := http.NewRequest(http.MethodPost, "/api/v1/auth/login", bytes.NewBuffer(newLoginBody))
	nlReq.Header.Set("Content-Type", "application/json")
	nlW := httptest.NewRecorder()
	r.ServeHTTP(nlW, nlReq)
	if nlW.Code != http.StatusOK {
		t.Errorf("login dengan password baru harus 200, dapat %d %s", nlW.Code, nlW.Body.String())
	}
}
