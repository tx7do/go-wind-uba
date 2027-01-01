package doris

import (
	"context"
	"os"
	"testing"
	"time"

	"github.com/go-kratos/kratos/v2/log"
	"github.com/stretchr/testify/assert"
	paginationV1 "github.com/tx7do/go-crud/api/gen/go/pagination/v1"
	dorisCrud "github.com/tx7do/go-crud/doris"
	"github.com/tx7do/go-utils/trans"
	conf "github.com/tx7do/kratos-bootstrap/api/gen/go/conf/v1"
	"github.com/tx7do/kratos-bootstrap/bootstrap"
	"google.golang.org/protobuf/types/known/timestamppb"

	ubaV1 "go-wind-uba/api/gen/go/uba/service/v1"
)

func newDorisTestClient() (*dorisCrud.Client, error) {
	dsn := os.Getenv("UBA_TEST_DORIS_DSN")
	if dsn == "" {
		// timeout caps the dial inside NewClient's Ping, so an unroutable host cannot hang the run.
		dsn = "root:@tcp(localhost:9030)/gw_uba?charset=utf8mb4&parseTime=True&loc=Local&timeout=3s"
	}
	return dorisCrud.NewClient(dorisCrud.WithDSN(dsn))
}

// requireDoris returns a connected client, or skips the test: these tests write to a live
// server and the CI runner has none. NewClient pings before returning, so an error here means
// nothing answered.
func requireDoris(t *testing.T) *dorisCrud.Client {
	t.Helper()

	db, err := newDorisTestClient()
	if err != nil {
		t.Skipf("Doris is not reachable (set UBA_TEST_DORIS_DSN to override): %v", err)
	}
	return db
}

func TestEventsFactRepo_Create(t *testing.T) {
	ctx := context.Background()

	db := requireDoris(t)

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

func TestEventsFactRepo_List(t *testing.T) {
	ctx := context.Background()

	db := requireDoris(t)

	cfg := &conf.Bootstrap{}

	bctx := bootstrap.NewContextWithParam(ctx, &conf.AppInfo{}, cfg, log.DefaultLogger)
	repo := NewEventsFactRepo(bctx, db)
	assert.NotNil(t, repo)

	resp, err := repo.List(ctx, &paginationV1.PagingRequest{
		NoPaging: trans.Bool(false),
	})
	assert.Nil(t, err)
	assert.NotNil(t, resp)
	t.Logf("total: %d", resp.Total)
	for i, item := range resp.Items {
		t.Logf("item %d: %+v", i, item)
	}
}
