package server

import (
	"crypto/rand"
	"encoding/base64"
	"encoding/json"
	"fmt"
	"math/big"
	nethttp "net/http"
	"strings"
	"sync"
	"time"

	"github.com/go-kratos/kratos/v2/transport/http"

	applogging "go-wind-uba/pkg/middleware/logging"
)

const (
	captchaCharset          = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
	captchaLength           = 4
	captchaTTL              = 3 * time.Minute
	captchaFailThreshold    = 3
	captchaFailWindow       = 15 * time.Minute
	headerCaptchaID         = "X-Captcha-Id"
	headerCaptchaValue      = "X-Captcha-Value"
)

type captchaEntry struct {
	answer    string
	expiresAt time.Time
}

type failEntry struct {
	count     int
	expiresAt time.Time
}

type progressiveCaptchaStore struct {
	mu       sync.Mutex
	captchas map[string]captchaEntry
	fails    map[string]failEntry
}

func newProgressiveCaptchaStore() *progressiveCaptchaStore {
	return &progressiveCaptchaStore{
		captchas: make(map[string]captchaEntry),
		fails:    make(map[string]failEntry),
	}
}

var defaultCaptchaStore = newProgressiveCaptchaStore()

func randomString(alphabet string, length int) string {
	b := make([]byte, length)
	max := big.NewInt(int64(len(alphabet)))
	for i := range b {
		n, err := rand.Int(rand.Reader, max)
		if err != nil {
			b[i] = alphabet[0]
			continue
		}
		b[i] = alphabet[n.Int64()]
	}
	return string(b)
}

func randomHex(n int) string {
	raw := make([]byte, n)
	_, _ = rand.Read(raw)
	return fmt.Sprintf("%x", raw)
}

func (s *progressiveCaptchaStore) generate() (id, imageDataURI string) {
	id = randomHex(16)
	answer := randomString(captchaCharset, captchaLength)

	now := time.Now()
	s.mu.Lock()
	for k, v := range s.captchas {
		if now.After(v.expiresAt) {
			delete(s.captchas, k)
		}
	}
	s.captchas[id] = captchaEntry{
		answer:    strings.ToUpper(answer),
		expiresAt: now.Add(captchaTTL),
	}
	s.mu.Unlock()

	svg := buildCaptchaSVG(answer)
	imageDataURI = "data:image/svg+xml;base64," + base64.StdEncoding.EncodeToString([]byte(svg))
	return id, imageDataURI
}

func (s *progressiveCaptchaStore) verifyAndDelete(id, input string) bool {
	if id == "" || input == "" {
		return false
	}
	s.mu.Lock()
	entry, ok := s.captchas[id]
	delete(s.captchas, id)
	s.mu.Unlock()
	if !ok || time.Now().After(entry.expiresAt) {
		return false
	}
	return strings.EqualFold(entry.answer, strings.TrimSpace(input))
}

func (s *progressiveCaptchaStore) failCount(key string) int {
	now := time.Now()
	s.mu.Lock()
	defer s.mu.Unlock()
	e, ok := s.fails[key]
	if !ok || now.After(e.expiresAt) {
		delete(s.fails, key)
		return 0
	}
	return e.count
}

func (s *progressiveCaptchaStore) recordFailure(key string) int {
	now := time.Now()
	s.mu.Lock()
	defer s.mu.Unlock()
	e, ok := s.fails[key]
	if !ok || now.After(e.expiresAt) {
		e = failEntry{count: 0, expiresAt: now.Add(captchaFailWindow)}
	}
	e.count++
	e.expiresAt = now.Add(captchaFailWindow)
	s.fails[key] = e
	return e.count
}

func (s *progressiveCaptchaStore) clearFailure(key string) {
	s.mu.Lock()
	delete(s.fails, key)
	s.mu.Unlock()
}

func buildCaptchaSVG(code string) string {
	var sb strings.Builder
	sb.WriteString(`<svg xmlns="http://www.w3.org/2000/svg" width="120" height="42" viewBox="0 0 120 42">`)
	sb.WriteString(`<defs><linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#162032"/><stop offset="100%" stop-color="#0f172a"/></linearGradient></defs>`)
	sb.WriteString(`<rect width="120" height="42" rx="6" fill="url(#bg)"/>`)
	// 干扰线
	colors := []string{"#38bdf8", "#818cf8", "#60a5fa", "#94a3b8"}
	for i := 0; i < 4; i++ {
		x1 := randInt(0, 30)
		y1 := randInt(5, 37)
		x2 := randInt(90, 120)
		y2 := randInt(5, 37)
		c := colors[i%len(colors)]
		sb.WriteString(fmt.Sprintf(`<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="%s" stroke-width="1.2" opacity="0.35"/>`, x1, y1, x2, y2, c))
	}
	// 干扰点
	for i := 0; i < 16; i++ {
		cx := randInt(6, 114)
		cy := randInt(6, 36)
		c := colors[i%len(colors)]
		sb.WriteString(fmt.Sprintf(`<circle cx="%d" cy="%d" r="1.2" fill="%s" opacity="0.4"/>`, cx, cy, c))
	}
	// 字符
	for i, ch := range code {
		x := 18 + i*24 + randInt(-2, 2)
		y := 28 + randInt(-2, 3)
		rot := randInt(-16, 16)
		c := []string{"#e2e8f0", "#7dd3fc", "#93c5fd", "#c4b5fd"}[i%4]
		sb.WriteString(fmt.Sprintf(
			`<text x="%d" y="%d" fill="%s" font-family="ui-monospace,SFMono-Regular,Menlo,monospace" font-size="22" font-weight="700" transform="rotate(%d %d %d)">%c</text>`,
			x, y, c, rot, x, y, ch,
		))
	}
	sb.WriteString(`</svg>`)
	return sb.String()
}

