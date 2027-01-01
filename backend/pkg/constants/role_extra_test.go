package constants

import (
	"testing"

	"github.com/stretchr/testify/assert"
)

func TestRoleHelpersExtra(t *testing.T) {
	assert.True(t, IsTenantRoleCode("tenant:manager"))
	assert.True(t, IsTenantRoleCode("tenant:analyst"))
	assert.False(t, IsTenantRoleCode("platform:admin"))
	assert.False(t, IsTenantRoleCode("custom"))

	assert.Equal(t, "tenant:manager", ExtractRoleCodeFromTemplate("template:tenant:manager"))
	assert.Equal(t, "tenant:manager", ExtractRoleCodeFromTemplate("tenant:manager"))
	assert.Equal(t, "platform:admin", ExtractRoleCodeFromTemplate("platform:admin"))
}
