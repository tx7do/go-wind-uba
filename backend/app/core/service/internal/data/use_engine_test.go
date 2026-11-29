package data

import (
	"context"
	"testing"

	"github.com/go-kratos/kratos/v2/log"
	conf "github.com/tx7do/kratos-bootstrap/api/gen/go/conf/v1"
	"github.com/tx7do/kratos-bootstrap/bootstrap"
)

func newEngineTestCtx(engine string) *bootstrap.Context {
	return bootstrap.NewContextWithParam(
		context.Background(),
		&conf.AppInfo{}, &conf.Bootstrap{
			Data: &conf.Data{OlapEngine: &engine},
		},
		log.DefaultLogger,
	)
}

// resetEngineSwitch 复位包级路由状态,保证用例间互不污染。
func resetEngineSwitch() {
	UseClickHouse = false
	useEngineApplied = false
}

func TestUseEngineFromCtx(t *testing.T) {
	t.Cleanup(resetEngineSwitch)

	// clickhouse:置位
	resetEngineSwitch()
	UseEngineFromCtx(newEngineTestCtx("clickhouse"))
	if !UseClickHouse {
		t.Fatal("UseClickHouse = false, want true")
	}

	// 幂等:二次调用不改变已生效的开关
	UseEngineFromCtx(newEngineTestCtx("doris"))
	if !UseClickHouse {
		t.Fatal("second apply changed switch, want idempotent")
	}

	// 重置后 doris:复位
	resetEngineSwitch()
	UseClickHouse = true
	UseEngineFromCtx(newEngineTestCtx("doris"))
	if UseClickHouse {
		t.Fatal("UseClickHouse = true, want false after doris")
	}

	// 缺省(空值):回退 Doris
	resetEngineSwitch()
	UseClickHouse = true
	UseEngineFromCtx(newEngineTestCtx(""))
	if UseClickHouse {
		t.Fatal("UseClickHouse = true, want false on empty config")
	}
}

// TestUseEngineFromCtxValues 引擎取值解析:大小写不敏感、容忍首尾空白,非法值回退 Doris。
func TestUseEngineFromCtxValues(t *testing.T) {
	t.Cleanup(resetEngineSwitch)

	cases := []struct {
		engine      string
		wantCH      bool
		description string
	}{
		{"doris", false, "doris"},
		{"DORIS", false, "大小写不敏感的 doris"},
		{"clickhouse", true, "clickhouse"},
		{"ClickHouse", true, "大小写不敏感的 clickhouse"},
		{"CLICKHOUSE", true, "全大写 clickhouse"},
		{" clickhouse ", true, "带首尾空白的 clickhouse"},
		{"", false, "空值回退 Doris"},
		{"mysql", false, "非法引擎值回退 Doris"},
		{"clickhouse;", false, "非法注入形态回退 Doris"},
	}
	for _, tc := range cases {
		resetEngineSwitch()
		UseEngineFromCtx(newEngineTestCtx(tc.engine))
		if UseClickHouse != tc.wantCH {
			t.Fatalf("%s: UseClickHouse = %v, want %v", tc.description, UseClickHouse, tc.wantCH)
		}
		if !useEngineApplied {
			t.Fatalf("%s: 合法配置调用后未置幂等开关", tc.description)
		}
	}
}

// TestUseEngineFromCtxNilSafety nil 输入不 panic、不误锁幂等开关。
func TestUseEngineFromCtxNilSafety(t *testing.T) {
	t.Cleanup(resetEngineSwitch)

	// nil ctx:完全无副作用
	resetEngineSwitch()
	UseEngineFromCtx(nil)
	if useEngineApplied || UseClickHouse {
		t.Fatal("nil ctx should be a no-op, got side effects")
	}

	// cfg 为 nil:同样无副作用,幂等开关保持未锁
	resetEngineSwitch()
	UseEngineFromCtx(bootstrap.NewContextWithParam(
		context.Background(), &conf.AppInfo{}, nil, log.DefaultLogger,
	))
	if useEngineApplied || UseClickHouse {
		t.Fatal("nil config should be a no-op, got side effects")
	}

	// Data 段缺失:GetData() nil 安全,回退 Doris,但视为已应用
	resetEngineSwitch()
	UseClickHouse = true
	UseEngineFromCtx(bootstrap.NewContextWithParam(
		context.Background(), &conf.AppInfo{}, &conf.Bootstrap{}, log.DefaultLogger,
	))
	if UseClickHouse {
		t.Fatal("missing data section should fall back to Doris")
	}
	if !useEngineApplied {
		t.Fatal("valid config should mark engine applied")
	}
}
