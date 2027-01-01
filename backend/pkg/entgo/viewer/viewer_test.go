package viewer

import (
	"context"
	"testing"

	identityV1 "go-wind-uba/api/gen/go/identity/service/v1"

	"github.com/stretchr/testify/assert"
	"github.com/tx7do/go-crud/viewer"
)

func TestSystemViewer(t *testing.T) {
	v := NewSystemViewer()
	assert.False(t, v.ShouldAudit())
	assert.Equal(t, int64(0), v.UserID())
	assert.Equal(t, int64(0), v.TenantID())
	assert.Equal(t, int64(0), v.OrgUnitID())
	assert.Empty(t, v.Permissions())
	assert.Empty(t, v.Roles())
	assert.Empty(t, v.DataScope())
	assert.Equal(t, "", v.TraceID())
	assert.True(t, v.HasPermission("update", "user"))
	assert.True(t, v.IsPlatformContext())
	assert.False(t, v.IsTenantContext())
	assert.True(t, v.IsSystemContext())

	ctx := NewSystemViewerContext(context.Background())
	got, ok := viewer.FromContext(ctx)
	assert.True(t, ok)
	assert.True(t, got.IsSystemContext())
}

func TestUserViewer(t *testing.T) {
	// 租户用户
	v := NewUserViewer(101, 7, 12, "trace-abc", identityV1.DataScope_SELF)
	assert.Equal(t, int64(101), v.UserID())
	assert.Equal(t, int64(7), v.TenantID())
	assert.Equal(t, int64(12), v.OrgUnitID())
	assert.Equal(t, "trace-abc", v.TraceID())
	assert.Empty(t, v.Permissions())
	assert.Empty(t, v.Roles())
	assert.Len(t, v.DataScope(), 1)
	assert.Equal(t, viewer.ScopeTypeSelf, v.DataScope()[0].ScopeType)
	assert.False(t, v.HasPermission("delete", "user"))
	assert.False(t, v.IsPlatformContext())
	assert.True(t, v.IsTenantContext())
	assert.False(t, v.IsSystemContext())
	assert.False(t, v.ShouldAudit())

	// 平台用户 + 自定义 DataScopes
	scopes := []viewer.DataScope{{ScopeType: viewer.ScopeTypeAll}}
	pv := NewUserViewerWithDataScopes(1, 0, 0, "trace-plat", scopes)
	assert.True(t, pv.IsPlatformContext())
	assert.False(t, pv.IsTenantContext())
	assert.Equal(t, scopes, pv.DataScope())
}

func TestConvertDataScope(t *testing.T) {
	assert.Equal(t, viewer.ScopeTypeAll, ConvertDataScope(identityV1.DataScope_ALL).ScopeType)
	assert.Equal(t, viewer.ScopeTypeUnit, ConvertDataScope(identityV1.DataScope_UNIT_ONLY).ScopeType)
	assert.Equal(t, viewer.ScopeTypeUnit, ConvertDataScope(identityV1.DataScope_UNIT_AND_CHILD).ScopeType)
	assert.Equal(t, viewer.ScopeTypeSelf, ConvertDataScope(identityV1.DataScope_SELF).ScopeType)
	assert.Equal(t, viewer.ScopeTypeNone, ConvertDataScope(identityV1.DataScope(999)).ScopeType)
}
