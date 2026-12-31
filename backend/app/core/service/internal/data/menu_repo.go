package data

import (
	"context"
	"encoding/json"
	"fmt"
	"strings"
	"time"

	"entgo.io/ent/dialect/sql"
	"github.com/go-kratos/kratos/v2/log"
	"github.com/tx7do/kratos-bootstrap/bootstrap"

	"github.com/tx7do/go-utils/copierutil"
	"github.com/tx7do/go-utils/mapper"

	paginationV1 "github.com/tx7do/go-crud/api/gen/go/pagination/v1"
	entCrud "github.com/tx7do/go-crud/entgo"
	"github.com/tx7do/go-crud/pagination"

	"go-wind-uba/app/core/service/internal/data/ent"
	"go-wind-uba/app/core/service/internal/data/ent/menu"
	"go-wind-uba/app/core/service/internal/data/ent/predicate"

	resourceV1 "go-wind-uba/api/gen/go/resource/service/v1"
)

type MenuRepo struct {
	entClient *entCrud.EntClient[*ent.Client]
	log       *log.Helper

	mapper          *mapper.CopierMapper[resourceV1.Menu, ent.Menu]
	statusConverter *mapper.EnumTypeConverter[resourceV1.Menu_Status, menu.Status]
	typeConverter   *mapper.EnumTypeConverter[resourceV1.Menu_Type, menu.Type]

	repository *entCrud.Repository[
		ent.MenuQuery, ent.MenuSelect,
		ent.MenuCreate, ent.MenuCreateBulk,
		ent.MenuUpdate, ent.MenuUpdateOne,
		ent.MenuDelete,
		predicate.Menu,
		resourceV1.Menu, ent.Menu,
	]
}

func NewMenuRepo(ctx *bootstrap.Context, entClient *entCrud.EntClient[*ent.Client]) *MenuRepo {
	repo := &MenuRepo{
		log:             ctx.NewLoggerHelper("menu/repo/core-service"),
		entClient:       entClient,
		mapper:          mapper.NewCopierMapper[resourceV1.Menu, ent.Menu](),
		statusConverter: mapper.NewEnumTypeConverter[resourceV1.Menu_Status, menu.Status](resourceV1.Menu_Status_name, resourceV1.Menu_Status_value),
		typeConverter:   mapper.NewEnumTypeConverter[resourceV1.Menu_Type, menu.Type](resourceV1.Menu_Type_name, resourceV1.Menu_Type_value),
	}

	repo.init()

	return repo
}

func (r *MenuRepo) init() {
	r.repository = entCrud.NewRepository[
		ent.MenuQuery, ent.MenuSelect,
		ent.MenuCreate, ent.MenuCreateBulk,
		ent.MenuUpdate, ent.MenuUpdateOne,
		ent.MenuDelete,
		predicate.Menu,
		resourceV1.Menu, ent.Menu,
	](r.mapper)

	r.mapper.AppendConverters(copierutil.NewTimeStringConverterPair())
	r.mapper.AppendConverters(copierutil.NewTimeTimestamppbConverterPair())

	r.mapper.AppendConverters(r.statusConverter.NewConverterPair())
	r.mapper.AppendConverters(r.typeConverter.NewConverterPair())
}

func (r *MenuRepo) Count(ctx context.Context, whereCond []func(s *sql.Selector)) (int, error) {
	builder := r.entClient.Client().Menu.Query()
	if len(whereCond) != 0 {
		builder.Modify(whereCond...)
	}

	count, err := builder.Count(ctx)
	if err != nil {
		r.log.Errorf("query count failed: %s", err.Error())
		return 0, resourceV1.ErrorInternalServerError("query count failed")
	}

	return count, nil
}

func (r *MenuRepo) CountWithPaging(ctx context.Context, req *paginationV1.PagingRequest) (*resourceV1.CountMenuResponse, error) {
	var whereSelectors []func(s *sql.Selector)
	if req != nil {
		builder := r.entClient.Client().Menu.Query()

		var err error
		whereSelectors, _, err = r.repository.BuildListSelectorWithPaging(builder, req)
		if err != nil {
			r.log.Errorf("parse count param error [%s]", err.Error())
			return nil, resourceV1.ErrorBadRequest("invalid query parameter")
		}
	}

	count, err := r.Count(ctx, whereSelectors)
	if err != nil {
		return nil, err
	}

	return &resourceV1.CountMenuResponse{
		Count: int64(count),
	}, nil
}

func (r *MenuRepo) buildMenuTree(items []*resourceV1.Menu, parentId int64) []*resourceV1.Menu {
	var tree []*resourceV1.Menu
	for _, item := range items {
		if item.GetParentId() == parentId {
			// 递归查找子节点
			children := r.buildMenuTree(items, item.GetId())
			item.Children = children
			tree = append(tree, item)
		}
	}
	return tree
}

