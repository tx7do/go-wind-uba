package service

import (
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"io"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	"go-wind-uba/app/core/service/internal/data/ent"
)

func TestWebhookMatches(t *testing.T) {
	assert.True(t, webhookMatches(&ent.Webhook{}, "alert.triggered"))
	assert.True(t, webhookMatches(&ent.Webhook{EventTypes: []string{"risk.high", "alert.triggered"}}, "alert.triggered"))
	assert.False(t, webhookMatches(&ent.Webhook{EventTypes: []string{"risk.high"}}, "alert.triggered"))
}

func TestWebhookSenderSign(t *testing.T) {
	s := &WebhookSender{}
	assert.Equal(t, "", s.sign("", []byte(`{"ok":true}`)))

	body := []byte(`{"eventType":"alert.triggered"}`)
	secret := "test-secret"
	mac := hmac.New(sha256.New, []byte(secret))
	mac.Write(body)
	expected := hex.EncodeToString(mac.Sum(nil))
	assert.Equal(t, expected, s.sign(secret, body))
}

func TestWebhookSenderPost_MockHTTP(t *testing.T) {
	var gotEventType, gotSig string
	var gotBody []byte

	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		gotEventType = r.Header.Get("X-Uba-Event-Type")
		gotSig = r.Header.Get("X-Uba-Signature")
		gotBody, _ = io.ReadAll(r.Body)
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte("accepted"))
	}))
	defer srv.Close()

	s := &WebhookSender{
		httpClient: &http.Client{Timeout: 2 * time.Second},
	}

	// 空 URL 错误分支
	status, _, errMsg := s.post(context.Background(), &ent.Webhook{}, "alert.triggered", []byte("{}"))
	assert.Equal(t, 0, status)
	assert.Equal(t, "webhook url is empty", errMsg)

	// 正常 POST + HMAC 验签
	url := srv.URL
	secret := "my-secret"
	payload := []byte(`{"hello":"world"}`)
	status, respBody, errMsg := s.post(context.Background(), &ent.Webhook{
		URL:    &url,
		Secret: &secret,
	}, "alert.triggered", payload)

	require.Empty(t, errMsg)
	assert.Equal(t, http.StatusOK, status)
	assert.Equal(t, "accepted", respBody)
	assert.Equal(t, "alert.triggered", gotEventType)
	assert.Equal(t, payload, gotBody)
	assert.Equal(t, "sha256="+s.sign(secret, payload), gotSig)
}
