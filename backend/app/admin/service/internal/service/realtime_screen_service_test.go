package service

import (
	"context"
	"testing"

	"github.com/go-kratos/kratos/v2/transport"
	"github.com/stretchr/testify/assert"
)

type fakeHeader map[string][]string

func (h fakeHeader) Get(key string) string {
	if vals := h[key]; len(vals) > 0 {
		return vals[0]
	}
	return ""
}
func (h fakeHeader) Set(key, value string) { h[key] = []string{value} }
func (h fakeHeader) Add(key, value string) { h[key] = append(h[key], value) }
func (h fakeHeader) Keys() []string {
	keys := make([]string, 0, len(h))
	for k := range h {
		keys = append(keys, k)
	}
	return keys
}
func (h fakeHeader) Values(key string) []string { return h[key] }

type fakeServerTransporter struct {
	hdr fakeHeader
}

func (f fakeServerTransporter) Kind() transport.Kind            { return transport.KindHTTP }
func (f fakeServerTransporter) Endpoint() string                { return "" }
func (f fakeServerTransporter) Operation() string               { return "" }
func (f fakeServerTransporter) RequestHeader() transport.Header { return f.hdr }
func (f fakeServerTransporter) ReplyHeader() transport.Header   { return fakeHeader{} }

func TestRealtimeStreamTokenAndBrief(t *testing.T) {
	assert.Equal(t, "", realtimeStreamToken(context.Background()))

	ctx := transport.NewServerContext(context.Background(), fakeServerTransporter{
		hdr: fakeHeader{"Authorization": {"Bearer abcdef1234567890"}},
	})
	assert.Equal(t, "abcdef1234567890", realtimeStreamToken(ctx))

	assert.Equal(t, "short-token", realtimeScreenTokenBrief("short"))
	assert.Equal(t, "abcdef...567890", realtimeScreenTokenBrief("abcdef1234567890"))
}

func TestRealtimeScreenSubscribeUnauthorized(t *testing.T) {
	s := &RealtimeScreenService{
		subs: make(map[string]*realtimeScreenSubscription),
	}

	// 缺少 token
	_, err := s.Subscribe(context.Background())
	assert.Error(t, err)
	assert.Contains(t, err.Error(), "missing access token")

	// 有 token 但缺少 operator context
	ctx := transport.NewServerContext(context.Background(), fakeServerTransporter{
		hdr: fakeHeader{"Authorization": {"Bearer token-with-no-operator"}},
	})
	_, err = s.Subscribe(ctx)
	assert.Error(t, err)
	assert.Contains(t, err.Error(), "operator context required")

	// Unsubscribe 不存在 token 幂等不报错
	resp, err := s.Unsubscribe(ctx)
	assert.NoError(t, err)
	assert.NotNil(t, resp)
}
