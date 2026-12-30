package test

import (
	"bytes"
	"encoding/json"
	"fmt"
	"mime/multipart"
	"net/http"
	"net/http/httptest"
	"os"
	"testing"
)

func TestIssueAttachments_UploadListDownloadDelete(t *testing.T) {
	r := setupTestRouter(t)

	// Login Admin & Petugas2
	login := func(email, password string) string {
		b, _ := json.Marshal(map[string]string{"email": email, "password": password})
		req, _ := http.NewRequest(http.MethodPost, "/api/v1/auth/login", bytes.NewBuffer(b))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		if w.Code != http.StatusOK {
			t.Fatalf("login %s gagal: %d %s", email, w.Code, w.Body.String())
		}
		var resp struct {
			Data struct {
				Token string `json:"token"`
			} `json:"data"`
		}
		_ = json.Unmarshal(w.Body.Bytes(), &resp)
		return resp.Data.Token
	}

	adminToken := login("admin@kendalaku.com", "password123")
	petugas2Token := login("petugas2@kendalaku.com", "password123")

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
	orderID := ordResp.Data[0].ID

	// 1. Buat issue uji milik petugas1 (id=2) oleh Admin
	createBody, _ := json.Marshal(map[string]any{
		"order_id":    orderID,
		"category_id": 1,
		"judul":       "Uji Lampiran Issue",
		"deskripsi":   "Pengujian upload, download, dan hapus lampiran.",
		"prioritas":   "sedang",
		"assigned_to": 2,
	})
	reqCreate, _ := http.NewRequest(http.MethodPost, "/api/v1/issues", bytes.NewBuffer(createBody))
	reqCreate.Header.Set("Authorization", "Bearer "+adminToken)
	reqCreate.Header.Set("Content-Type", "application/json")
	wCreate := httptest.NewRecorder()
	r.ServeHTTP(wCreate, reqCreate)
	if wCreate.Code != http.StatusCreated {
		t.Fatalf("gagal membuat issue uji: %d %s", wCreate.Code, wCreate.Body.String())
	}
	var createdResp struct {
		Data struct {
			ID uint64 `json:"id"`
		} `json:"data"`
	}
	_ = json.Unmarshal(wCreate.Body.Bytes(), &createdResp)
	issueID := createdResp.Data.ID

	t.Cleanup(func() {
		reqDel, _ := http.NewRequest(http.MethodDelete, fmt.Sprintf("/api/v1/issues/%d", issueID), nil)
		reqDel.Header.Set("Authorization", "Bearer "+adminToken)
		wDel := httptest.NewRecorder()
		r.ServeHTTP(wDel, reqDel)
		_ = os.RemoveAll(fmt.Sprintf("uploads/issues/%d", issueID))
	})

	// Helper multipart upload
	upload := func(token, filename string, content []byte) *httptest.ResponseRecorder {
		var buf bytes.Buffer
		mw := multipart.NewWriter(&buf)
		fw, _ := mw.CreateFormFile("file", filename)
		_, _ = fw.Write(content)
		_ = mw.Close()

		req, _ := http.NewRequest(http.MethodPost, fmt.Sprintf("/api/v1/issues/%d/attachments", issueID), &buf)
		req.Header.Set("Authorization", "Bearer "+token)
		req.Header.Set("Content-Type", mw.FormDataContentType())
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		return w
	}

	// 2. Petugas2 (bukan pelapor & bukan assignee) ditolak 403
	pngBytes := []byte{0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52}
	wForbidden := upload(petugas2Token, "bukti.png", pngBytes)
	if wForbidden.Code != http.StatusForbidden {
		t.Fatalf("petugas non-pemilik seharusnya ditolak 403, dapat %d: %s", wForbidden.Code, wForbidden.Body.String())
	}

	// 3. Ekstensi atau isi file tidak valid ditolak 422
	wInvalid := upload(adminToken, "malware.exe", []byte("MZ-not-valid"))
	if wInvalid.Code != http.StatusUnprocessableEntity {
		t.Fatalf("file .exe seharusnya ditolak 422, dapat %d: %s", wInvalid.Code, wInvalid.Body.String())
	}

	// 4. Admin unggah PNG valid -> 201 Created
	wOk := upload(adminToken, "bukti_paket.png", pngBytes)
	if wOk.Code != http.StatusCreated {
		t.Fatalf("upload PNG valid gagal: %d %s", wOk.Code, wOk.Body.String())
	}
	var attResp struct {
		Data struct {
			ID       uint64 `json:"id"`
			NamaFile string `json:"nama_file"`
		} `json:"data"`
	}
	_ = json.Unmarshal(wOk.Body.Bytes(), &attResp)
	if attResp.Data.ID == 0 || attResp.Data.NamaFile != "bukti_paket.png" {
		t.Fatalf("response upload tidak sesuai: %s", wOk.Body.String())
	}

	// 5. List attachments -> berisi 1 item
	reqList, _ := http.NewRequest(http.MethodGet, fmt.Sprintf("/api/v1/issues/%d/attachments", issueID), nil)
	reqList.Header.Set("Authorization", "Bearer "+petugas2Token)
	wList := httptest.NewRecorder()
	r.ServeHTTP(wList, reqList)
	if wList.Code != http.StatusOK {
		t.Fatalf("list attachments gagal: %d", wList.Code)
	}
	var listResp struct {
		Data []struct {
			ID uint64 `json:"id"`
		} `json:"data"`
	}
	_ = json.Unmarshal(wList.Body.Bytes(), &listResp)
	if len(listResp.Data) != 1 {
		t.Fatalf("expected 1 attachment, got %d", len(listResp.Data))
	}

	// 6. Download attachment -> 200 OK dengan byte PNG sama
	reqDl, _ := http.NewRequest(http.MethodGet, fmt.Sprintf("/api/v1/issues/%d/attachments/%d/download", issueID, attResp.Data.ID), nil)
	reqDl.Header.Set("Authorization", "Bearer "+petugas2Token)
	wDl := httptest.NewRecorder()
	r.ServeHTTP(wDl, reqDl)
	if wDl.Code != http.StatusOK || !bytes.Equal(wDl.Body.Bytes(), pngBytes) {
		t.Fatalf("download attachment gagal: status=%d len=%d", wDl.Code, wDl.Body.Len())
	}

	// 7. Hapus attachment oleh Admin -> 200 OK
	reqDelAtt, _ := http.NewRequest(http.MethodDelete, fmt.Sprintf("/api/v1/issues/%d/attachments/%d", issueID, attResp.Data.ID), nil)
	reqDelAtt.Header.Set("Authorization", "Bearer "+adminToken)
	wDelAtt := httptest.NewRecorder()
	r.ServeHTTP(wDelAtt, reqDelAtt)
	if wDelAtt.Code != http.StatusOK {
		t.Fatalf("hapus attachment gagal: %d %s", wDelAtt.Code, wDelAtt.Body.String())
	}
}
