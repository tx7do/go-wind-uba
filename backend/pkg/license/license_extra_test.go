package license

import (
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
)

type fullStubProvider struct {
	caps     []string
	licensee string
	expires  time.Time
	limits   Limits
}

func (p fullStubProvider) Valid() error { return nil }
func (p fullStubProvider) Allows(c string) bool {
	for _, x := range p.caps {
		if x == c {
			return true
		}
	}
	return false
}
func (p fullStubProvider) Capabilities() []string { return p.caps }
func (p fullStubProvider) Limits() Limits         { return p.limits }
func (p fullStubProvider) Licensee() string       { return p.licensee }
func (p fullStubProvider) ExpiresAt() time.Time   { return p.expires }

func TestLicenseExtraCoverage(t *testing.T) {
	defer SetProvider(nil)

	SetProvider(nil)
	assert.False(t, IsConfigured())
	assert.NoError(t, Current().Valid())
	assert.Nil(t, Capabilities())
	assert.Equal(t, Limits{}, Current().Limits())
	assert.Equal(t, "", Current().Licensee())
	assert.True(t, Current().ExpiresAt().IsZero())

	exp := time.Date(2028, 1, 1, 0, 0, 0, 0, time.UTC)
	SetProvider(fullStubProvider{
		caps:     []string{"sso", "derived_metric"},
		licensee: "ACME",
		expires:  exp,
		limits:   Limits{MaxSeats: 50, MaxEventsPerDay: 100000},
	})

	assert.True(t, IsConfigured())
	assert.Equal(t, []string{"sso", "derived_metric"}, Capabilities())
	assert.Equal(t, "ACME", Current().Licensee())
	assert.Equal(t, exp, Current().ExpiresAt())
	assert.Equal(t, int64(50), Current().Limits().MaxSeats)
	assert.Equal(t, int64(100000), Current().Limits().MaxEventsPerDay)
	assert.NoError(t, Require("sso"))

	err := Require("retention_policy")
	assert.Error(t, err)
	assert.Contains(t, err.Error(), "retention_policy")
}