func randInt(min, max int) int {
	if max <= min {
		return min
	}
	n, err := rand.Int(rand.Reader, big.NewInt(int64(max-min+1)))
	if err != nil {
		return min
	}
	return min + int(n.Int64())
}

func writeCaptchaError(w nethttp.ResponseWriter, reason, msg string) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(nethttp.StatusBadRequest)
	_ = json.NewEncoder(w).Encode(map[string]any{
		"code":    400,
		"reason":  reason,
		"message": msg,
	})
}

func registerCaptchaRoutes(srv *http.Server) {
	r := srv.Route("/")
	r.GET("/admin/v1/captcha:generate", func(ctx http.Context) error {
		id, image := defaultCaptchaStore.generate()
		return ctx.JSON(nethttp.StatusOK, map[string]string{
			"captchaId":   id,
			"imageBase64": image,
		})
	})
}

type statusCaptureWriter struct {
	nethttp.ResponseWriter
	status int
}

func (w *statusCaptureWriter) WriteHeader(code int) {
	w.status = code
	w.ResponseWriter.WriteHeader(code)
}

// progressiveCaptchaGuard 在 HTTP 最外层处理 CORS 预检并拦截 /admin/v1/login：
// 同一 IP 连续失败达到阈值后，要求携带有效的 X-Captcha-Id / X-Captcha-Value 头。
func progressiveCaptchaGuard(next nethttp.Handler) nethttp.Handler {
	return nethttp.HandlerFunc(func(w nethttp.ResponseWriter, r *nethttp.Request) {
		// 统一保证开发/跨域预检响应包含 CORS 头，避免被外层包装拦成无头 404。
		if origin := r.Header.Get("Origin"); origin != "" {
			if w.Header().Get("Access-Control-Allow-Origin") == "" {
				w.Header().Set("Access-Control-Allow-Origin", origin)
				w.Header().Set("Vary", "Origin")
				w.Header().Set("Access-Control-Allow-Credentials", "true")
				w.Header().Set("Access-Control-Allow-Methods", "GET, POST, PUT, PATCH, DELETE, HEAD, OPTIONS")
				w.Header().Set("Access-Control-Allow-Headers", "Authorization, Content-Type, X-Requested-With, X-Request-ID, X-Captcha-Id, X-Captcha-Value")
				w.Header().Set("Access-Control-Expose-Headers", "X-Request-ID, Content-Disposition")
			}
			if r.Method == nethttp.MethodOptions {
				w.WriteHeader(nethttp.StatusNoContent)
				return
			}
		}

		if r.Method == nethttp.MethodPost && r.URL.Path == "/admin/v1/login" {
			ip := applogging.ClientRealIP(r)
			key := ip
			if defaultCaptchaStore.failCount(key) >= captchaFailThreshold {
				cid := strings.TrimSpace(r.Header.Get(headerCaptchaID))
				cval := strings.TrimSpace(r.Header.Get(headerCaptchaValue))
				if cid == "" || cval == "" {
					writeCaptchaError(w, "CAPTCHA_REQUIRED", "Captcha verification required")
					return
				}
				if !defaultCaptchaStore.verifyAndDelete(cid, cval) {
					writeCaptchaError(w, "CAPTCHA_INVALID", "Invalid or expired captcha")
					return
				}
			}
			cw := &statusCaptureWriter{ResponseWriter: w, status: nethttp.StatusOK}
			next.ServeHTTP(cw, r)
			if cw.status >= 200 && cw.status < 300 {
				defaultCaptchaStore.clearFailure(key)
			} else if cw.status == nethttp.StatusUnauthorized || cw.status == nethttp.StatusBadRequest || cw.status == nethttp.StatusForbidden {
				defaultCaptchaStore.recordFailure(key)
			}
			return
		}
		next.ServeHTTP(w, r)
	})
}
