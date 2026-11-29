package client

import (
	"context"
	"strings"
	"testing"

	"github.com/go-kratos/kratos/v2/log"
	conf "github.com/tx7do/kratos-bootstrap/api/gen/go/conf/v1"
	"github.com/tx7do/kratos-bootstrap/bootstrap"

	"go-wind-uba/app/core/service/internal/data"
)

func newClientTestCtx(cfg *conf.Bootstrap) *bootstrap.Context {
	return bootstrap.NewContextWithParam(
		context.Background(), &conf.AppInfo{}, cfg, log.DefaultLogger,
	)
}

func withEngine(engine string) *conf.Bootstrap {
	return &conf.Bootstrap{Data: &conf.Data{OlapEngine: &engine}}
}

// TestOlapClientEngineRouting 验证两个 OLAP 客户端构造器按引擎路由:
// 非本引擎让位返回空实现;本引擎但配置段缺失时构造期快速失败(不拨号)。
func TestOlapClientEngineRouting(t *testing.T) {
	t.Cleanup(func() { data.UseClickHouse = false })

	// Doris 引擎(本测试二进制内首次应用生效):ClickHouse 客户端让位
	cli, conn, cleanup, err := NewClickHouseClient(newClientTestCtx(withEngine("doris")))
	if cli != nil || conn != nil || err != nil {
		t.Fatalf("doris engine: ClickHouse client should yield, got cli=%v conn=%v err=%v", cli, conn, err)
	}
	cleanup() // 空清理函数必须可安全调用

	// ClickHouse 路由生效后:Doris 客户端让位。
	// UseEngineFromCtx 已幂等锁定,后续场景直接操纵路由开关。
	data.UseClickHouse = true
	dcli, dcleanup, derr := NewDorisClient(newClientTestCtx(withEngine("clickhouse")))
	if dcli != nil || derr != nil {
		t.Fatalf("clickhouse engine: Doris client should yield, got cli=%v err=%v", dcli, derr)
	}
	dcleanup()

	// ClickHouse 路由但缺 clickhouse 配置段:构造期报配置错误
	_, _, _, chErr := NewClickHouseClient(newClientTestCtx(&conf.Bootstrap{Data: &conf.Data{}}))
	if chErr == nil || !strings.Contains(chErr.Error(), "clickhouse config is nil") {
		t.Fatalf("missing clickhouse section should fail fast with config error, got %v", chErr)
	}

	// Doris 路由但缺 doris 配置段:同样构造期报配置错误
	data.UseClickHouse = false
	_, dcleanup2, derr2 := NewDorisClient(newClientTestCtx(&conf.Bootstrap{Data: &conf.Data{}}))
	if derr2 == nil || !strings.Contains(derr2.Error(), "doris config is nil") {
		t.Fatalf("missing doris section should fail fast with config error, got %v", derr2)
	}
	dcleanup2()
}
