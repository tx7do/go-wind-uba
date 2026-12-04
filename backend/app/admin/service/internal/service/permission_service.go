package service

import (
	"context"
	"sort"
	"strconv"

	"github.com/go-kratos/kratos/v2/log"
	"github.com/tx7do/kratos-bootstrap/bootstrap"
	"google.golang.org/protobuf/types/known/emptypb"

	paginationV1 "github.com/tx7do/go-crud/api/gen/go/pagination/v1"
	"github.com/tx7do/go-crud/pagination"
	"github.com/tx7do/go-crud/pagination/filter"

	"github.com/tx7do/go-utils/sliceutil"
	"github.com/tx7do/go-utils/trans"

	adminV1 "go-wind-uba/api/gen/go/admin/service/v1"
	permissionV1 "go-wind-uba/api/gen/go/permission/service/v1"
	resourceV1 "go-wind-uba/api/gen/go/resource/service/v1"

	"go-wind-uba/pkg/constants"
	appViewer "go-wind-uba/pkg/entgo/viewer"
	"go-wind-uba/pkg/middleware/auth"
	"go-wind-uba/pkg/utils/converter"
)

type PermissionService struct {
	adminV1.PermissionServiceHTTPServer

	log *log.Helper

	permissionServiceClient      permissionV1.PermissionServiceClient
	permissionGroupServiceClient permissionV1.PermissionGroupServiceClient

	roleServiceClient permissionV1.RoleServiceClient

	apiServiceClient  resourceV1.ApiServiceClient
	menuServiceClient resourceV1.MenuServiceClient

	menuPermissionConverter *converter.MenuPermissionConverter
	apiPermissionConverter  *converter.ApiPermissionConverter
}

func NewPermissionService(
	ctx *bootstrap.Context,
	permissionServiceClient permissionV1.PermissionServiceClient,
	permissionGroupServiceClient permissionV1.PermissionGroupServiceClient,
	roleServiceClient permissionV1.RoleServiceClient,
	apiServiceClient resourceV1.ApiServiceClient,
	menuServiceClient resourceV1.MenuServiceClient,
) *PermissionService {
	svc := &PermissionService{
		log: ctx.NewLoggerHelper("permission/service/admin-service"),

		permissionServiceClient:      permissionServiceClient,
		permissionGroupServiceClient: permissionGroupServiceClient,
		roleServiceClient:            roleServiceClient,
		apiServiceClient:             apiServiceClient,
		menuServiceClient:            menuServiceClient,

		menuPermissionConverter: converter.NewMenuPermissionConverter(),
		apiPermissionConverter:  converter.NewApiPermissionConverter(),
	}

	svc.init()

	return svc
}

func (s *PermissionService) init() {
	ctx := appViewer.NewSystemViewerContext(context.Background())
	resp, err := s.permissionServiceClient.Count(ctx, nil)
	if err != nil || resp == nil {
		// resp 为 nil 时直接取 resp.Count 会在启动期 panic(崩循环),必须先拦错误。
		s.log.Warnf("启动期权限计数失败,跳过播种检查: %v", err)
		return
	}
	if resp.Count == 0 || resp.Count == (int64)(len(constants.DefaultPermissions)) {
		apiCount, apiErr := s.apiServiceClient.Count(ctx, nil)
		if apiErr != nil || apiCount == nil {
			s.log.Warnf("启动期接口计数失败,跳过权限播种: %v", apiErr)
			return
		}

		menusCount, menuErr := s.menuServiceClient.Count(ctx, nil)
		if menuErr != nil || menusCount == nil {
			s.log.Warnf("启动期菜单计数失败,跳过权限播种: %v", menuErr)
			return
		}

		if apiCount.Count > 0 && menusCount.Count > 0 {
			_, _ = s.SyncPermissions(ctx, &emptypb.Empty{})
		}
	}
}