func (r *MenuRepo) List(ctx context.Context, req *paginationV1.PagingRequest, treeTravel bool) (*resourceV1.ListMenuResponse, error) {
	if req == nil {
		return nil, resourceV1.ErrorBadRequest("invalid parameter")
	}

	builder := r.entClient.Client().Menu.Query()

	whereSelectors, _, err := r.repository.BuildListSelectorWithPaging(builder, req)
	if err != nil {
		r.log.Errorf("parse list param error [%s]", err.Error())
		return nil, resourceV1.ErrorBadRequest("invalid query parameter")
	}

	entities, err := builder.All(ctx)
	if err != nil {
		r.log.Errorf("query menu list failed: %s", err.Error())
		return nil, resourceV1.ErrorInternalServerError("query menu list failed")
	}

	// 转换所有实体为 DTO
	dtos := make([]*resourceV1.Menu, 0, len(entities))
	for _, entity := range entities {
		dto := r.mapper.ToDTO(entity)
		dtos = append(dtos, dto)
	}

	// 构建树形结构
	if treeTravel {
		dtos = pagination.BuildTree(
			dtos,
			func(node *resourceV1.Menu) *int64 { return node.Id },
			func(node *resourceV1.Menu) *int64 { return node.ParentId },
			func(node *resourceV1.Menu) *[]*resourceV1.Menu { return &node.Children },
		)
	}

	count, err := r.Count(ctx, whereSelectors)
	if err != nil {
		return nil, err
	}

	return &resourceV1.ListMenuResponse{
		Total: int64(count),
		Items: dtos,
	}, nil
}

func (r *MenuRepo) IsExist(ctx context.Context, id int64) (bool, error) {
	exist, err := r.entClient.Client().Menu.Query().
		Where(menu.IDEQ(id)).
		Exist(ctx)
	if err != nil {
		r.log.Errorf("query exist failed: %s", err.Error())
		return false, resourceV1.ErrorInternalServerError("query exist failed")
	}
	return exist, nil
}

func (r *MenuRepo) Get(ctx context.Context, req *resourceV1.GetMenuRequest) (*resourceV1.Menu, error) {
	if req == nil {
		return nil, resourceV1.ErrorBadRequest("invalid parameter")
	}

	builder := r.entClient.Client().Menu.Query()

	var whereCond []func(s *sql.Selector)
	switch req.QueryBy.(type) {
	default:
	case *resourceV1.GetMenuRequest_Id:
		whereCond = append(whereCond, menu.IDEQ(req.GetId()))
	}

	dto, err := r.repository.Get(ctx, builder, req.GetViewMask(), whereCond...)
	if err != nil {
		return nil, err
	}

	return dto, err
}

func (r *MenuRepo) Create(ctx context.Context, req *resourceV1.CreateMenuRequest) error {
	if req == nil || req.Data == nil {
		return resourceV1.ErrorBadRequest("invalid parameter")
	}

	builder := r.entClient.Client().Menu.Create().
		SetNillableType(r.typeConverter.ToEntity(req.Data.Type)).
		SetNillablePath(req.Data.Path).
		SetNillableRedirect(req.Data.Redirect).
		SetNillableAlias(req.Data.Alias).
		SetNillableName(req.Data.Name).
		SetNillableComponent(req.Data.Component).
		SetNillableStatus(r.statusConverter.ToEntity(req.Data.Status)).
		SetNillableCreatedBy(req.Data.CreatedBy).
		SetCreatedAt(time.Now())

	// parent_id=0 表示挂根节点；proto optional 会把显式 0 当作"已设置"，
	// SetParentID(0) 指向不存在的行触发自引用外键违约，必须按无父级处理。
	if req.Data.ParentId != nil && *req.Data.ParentId > 0 {
		builder.SetParentID(*req.Data.ParentId)
	}

	if req.Data.Meta != nil {
		builder.SetMeta(req.Data.Meta)
	}

	if req.Data.Id != nil {
		builder.SetID(req.GetData().GetId())
	}

	if err := builder.Exec(ctx); err != nil {
		r.log.Errorf("insert menu failed: %s", err.Error())
		return resourceV1.ErrorInternalServerError("insert menu failed")
	}

	return nil
}

