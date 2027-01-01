package sso

import (
	"context"
	"testing"

	"github.com/stretchr/testify/assert"
)

type stubVerifier struct{}

func (stubVerifier) AuthorizeURL(context.Context) (string, string, error) {
	return "https://idp.example.com/auth", "state-123", nil
}

func (stubVerifier) Verify(context.Context, string, string) (string, string, string, error) {
	return "oidc", "email", "alice@example.com", nil
}

func TestVerifierSeamLifecycle(t *testing.T) {
	defer SetVerifier(nil)

	SetVerifier(nil)
	assert.Nil(t, Current())
	assert.False(t, Available())

	v := stubVerifier{}
	SetVerifier(v)
	assert.True(t, Available())
	assert.Equal(t, v, Current())

	url, state, err := Current().AuthorizeURL(context.Background())
	assert.NoError(t, err)
	assert.Equal(t, "https://idp.example.com/auth", url)
	assert.Equal(t, "state-123", state)

	prov, idType, ident, err := Current().Verify(context.Background(), "code", "state-123")
	assert.NoError(t, err)
	assert.Equal(t, "oidc", prov)
	assert.Equal(t, "email", idType)
	assert.Equal(t, "alice@example.com", ident)

	SetVerifier(nil)
	assert.False(t, Available())
	assert.Nil(t, Current())
}