func (s *PermissionService) List(ctx context.Context, req *paginationV1.PagingRequest) (*permissionV1.ListPermissionResponse, error) {
	// 获取操作人信息
	operator, err := auth.FromContext(ctx)
	if err != nil {
		return nil, err
	}

	var limitPermissionIDs []int64
	if operator.GetTenantId() > 0 {
		var limitPermissionResp *permissionV1.ListPermissionIdsResponse
		limitPermissionResp, err = s.roleServiceClient.ListPermissionIds(ctx, &permissionV1.ListPermissionIdsRequest{
			RoleCodes: operator.GetRoles(),
		})
		if err != nil {
			return nil, err
		}

		limitPermissionIDs = limitPermissionResp.PermissionIds

		// 没有任何 permission 可访问，直接返回空列表
		if len(limitPermissionIDs) == 0 {
			return &permissionV1.ListPermissionResponse{
				Items: []*permissionV1.Permission{},
				Total: 0,
			}, nil
		}
	}

	if len(limitPermissionIDs) > 0 {
		filterExpr, err := filter.ConvertFilterByPagingRequest(req)
		if err != nil {
			return nil, err
		}
		if filterExpr != nil {
			pagination.ClearFilterExprByFieldNames(filterExpr, "id")
			req.FilteringType = &paginationV1.PagingRequest_FilterExpr{FilterExpr: filterExpr}
		}

		condition := &paginationV1.FilterCondition{
			Field: "id",
			Op:    paginationV1.Operator_IN,
			Values: sliceutil.Map(limitPermissionIDs, func(value int64, _ int, _ []int64) string {
				return strconv.FormatInt(int64(value), 10)
			}),
		}

		if req.FilteringType == nil {
			req.FilteringType = &paginationV1.PagingRequest_FilterExpr{
				FilterExpr: &paginationV1.FilterExpr{
					Type: paginationV1.ExprType_AND,
					Conditions: []*paginationV1.FilterCondition{
						condition,
					},
				},
			}
		} else {
			req.GetFilterExpr().Conditions = append(req.GetFilterExpr().GetConditions(), condition)
		}
	}

	resp, err := s.permissionServiceClient.List(ctx, req)
	if err != nil {
		return nil, err
	}

	return resp, nil
}

func (s *PermissionService) Get(ctx context.Context, req *permissionV1.GetPermissionRequest) (*permissionV1.Permission, error) {
	// 获取操作人信息
	operator, err := auth.FromContext(ctx)
	if err != nil {
		return nil, err
	}

	resp, err := s.permissionServiceClient.Get(ctx, req)
	if err != nil {
		return nil, err
	}

	if operator.GetTenantId() > 0 {
		var limitPermissionResp *permissionV1.ListPermissionIdsResponse
		limitPermissionResp, err = s.roleServiceClient.ListPermissionIds(ctx, &permissionV1.ListPermissionIdsRequest{
			RoleCodes: operator.GetRoles(),
		})
		if err != nil {
			return nil, err
		}

		found := false
		for _, pid := range limitPermissionResp.PermissionIds {
			if pid == resp.GetId() {
				found = true
				break
			}
		}
		if !found {
			return nil, adminV1.ErrorForbidden("no access to the permission")
		}
	}

	return resp, nil
}

func (s *PermissionService) Create(ctx context.Context, req *permissionV1.CreatePermissionRequest) (*emptypb.Empty, error) {
	if req.Data == nil {
		return nil, adminV1.ErrorBadRequest("invalid parameter")
	}

	// 获取操作人信息
	operator, err := auth.FromContext(ctx)
	if err != nil {
		return nil, err
	}

	req.Data.CreatedBy = trans.Ptr(operator.UserId)

	// 权限是全局定义（权限→API 绑定影响全平台的 authz 策略装载），租户操作者
	// 不可增删改；平台侧也不得占用 sys: 保留码——sys:access_backend 等在登录
	// 闸门按码值精确匹配，自建同码权限即可伪造登录资格。
	if err = requirePlatformAdmin(ctx, s.log, "permission management"); err != nil {
		return nil, err
	}
	if constants.IsReservedPermissionCode(req.Data.GetCode()) {
		return nil, adminV1.ErrorBadRequest("permission code is reserved")
	}

	return s.permissionServiceClient.Create(ctx, req)
}

func (s *PermissionService) Update(ctx context.Context, req *permissionV1.UpdatePermissionRequest) (*emptypb.Empty, error) {
	if req.Data == nil {
		return nil, adminV1.ErrorBadRequest("invalid parameter")
	}

	// 获取操作人信息
	operator, err := auth.FromContext(ctx)
	if err != nil {
		return nil, err
	}

	req.Data.Id = trans.Ptr(req.GetId())

	req.Data.UpdatedBy = trans.Ptr(operator.GetUserId())
	if req.UpdateMask != nil {
		req.UpdateMask.Paths = append(req.UpdateMask.Paths, "updated_by")
	}

	// 与 Create 同口径：全局定义仅平台管理员可改；保留权限码不可占用。
	if err = requirePlatformAdmin(ctx, s.log, "permission management"); err != nil {
		return nil, err
	}
	if req.Data.Code != nil && constants.IsReservedPermissionCode(req.Data.GetCode()) {
		return nil, adminV1.ErrorBadRequest("permission code is reserved")
	}

	return s.permissionServiceClient.Update(ctx, req)
}