func (r *MenuRepo) Update(ctx context.Context, req *resourceV1.UpdateMenuRequest) error {
	if req == nil || req.Data == nil {
		return resourceV1.ErrorBadRequest("invalid parameter")
	}

	// 如果不存在则创建
	if req.GetAllowMissing() {
		exist, err := r.IsExist(ctx, req.GetId())
		if err != nil {
			return err
		}
		if !exist {
			createReq := &resourceV1.CreateMenuRequest{Data: req.Data}
			createReq.Data.CreatedBy = createReq.Data.UpdatedBy
			createReq.Data.UpdatedBy = nil
			return r.Create(ctx, createReq)
		}
	}

	var metaPaths []string
	if req.UpdateMask != nil {
		for _, v := range req.UpdateMask.GetPaths() {
			if strings.HasPrefix(v, "meta.") {
				metaPaths = append(metaPaths, strings.SplitAfter(v, "meta.")[1])
			}
		}
	}

	builder := r.entClient.Client().Menu.Update()
	err := r.repository.UpdateX(ctx, builder, req.Data, req.GetUpdateMask(),
		func(dto *resourceV1.Menu) {
			builder.
				SetNillableType(r.typeConverter.ToEntity(req.Data.Type)).
				SetNillablePath(req.Data.Path).
				SetNillableRedirect(req.Data.Redirect).
				SetNillableAlias(req.Data.Alias).
				SetNillableName(req.Data.Name).
				SetNillableComponent(req.Data.Component).
				SetNillableStatus(r.statusConverter.ToEntity(req.Data.Status)).
				SetNillableUpdatedBy(req.Data.UpdatedBy).
				SetUpdatedAt(time.Now())

			// parent_id=0 同 Create：按无父级处理，避免自引用外键违约
			if req.Data.ParentId != nil && *req.Data.ParentId > 0 {
				builder.SetParentID(*req.Data.ParentId)
			}

			if req.Data.Meta != nil {
				r.updateMetaField(builder, req.Data.Meta, metaPaths)
			}
		},
		func(s *sql.Selector) {
			s.Where(sql.EQ(menu.FieldID, req.GetId()))
		},
	)

	return err
}

// allowedMenuMetaFields 允许通过 update_mask 局部更新的 MenuMeta jsonb 键白名单，
// 防止客户端通过恶意 update_mask 注入任意 JSON 键或 SQL 片段。
var allowedMenuMetaFields = map[string]struct{}{
	"activeIcon": {}, "activePath": {}, "affixTab": {}, "affixTabOrder": {},
	"authority": {}, "badge": {}, "badgeType": {}, "badgeVariants": {},
	"hideChildrenInMenu": {}, "hideInBreadcrumb": {}, "hideInMenu": {}, "hideInTab": {},
	"icon": {}, "iframeSrc": {}, "ignoreAccess": {}, "keepAlive": {},
	"link": {}, "loaded": {}, "maxNumOfOpenTab": {}, "menuVisibleWithForbidden": {},
	"openInNewWindow": {}, "order": {}, "title": {},
}

func (r *MenuRepo) updateMetaField(builder *ent.MenuUpdate, meta *resourceV1.MenuMeta, metaPaths []string) {
	if meta == nil || len(metaPaths) == 0 {
		return
	}

	patch := make(map[string]any, len(metaPaths))
	rawJSON, err := json.Marshal(meta)
	if err != nil {
		r.log.Errorf("marshal menu meta failed: %v", err)
		return
	}
	var metaMap map[string]any
	if err = json.Unmarshal(rawJSON, &metaMap); err != nil {
		r.log.Errorf("unmarshal menu meta failed: %v", err)
		return
	}
	for _, rawPath := range metaPaths {
		key := strings.TrimSpace(rawPath)
		if _, ok := allowedMenuMetaFields[key]; !ok {
			continue
		}
		if val, exists := metaMap[key]; exists {
			patch[key] = val
		} else {
			patch[key] = nil
		}
	}
	if len(patch) == 0 {
		return
	}
	patchBytes, err := json.Marshal(patch)
	if err != nil {
		r.log.Errorf("marshal menu meta patch failed: %v", err)
		return
	}
	builder.Modify(func(u *sql.UpdateBuilder) {
		u.Set(menu.FieldMeta, sql.ExprFunc(func(b *sql.Builder) {
			b.WriteString(fmt.Sprintf(`COALESCE("%s", '{}'::jsonb) || `, menu.FieldMeta))
			b.Arg(string(patchBytes))
			b.WriteString("::jsonb")
		}))
	})
}

func (r *MenuRepo) Delete(ctx context.Context, req *resourceV1.DeleteMenuRequest) error {
	if req == nil {
		return resourceV1.ErrorBadRequest("invalid parameter")
	}

	childrenIds, err := entCrud.QueryAllChildrenIds64(ctx, r.entClient, "sys_menus", req.GetId())
	if err != nil {
		r.log.Errorf("query child menus failed: %s", err.Error())
		return resourceV1.ErrorInternalServerError("query child menus failed")
	}
	childrenIds = append(childrenIds, req.GetId())

	//r.log.Info("menu childrenIds to delete: ", childrenIds)

	var ids []any
	for _, id := range childrenIds {
		ids = append(ids, id)
	}

	builder := r.entClient.Client().Menu.Delete()

	_, err = r.repository.Delete(ctx, builder, func(s *sql.Selector) {
		s.Where(sql.In(menu.FieldID, ids...))
	})
	if err != nil {
		r.log.Errorf("delete menu failed: %s", err.Error())
		return resourceV1.ErrorInternalServerError("delete menu failed")
	}

	return nil
}
