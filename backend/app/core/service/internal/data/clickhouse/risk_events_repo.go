package clickhouse

import (
	"context"
	"strings"

	"github.com/go-kratos/kratos/v2/log"
	"github.com/jinzhu/copier"
	paginationV1 "github.com/tx7do/go-crud/api/gen/go/pagination/v1"
	clickhouseCrud "github.com/tx7do/go-crud/clickhouse"
	"github.com/tx7do/go-utils/copierutil"
	"github.com/tx7do/go-utils/mapper"
	"github.com/tx7do/kratos-bootstrap/bootstrap"

	"go-wind-uba/app/core/service/internal/data/clickhouse/schema"

	ubaV1 "go-wind-uba/api/gen/go/uba/service/v1"
)

type RiskEventsRepo struct {
	db         *clickhouseCrud.Client
	log        *log.Helper
	tableName  string
	mapper     *mapper.CopierMapper[ubaV1.RiskEvent, schema.RiskEvents]
	repository *clickhouseCrud.Repository[ubaV1.RiskEvent, schema.RiskEvents]

	riskEventStatusConverter *mapper.EnumTypeConverter[ubaV1.RiskEvent_Status, string]
}

func NewRiskEventsRepo(
	ctx *bootstrap.Context,
	db *clickhouseCrud.Client,
) *RiskEventsRepo {
	repo := &RiskEventsRepo{
		log:       ctx.NewLoggerHelper("risk-events/ck/repo/core-service"),
		db:        db,
		tableName: "risk_events",
		mapper:    mapper.NewCopierMapper[ubaV1.RiskEvent, schema.RiskEvents](),
		riskEventStatusConverter: mapper.NewEnumTypeConverter[ubaV1.RiskEvent_Status, string](
			ubaV1.RiskEvent_Status_name, ubaV1.RiskEvent_Status_value,
		),
	}
	repo.init()
	return repo
}

func (r *RiskEventsRepo) init() {
	r.repository = clickhouseCrud.NewRepository[ubaV1.RiskEvent, schema.RiskEvents](
		r.db,
		r.mapper,
		r.tableName,
		r.log,
	)

	r.mapper.AppendConverters(copierutil.NewTimeStringConverterPair())
	r.mapper.AppendConverters(copierutil.NewTimeTimestamppbConverterPair())

	r.mapper.AppendConverters(r.riskEventStatusConverter.NewConverterPair())
	r.mapper.AppendConverters([]copier.TypeConverter{
		{
			SrcType: (*string)(nil),
			DstType: (*ubaV1.RiskEvent_Status)(nil),
			Fn: func(src interface{}) (interface{}, error) {
				sp, ok := src.(*string)
				if !ok || sp == nil || *sp == "" {
					return (*ubaV1.RiskEvent_Status)(nil), nil
				}
				upper := strings.ToUpper(strings.TrimSpace(*sp))
				if v, exists := ubaV1.RiskEvent_Status_value[upper]; exists {
					e := ubaV1.RiskEvent_Status(v)
					return &e, nil
				}
				if v, exists := ubaV1.RiskEvent_Status_value["RISK_EVENT_STATUS_"+upper]; exists {
					e := ubaV1.RiskEvent_Status(v)
					return &e, nil
				}
				e := ubaV1.RiskEvent_RISK_EVENT_STATUS_UNSPECIFIED
				return &e, nil
			},
		},
		{
			SrcType: "",
			DstType: (*ubaV1.RiskEvent_Status)(nil),
			Fn: func(src interface{}) (interface{}, error) {
				s, ok := src.(string)
				if !ok || s == "" {
					return (*ubaV1.RiskEvent_Status)(nil), nil
				}
				upper := strings.ToUpper(strings.TrimSpace(s))
				if v, exists := ubaV1.RiskEvent_Status_value[upper]; exists {
					e := ubaV1.RiskEvent_Status(v)
					return &e, nil
				}
				if v, exists := ubaV1.RiskEvent_Status_value["RISK_EVENT_STATUS_"+upper]; exists {
					e := ubaV1.RiskEvent_Status(v)
					return &e, nil
				}
				e := ubaV1.RiskEvent_RISK_EVENT_STATUS_UNSPECIFIED
				return &e, nil
			},
		},
	})
}

func (r *RiskEventsRepo) Create(ctx context.Context, dto *ubaV1.RiskEvent) error {
	if dto == nil {
		return ubaV1.ErrorBadRequest("request data is required")
	}
	entity := r.mapper.ToEntity(dto)
	if err := r.db.Insert(ctx, r.tableName, entity); err != nil {
		r.log.Errorf("failed to insert risk event data: %v", err)
		return ubaV1.ErrorInternalServerError("failed to insert risk event data")
	}
	return nil
}

func (r *RiskEventsRepo) BatchCreate(ctx context.Context, dtos []*ubaV1.RiskEvent) error {
	if len(dtos) == 0 {
		return ubaV1.ErrorBadRequest("request dtos is required")
	}
	var entities []any
	for _, dto := range dtos {
		entity := r.mapper.ToEntity(dto)
		entities = append(entities, entity)
	}
	if err := r.db.BatchInsert(ctx, r.tableName, entities); err != nil {
		r.log.Errorf("failed to batch insert risk event entities: %v", err)
		return ubaV1.ErrorInternalServerError("failed to batch insert risk event entities")
	}
	return nil
}

func (r *RiskEventsRepo) List(ctx context.Context, req *paginationV1.PagingRequest) (*ubaV1.ListRiskEventResponse, error) {
	result, err := r.repository.ListWithPaging(ctx, req)
	if err != nil {
		r.log.Errorf("failed to list risk events data: %v", err)
		return nil, ubaV1.ErrorInternalServerError("failed to list risk events data")
	}
	return &ubaV1.ListRiskEventResponse{
		Items: result.Items,
		Total: int64(result.Total),
	}, nil
}

// Get 按风险事件 ID（risk_event_id，字符串）查询单条风险事件。
// 注意：表的主键是 risk_event_id（Snowflake 字符串），而非自增数字 ID，
// 故此处用 risk_event_id 精确匹配，并返回未命中标记（nil, nil）由上层转 NotFound。
func (r *RiskEventsRepo) Get(ctx context.Context, riskEventID string) (*ubaV1.RiskEvent, error) {
	if riskEventID == "" {
		return nil, ubaV1.ErrorBadRequest("risk event id is required")
	}
	q := "SELECT * FROM " + r.tableName + " WHERE risk_event_id = ? LIMIT 1"

	var rawResults []any
	creator := func() any {
		var e schema.RiskEvents
		return &e
	}
	if err := r.db.Query(ctx, creator, &rawResults, q, riskEventID); err != nil {
		r.log.Errorf("failed to get risk event data: %v", err)
		return nil, ubaV1.ErrorInternalServerError("failed to get risk event data")
	}
	if len(rawResults) == 0 {
		return nil, nil
	}
	if ptr, ok := rawResults[0].(*schema.RiskEvents); ok {
		return r.mapper.ToDTO(ptr), nil
	}
	r.log.Errorf("unexpected result type")
	return nil, ubaV1.ErrorInternalServerError("unexpected result type")
}