func (s *PermissionService) Delete(ctx context.Context, req *permissionV1.DeletePermissionRequest) (*emptypb.Empty, error) {
	// 全局定义仅平台管理员可删（受保护码另有 ProtectedPermissionCodes 拦截）。
	if err := requirePlatformAdmin(ctx, s.log, "permission management"); err != nil {
		return nil, err
	}

	return s.permissionServiceClient.Delete(ctx, req)
}

// SyncPermissions 同步权限点
func (s *PermissionService) SyncPermissions(ctx context.Context, req *emptypb.Empty) (*emptypb.Empty, error) {
	// 权限同步重建全局业务权限树，是平台级运维操作。
	// 注：init() 的启动期自动同步本就以系统上下文无操作者而静默跳过（
	// auth.FromContext 取不到操作者），此处加闸门不改变启动期行为。
	if err := requirePlatformAdmin(ctx, s.log, "permission management"); err != nil {
		return nil, err
	}

	// 获取操作人信息（同步落库的 created_by/updated_by 用）
	operator, err := auth.FromContext(ctx)
	if err != nil {
		return nil, err
	}

	// 查询所有启用的菜单
	menus, err := s.menuServiceClient.List(ctx, &paginationV1.PagingRequest{
		NoPaging: trans.Ptr(true),
		FilteringType: &paginationV1.PagingRequest_Query{
			Query: `{"status":"ON"}`,
		},
		OrderBy: trans.Ptr("id desc"),
	})
	if err != nil {
		return nil, err
	}

	s.menuPermissionConverter.ComposeMenuPaths(menus.Items)

	sort.SliceStable(menus.Items, func(i, j int) bool {
		return menus.Items[i].GetParentId() < menus.Items[j].GetParentId()
	})

	var permissionGroups []*permissionV1.PermissionGroup
	var permissions []*permissionV1.Permission
	var mapPermissions = make(map[string][]*permissionV1.Permission)

	permissionGroups = append(permissionGroups, &permissionV1.PermissionGroup{
		Name:      trans.Ptr("未分类"),
		Module:    trans.Ptr(constants.UncategorizedPermissionGroup),
		Status:    trans.Ptr(permissionV1.PermissionGroup_ON),
		SortOrder: trans.Ptr(uint32(len(permissionGroups) + 1)),
		CreatedBy: trans.Ptr(operator.UserId),
		UpdatedBy: trans.Ptr(operator.UserId),
	})

	for _, menu := range menus.Items {
		var title string
		//if menu.GetMeta() != nil && menu.GetMeta().GetTitle() != "" {
		//	title = menu.GetMeta().GetTitle()
		//} else {
		//	title = menu.GetName()
		//}
		title = menu.GetName()

		var permissionCode string
		permissionCode = s.menuPermissionConverter.ConvertCode(menu.GetPath(), title, menu.GetType())
		if permissionCode == "" {
			continue
		}

		module := s.menuPermissionConverter.MenuPathToModuleName(menu.GetPath())

		// 以目录类型的菜单作为权限组
		if menu.GetType() == resourceV1.Menu_CATALOG {
			permissionGroups = append(permissionGroups, &permissionV1.PermissionGroup{
				Name:      trans.Ptr(title),
				Module:    trans.Ptr(module),
				Status:    trans.Ptr(permissionV1.PermissionGroup_ON),
				SortOrder: trans.Ptr(uint32(len(permissionGroups) + 1)),
				CreatedBy: trans.Ptr(operator.UserId),
				UpdatedBy: trans.Ptr(operator.UserId),
			})
			//s.log.Debugf("SyncPermissions: created permission group for menu %s - %s", menu.GetName(), permissionCode)
		}

		perm := &permissionV1.Permission{
			Name:      trans.Ptr(title),
			Code:      trans.Ptr(permissionCode),
			Status:    trans.Ptr(permissionV1.Permission_ON),
			MenuIds:   []int64{menu.GetId()},
			CreatedBy: trans.Ptr(operator.UserId),
			UpdatedBy: trans.Ptr(operator.UserId),
		}

		permissions = append(permissions, perm)

		mapPermissions[module] = append(mapPermissions[module], perm)
	}

	return s.permissionServiceClient.SyncPermissions(ctx, &permissionV1.SyncPermissionsRequest{
		PermissionGroups: permissionGroups,
		Permissions:      permissions,
		OperatorId:       trans.Ptr(operator.UserId),
	})
}
