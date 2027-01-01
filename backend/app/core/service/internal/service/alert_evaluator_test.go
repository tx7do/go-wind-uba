package service

import (
	"context"
	"errors"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	ubaV1 "go-wind-uba/api/gen/go/uba/service/v1"
	"go-wind-uba/app/core/service/internal/data/ent"
)

type mockTrendAnalytics struct {
	resp    *ubaV1.EventTrendResponse
	err     error
	lastReq *ubaV1.EventTrendRequest
}

func (m *mockTrendAnalytics) EventTrend(_ context.Context, req *ubaV1.EventTrendRequest) (*ubaV1.EventTrendResponse, error) {
	m.lastReq = req
	if m.err != nil {
		return nil, m.err
	}
	return m.resp, nil
}

func TestCompareThresholdAndText(t *testing.T) {
	assert.True(t, compareThreshold(10, "GT", 5))
	assert.False(t, compareThreshold(5, "GT", 5))
	assert.True(t, compareThreshold(5, "GTE", 5))
	assert.True(t, compareThreshold(4, "LT", 5))
	assert.False(t, compareThreshold(5, "LT", 5))
	assert.True(t, compareThreshold(5, "LTE", 5))
	assert.True(t, compareThreshold(10, "UNKNOWN", 5))

	assert.Equal(t, ">", comparisonText("GT"))
	assert.Equal(t, ">=", comparisonText("GTE"))
	assert.Equal(t, "<", comparisonText("LT"))
	assert.Equal(t, "<=", comparisonText("LTE"))
	assert.Equal(t, ">", comparisonText("OTHER"))
}

func TestDerefHelpers(t *testing.T) {
	assert.Equal(t, "", derefStr(nil))
	s := "abc"
	assert.Equal(t, "abc", derefStr(&s))

	assert.Equal(t, int64(0), derefU32(nil))
	n := int64(42)
	assert.Equal(t, int64(42), derefU32(&n))
}

func TestAlertEvaluatorEvaluateRule_MockTrend(t *testing.T) {
	mock := &mockTrendAnalytics{
		resp: &ubaV1.EventTrendResponse{Total: 120},
	}
	ev := &AlertEvaluator{trend: mock}
	now := time.Date(2027, 1, 1, 10, 0, 0, 0, time.UTC)
	appID := int64(7)
	eventName := "pay_success"

	val, hit, err := ev.evaluateRule(context.Background(), &ent.AlertRule{
		AppID:         &appID,
		EventName:     &eventName,
		WindowMinutes: 0, // 回落 1 小时
		Comparison:    "GTE",
		Threshold:     100,
	}, now)
	require.NoError(t, err)
	assert.Equal(t, float64(120), val)
	assert.True(t, hit)
	assert.Equal(t, ubaV1.AnalyticsGranularity_HOUR, mock.lastReq.GetGranularity())
	assert.Equal(t, int64(7), mock.lastReq.GetAppId())
	assert.Equal(t, "pay_success", mock.lastReq.GetEventName())

	// >= 24h 使用 DAY 粒度
	val, hit, err = ev.evaluateRule(context.Background(), &ent.AlertRule{
		WindowMinutes: 24 * 60,
		Comparison:    "LT",
		Threshold:     100,
	}, now)
	require.NoError(t, err)
	assert.Equal(t, float64(120), val)
	assert.False(t, hit)
	assert.Equal(t, ubaV1.AnalyticsGranularity_DAY, mock.lastReq.GetGranularity())

	// 下游错误透传
	mock.err = errors.New("olap timeout")
	_, _, err = ev.evaluateRule(context.Background(), &ent.AlertRule{WindowMinutes: 60}, now)
	assert.EqualError(t, err, "olap timeout")
}
