package clickhouse

import (
	"context"
	"os"
	"testing"
	"time"

	ubaV1 "go-wind-uba/api/gen/go/uba/service/v1"

	"github.com/go-kratos/kratos/v2/log"
	"github.com/stretchr/testify/assert"
	clickhouseCrud "github.com/tx7do/go-crud/clickhouse"
	"github.com/tx7do/go-utils/trans"
	conf "github.com/tx7do/kratos-bootstrap/api/gen/go/conf/v1"
	"github.com/tx7do/kratos-bootstrap/bootstrap"
	"google.golang.org/protobuf/types/known/timestamppb"
)

func newClickHouseTestClient() *clickhouseCrud.Client {
	addr := os.Getenv("UBA_TEST_CH_ADDR")
	if addr == "" {
		addr = "localhost:9000"
	}
	cli, err := clickhouseCrud.NewClient(
		clickhouseCrud.WithAddresses(addr),
		clickhouseCrud.WithDatabase("gw_uba"),
		clickhouseCrud.WithUsername("default"),
		clickhouseCrud.WithPassword("*Abcd123456"),
		clickhouseCrud.WithScheme("native"),
		// The native handshake waits on DialTimeout, not on the caller's context, so a port held by
		// another service would otherwise stall the skip below for clickhouse-go's 30s default.
		clickhouseCrud.WithDialTimeout(3*time.Second),
	)
	if err != nil {
		return nil
	}

	return cli
}

// requireClickHouse returns a connected client, or skips the test: these tests write to a live
// server and the CI runner has none. NewClient never dials, so the probe has to be explicit.
func requireClickHouse(t *testing.T) *clickhouseCrud.Client {
	t.Helper()

	db := newClickHouseTestClient()
	if db == nil {
		t.Fatal("failed to create clickhouse client")
	}
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()
	if err := db.CheckConnection(ctx); err != nil {
		t.Skipf("ClickHouse is not reachable (set UBA_TEST_CH_ADDR to override): %v", err)
	}
	return db
}

func TestEventsFactRepo(t *testing.T) {
	ctx := context.Background()

	db := requireClickHouse(t)

	cfg := &conf.Bootstrap{}

	bctx := bootstrap.NewContextWithParam(ctx, &conf.AppInfo{}, cfg, log.DefaultLogger)
	repo := NewEventsFactRepo(bctx, db)
	assert.NotNil(t, repo)

	event := &ubaV1.BehaviorEvent{
		EventId:       "test-event-uuid-001",
		TenantId:      1001,
		UserId:        1,
		DeviceId:      "device-001",
		AccountId:     "account-001",
		GlobalUserId:  "global-user-001",
		EventTime:     timestamppb.Now(),
		EventTs:       time.Now().UnixMilli(),
		ServerTime:    timestamppb.Now(),
		EventCategory: trans.Ptr("AUTH"),
		EventName:     "login",
		EventAction:   "success",
		ObjectType:    "page",
		ObjectId:      "page-001",
		ObjectName:    "首页",
		SessionId:     "session-001",
		SessionSeq:    1,
		Platform:      trans.Ptr("web"),
		Os:            trans.Ptr("Windows"),
		AppVersion:    trans.Ptr("1.0.0"),
		Channel:       trans.Ptr("official"),
		Ip:            trans.Ptr("127.0.0.1"),
		IpCity:        trans.Ptr("北京"),
		Country:       trans.Ptr("CN"),
		Network:       trans.Ptr("WiFi"),
		Geo:           trans.Ptr("39.9042,116.4074"),
		UserAgent:     trans.Ptr("Mozilla/5.0"),
		Referer:       trans.Ptr("https://example.com"),
		Context: map[string]string{
			"key1": "value1",
			"key2": "value2",
			"key3": "value3",
		},
		Metrics: map[string]float64{
			"metric1": 1.23,
			"metric2": 4.56,
			"metric3": 7.89,
		},
		Properties: map[string]string{
			"prop1": "value1",
			"prop2": "value2",
			"prop3": "value3",
		},
		OpResult:  trans.Ptr("success"),
		RiskLevel: trans.Ptr("critical"),
	}
	err := repo.Create(ctx, event)
	assert.Nil(t, err)
}
