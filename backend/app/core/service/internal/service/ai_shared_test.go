package service

import (
	"context"
	"testing"

	"github.com/stretchr/testify/assert"
	"github.com/tx7do/go-crud/viewer"

	aiV1 "go-wind-uba/api/gen/go/ai/service/v1"
	aiprovider "go-wind-uba/app/core/service/internal/data/ent/aiprovider"
	appViewer "go-wind-uba/pkg/entgo/viewer"
	identityV1 "go-wind-uba/api/gen/go/identity/service/v1"
)

func TestViewerUserIDFromContext(t *testing.T) {
	uid, ok := viewerUserIDFromContext(context.Background())
	assert.False(t, ok)
	assert.Equal(t, int64(0), uid)

	sysCtx := appViewer.NewSystemViewerContext(context.Background())
	uid, ok = viewerUserIDFromContext(sysCtx)
	assert.False(t, ok)
	assert.Equal(t, int64(0), uid)

	userCtx := viewer.WithContext(context.Background(), appViewer.NewUserViewer(42, 1, 2, "tr", identityV1.DataScope_ALL))
	uid, ok = viewerUserIDFromContext(userCtx)
	assert.True(t, ok)
	assert.Equal(t, int64(42), uid)
}

func TestModelTypeToProtoInt(t *testing.T) {
	assert.Equal(t, int32(aiV1.AiProvider_MODEL_TYPE_UNSPECIFIED), modelTypeToProtoInt(nil))
	local := aiprovider.ModelTypeLOCAL
	assert.Equal(t, int32(aiV1.AiProvider_LOCAL), modelTypeToProtoInt(&local))
	cloud := aiprovider.ModelTypeCLOUD
	assert.Equal(t, int32(aiV1.AiProvider_CLOUD), modelTypeToProtoInt(&cloud))
	unknown := aiprovider.ModelType("UNKNOWN")
	assert.Equal(t, int32(aiV1.AiProvider_MODEL_TYPE_UNSPECIFIED), modelTypeToProtoInt(&unknown))
}

func TestLangNameAndPtrHelpers(t *testing.T) {
	assert.Equal(t, "English", langName("en"))
	assert.Equal(t, "English", langName("en-US"))
	assert.Equal(t, "中文", langName("zh-CN"))
	assert.Equal(t, "中文", langName(""))

	s := "hello"
	empty := ""
	assert.Equal(t, "def", ptrStrOr(nil, "def"))
	assert.Equal(t, "def", ptrStrOr(&empty, "def"))
	assert.Equal(t, "hello", ptrStrOr(&s, "def"))

	n := 9
	assert.Equal(t, 5, ptrIntOr(nil, 5))
	assert.Equal(t, 9, ptrIntOr(&n, 5))
}
