package service

import (
	"context"
	"fmt"
	"github.com/go-kratos/kratos/v2/log"

	"github.com/tx7do/kratos-bootstrap/bootstrap"
	"google.golang.org/protobuf/types/known/emptypb"

	paginationV1 "github.com/tx7do/go-crud/api/gen/go/pagination/v1"
	"github.com/tx7do/go-utils/aggregator"
	"github.com/tx7do/go-utils/sliceutil"
	"github.com/tx7do/go-utils/trans"

	"go-wind-uba/app/core/service/internal/data"

	authenticationV1 "go-wind-uba/api/gen/go/authentication/service/v1"
	identityV1 "go-wind-uba/api/gen/go/identity/service/v1"
	permissionV1 "go-wind-uba/api/gen/go/permission/service/v1"

	"go-wind-uba/pkg/constants"
	appViewer "go-wind-uba/pkg/entgo/viewer"
	"go-wind-uba/pkg/metadata"
)

type UserService struct {
	identityV1.UnimplementedUserServiceServer

	log *log.Helper

	userRepo           data.UserRepo
	userCredentialRepo *data.UserCredentialRepo

	roleRepo     *data.RoleRepo
	positionRepo *data.PositionRepo
	orgUnitRepo  *data.OrgUnitRepo
	tenantRepo   *data.TenantRepo
}

func NewUserService(
	ctx *bootstrap.Context,
	userRepo data.UserRepo,
	roleRepo *data.RoleRepo,
	userCredentialRepo *data.UserCredentialRepo,
	positionRepo *data.PositionRepo,
	orgUnitRepo *data.OrgUnitRepo,
	tenantRepo *data.TenantRepo,
) *UserService {
	svc := &UserService{
		log:                ctx.NewLoggerHelper("user/service/core-service"),
		userRepo:           userRepo,
		roleRepo:           roleRepo,
		userCredentialRepo: userCredentialRepo,
		positionRepo:       positionRepo,
		orgUnitRepo:        orgUnitRepo,
		tenantRepo:         tenantRepo,
	}

	svc.init()

	return svc
}

func (s *UserService) init() {
	ctx := appViewer.NewSystemViewerContext(context.Background())
	if count, _ := s.userRepo.Count(ctx, nil); count == 0 {
		if err := s.createDefaultUser(ctx); err != nil {
			// 初始化失败不能静默吞掉：否则用户行已建、凭证行缺失时，
			// 重启后 count>0 不再触发初始化，默认账号将永久无法登录
			s.log.Errorf("init default user data failed: %v", err)
		}
	}
}

func (s *UserService) extractRelationIDs(
	users []*identityV1.User,
	roleSet aggregator.ResourceMap[int64, *permissionV1.Role],
	tenantSet aggregator.ResourceMap[int64, *identityV1.Tenant],
	orgUnitSet aggregator.ResourceMap[int64, *identityV1.OrgUnit],
	posSet aggregator.ResourceMap[int64, *identityV1.Position],
) {
	for _, v := range users {
		if v == nil {
			continue
		}

		if id := v.GetTenantId(); id > 0 {
			tenantSet[id] = nil
		}

		for _, roleId := range v.RoleIds {
			if roleId > 0 {
				roleSet[roleId] = nil
			}
		}

		if v.GetOrgUnitId() > 0 {
			orgUnitSet[v.GetOrgUnitId()] = nil
		}
		if len(v.OrgUnitIds) > 0 {
			for _, orgID := range v.OrgUnitIds {
				if orgID > 0 {
					orgUnitSet[orgID] = nil
				}
			}
		}

		if v.GetPositionId() > 0 {
			posSet[v.GetPositionId()] = nil
		}
		if len(v.PositionIds) > 0 {
			for _, posID := range v.PositionIds {
				if posID > 0 {
					posSet[posID] = nil
				}
			}
		}

	}
}

func (s *UserService) fetchRelationInfo(
	ctx context.Context,
	roleSet aggregator.ResourceMap[int64, *permissionV1.Role],
	tenantSet aggregator.ResourceMap[int64, *identityV1.Tenant],
	orgUnitSet aggregator.ResourceMap[int64, *identityV1.OrgUnit],
	posSet aggregator.ResourceMap[int64, *identityV1.Position],
) error {
	if len(roleSet) > 0 {
		roleIds := make([]int64, 0, len(roleSet))
		for id := range roleSet {
			roleIds = append(roleIds, id)
		}

		roles, err := s.roleRepo.ListRolesByRoleIds(ctx, roleIds)
		if err != nil {
			s.log.Errorf("query roles err: %v", err)
			return err
		}

		for _, role := range roles {
			roleSet[role.GetId()] = role
		}
	}

	if len(tenantSet) > 0 {
		tenantIds := make([]int64, 0, len(tenantSet))
		for id := range tenantSet {
			tenantIds = append(tenantIds, id)
		}

		tenants, err := s.tenantRepo.ListTenantsByIds(ctx, tenantIds)
		if err != nil {
			s.log.Errorf("query tenants err: %v", err)
			return err
		}

		for _, tenant := range tenants {
			tenantSet[tenant.GetId()] = tenant
		}
	}

	if len(orgUnitSet) > 0 {
		orgUnitIds := make([]int64, 0, len(orgUnitSet))
		for id := range orgUnitSet {
			orgUnitIds = append(orgUnitIds, id)
		}

		orgUnits, err := s.orgUnitRepo.ListOrgUnitsByIds(ctx, orgUnitIds)
		if err != nil {
			s.log.Errorf("query orgUnits err: %v", err)
			return err
		}

		for _, orgUnit := range orgUnits {
			orgUnitSet[orgUnit.GetId()] = orgUnit
		}
	}

	if len(posSet) > 0 {
		posIds := make([]int64, 0, len(posSet))
		for id := range posSet {
			posIds = append(posIds, id)
		}

		positions, err := s.positionRepo.ListPositionByIds(ctx, posIds)
		if err != nil {
			s.log.Errorf("query positions err: %v", err)
			return err
		}

		for _, position := range positions {
			posSet[position.GetId()] = position
		}
	}

	return nil
}

func (s *UserService) bindRelations(
	users []*identityV1.User,
	roleSet aggregator.ResourceMap[int64, *permissionV1.Role],
	tenantSet aggregator.ResourceMap[int64, *identityV1.Tenant],
	orgUnitSet aggregator.ResourceMap[int64, *identityV1.OrgUnit],
	posSet aggregator.ResourceMap[int64, *identityV1.Position],
) {
	aggregator.PopulateMulti(
		users,
		roleSet,
		func(ou *identityV1.User) []int64 { return ou.GetRoleIds() },
		func(ou *identityV1.User, r []*permissionV1.Role) {
			for _, role := range r {
				ou.RoleNames = append(ou.RoleNames, role.GetName())
				ou.Roles = append(ou.Roles, role.GetCode())
			}
		},
	)
	aggregator.Populate(
		users,
		roleSet,
		func(ou *identityV1.User) int64 { return ou.GetRoleId() },
		func(ou *identityV1.User, r *permissionV1.Role) {
			ou.RoleNames = append(ou.RoleNames, r.GetName())
			ou.Roles = append(ou.Roles, r.GetCode())
		},
	)

	aggregator.Populate(
		users,
		tenantSet,
		func(ou *identityV1.User) int64 { return ou.GetTenantId() },
		func(ou *identityV1.User, r *identityV1.Tenant) {
			ou.TenantName = r.Name
		},
	)

	aggregator.PopulateMulti(
		users,
		posSet,
		func(ou *identityV1.User) []int64 { return ou.GetPositionIds() },
		func(ou *identityV1.User, r []*identityV1.Position) {
			for _, pos := range r {
				ou.PositionNames = append(ou.PositionNames, pos.GetName())
			}
		},
	)
	aggregator.Populate(
		users,
		posSet,
		func(ou *identityV1.User) int64 { return ou.GetPositionId() },
		func(ou *identityV1.User, r *identityV1.Position) {
			ou.PositionName = r.Name
		},
	)

	aggregator.PopulateMulti(
		users,
		orgUnitSet,
		func(ou *identityV1.User) []int64 { return ou.GetOrgUnitIds() },
		func(ou *identityV1.User, orgs []*identityV1.OrgUnit) {
			for _, org := range orgs {
				ou.OrgUnitNames = append(ou.OrgUnitNames, org.GetName())
			}
		},
	)
	aggregator.Populate(
		users,
		orgUnitSet,
		func(ou *identityV1.User) int64 { return ou.GetOrgUnitId() },
		func(ou *identityV1.User, org *identityV1.OrgUnit) {
			ou.OrgUnitName = org.Name
		},
	)
}

func (s *UserService) enrichRelations(ctx context.Context, users []*identityV1.User) error {
	var roleSet = make(aggregator.ResourceMap[int64, *permissionV1.Role])
	var tenantSet = make(aggregator.ResourceMap[int64, *identityV1.Tenant])
	var orgUnitSet = make(aggregator.ResourceMap[int64, *identityV1.OrgUnit])
	var posSet = make(aggregator.ResourceMap[int64, *identityV1.Position])

	s.extractRelationIDs(users, roleSet, tenantSet, orgUnitSet, posSet)
	if err := s.fetchRelationInfo(ctx, roleSet, tenantSet, orgUnitSet, posSet); err != nil {
		return err
	}
	s.bindRelations(users, roleSet, tenantSet, orgUnitSet, posSet)
	return nil
}

func (s *UserService) queryUserIDsByRelationIDs(ctx context.Context, roleIDs []int64, orgUnitIDs []int64, positionIDs []int64) ([]int64, error) {
	if len(roleIDs) == 0 && len(orgUnitIDs) == 0 && len(positionIDs) == 0 {
		return nil, nil
	}

	switch constants.DefaultUserTenantRelationType {
	default:
		fallthrough
	case constants.UserTenantRelationOneToOne:
		return s.queryUserIDsByRelationIDsUserTenantRelationOneToOne(ctx, roleIDs, orgUnitIDs, positionIDs)
	case constants.UserTenantRelationOneToMany:
		return s.queryUserIDsByRelationIDsUserTenantRelationOneToMany(ctx, roleIDs, orgUnitIDs, positionIDs)
	}
}

func (s *UserService) queryUserIDsByRelationIDsUserTenantRelationOneToMany(_ context.Context, _, _, _ []int64) ([]int64, error) {
	return nil, fmt.Errorf("not implemented")
}

func (s *UserService) queryUserIDsByRelationIDsUserTenantRelationOneToOne(ctx context.Context, roleIDs, orgUnitIDs, positionIDs []int64) ([]int64, error) {
	if len(roleIDs) == 0 && len(orgUnitIDs) == 0 && len(positionIDs) == 0 {
		return nil, nil
	}

	var err error

	var orgUnitUserIDs []int64
	var positionUserIDs []int64
	var roleUserIDs []int64
	if len(orgUnitIDs) > 0 {
		orgUnitUserIDs, err = s.userRepo.ListUserIDsByOrgUnitIDs(ctx, orgUnitIDs, true)
		if err != nil {
			return nil, err
		}
	}
	if len(positionIDs) > 0 {
		positionUserIDs, err = s.userRepo.ListUserIDsByPositionIDs(ctx, positionIDs, true)
		if err != nil {
			return nil, err
		}
	}
	if len(roleIDs) > 0 {
		roleUserIDs, err = s.userRepo.ListUserIDsByRoleIDs(ctx, roleIDs, true)
		if err != nil {
			return nil, err
		}
	}

	// 收集所有非空列表用于求交集
	lists := make([][]int64, 0, 3)
	if orgUnitUserIDs != nil {
		lists = append(lists, orgUnitUserIDs)
	}
	if positionUserIDs != nil {
		lists = append(lists, positionUserIDs)
	}
	if roleUserIDs != nil {
		lists = append(lists, roleUserIDs)
	}

	// 如果没有任何实际列表（例如对应 ids 为空导致查询未执行），返回空
	if len(lists) == 0 {
		return []int64{}, nil
	}

	// 逐步求交集
	result := lists[0]
	for i := 1; i < len(lists); i++ {
		result = sliceutil.Intersection(result, lists[i])
		if len(result) == 0 {
			break
		}
	}

	return result, nil
}

func (s *UserService) List(ctx context.Context, req *paginationV1.PagingRequest) (*identityV1.ListUserResponse, error) {
	if req == nil {
		s.log.Errorf("invalid parameter: nil request")
		return nil, identityV1.ErrorBadRequest("invalid parameter")
	}

	resp, err := s.userRepo.List(ctx, req)
	if err != nil {
		s.log.Errorf("userRepo.List failed: %s", err.Error())
		return nil, err
	}

	return resp, nil
}

func (s *UserService) Count(ctx context.Context, req *paginationV1.PagingRequest) (*identityV1.CountUserResponse, error) {
	count, err := s.userRepo.Count(ctx, req)
	if err != nil {
		return nil, err
	}

	return &identityV1.CountUserResponse{
		Count: int64(count),
	}, nil
}

func (s *UserService) Get(ctx context.Context, req *identityV1.GetUserRequest) (*identityV1.User, error) {
	resp, err := s.userRepo.Get(ctx, req)
	if err != nil {
		return nil, err
	}

	fakeItems := []*identityV1.User{resp}
	_ = s.enrichRelations(ctx, fakeItems)

	return resp, nil
}

func (s *UserService) Create(ctx context.Context, req *identityV1.CreateUserRequest) (*identityV1.User, error) {
	if req.Data == nil {
		return nil, identityV1.ErrorBadRequest("invalid parameter")
	}

	// 创建用户
	var user *identityV1.User
	var err error
	if user, err = s.userRepo.Create(ctx, req); err != nil {
		return nil, err
	}

	if len(req.GetPassword()) == 0 {
		// 如果没有设置密码，则设置为默认密码。
		req.Password = trans.Ptr(constants.DefaultUserPassword)
	}

	if len(req.GetPassword()) > 0 {
		if err = s.userCredentialRepo.Create(ctx, &authenticationV1.CreateUserCredentialRequest{
			Data: &authenticationV1.UserCredential{
				UserId:   user.Id,
				TenantId: user.TenantId,

				IdentityType: authenticationV1.UserCredential_USERNAME.Enum(),
				Identifier:   req.Data.Username,

				CredentialType: authenticationV1.UserCredential_PASSWORD_HASH.Enum(),
				Credential:     req.Password,

				IsPrimary: trans.Ptr(true),
				Status:    authenticationV1.UserCredential_ENABLED.Enum(),
			},
		}); err != nil {
			return nil, err
		}
	}

	return user, nil
}

// BatchCreate 批量创建用户
func (s *UserService) BatchCreate(ctx context.Context, req *identityV1.BatchCreateUsersRequest) (*identityV1.BatchCreateUsersResponse, error) {
	if req == nil || len(req.GetItems()) == 0 {
		return nil, identityV1.ErrorBadRequest("invalid parameter")
	}

	createdIDs := make([]int64, 0, len(req.GetItems()))
	for _, item := range req.GetItems() {
		if item == nil {
			continue
		}

		user, err := s.Create(ctx, &identityV1.CreateUserRequest{Data: item})
		if err != nil {
			return nil, err
		}
		createdIDs = append(createdIDs, user.GetId())
	}

	return &identityV1.BatchCreateUsersResponse{
		CreatedIds: createdIDs,
	}, nil
}

// ListUserIDsByOrgUnitIDs 查询组织下关联的用户ID
func (s *UserService) ListUserIDsByOrgUnitIDs(ctx context.Context, req *identityV1.ListUserIDsByOrgUnitIDsRequest) (*identityV1.ListUserIDsResponse, error) {
	if req == nil || len(req.GetOrgUnitIds()) == 0 {
		return &identityV1.ListUserIDsResponse{UserIds: []int64{}}, nil
	}

	ids, err := s.userRepo.ListUserIDsByOrgUnitIDs(ctx, req.GetOrgUnitIds(), req.GetExcludeExpired())
	if err != nil {
		return nil, err
	}

	return &identityV1.ListUserIDsResponse{UserIds: ids}, nil
}

// ListUserIDsByPositionIDs 查询职位下关联的用户ID
func (s *UserService) ListUserIDsByPositionIDs(ctx context.Context, req *identityV1.ListUserIDsByPositionIDsRequest) (*identityV1.ListUserIDsResponse, error) {
	if req == nil || len(req.GetPositionIds()) == 0 {
		return &identityV1.ListUserIDsResponse{UserIds: []int64{}}, nil
	}

	ids, err := s.userRepo.ListUserIDsByPositionIDs(ctx, req.GetPositionIds(), req.GetExcludeExpired())
	if err != nil {
		return nil, err
	}

	return &identityV1.ListUserIDsResponse{UserIds: ids}, nil
}

// ListUserOrgUintIDs 查询用户关联的组织ID
func (s *UserService) ListUserOrgUintIDs(ctx context.Context, req *identityV1.GetUserRequest) (*identityV1.ListUserOrgUintIDsResponse, error) {
	user, err := s.userRepo.Get(ctx, req)
	if err != nil {
		return nil, err
	}

	ids, err := s.userRepo.ListOrgUnitIDsByUserID(ctx, user.GetId())
	if err != nil {
		return nil, err
	}

	return &identityV1.ListUserOrgUintIDsResponse{OrgUnitIds: ids}, nil
}

// ListUserPositionIDs 查询用户关联的职位ID
func (s *UserService) ListUserPositionIDs(ctx context.Context, req *identityV1.GetUserRequest) (*identityV1.ListUserPositionIDsResponse, error) {
	user, err := s.userRepo.Get(ctx, req)
	if err != nil {
		return nil, err
	}

	ids, err := s.userRepo.ListPositionIDsByUserID(ctx, user.GetId())
	if err != nil {
		return nil, err
	}

	return &identityV1.ListUserPositionIDsResponse{PositionIds: ids}, nil
}

func (s *UserService) Update(ctx context.Context, req *identityV1.UpdateUserRequest) (*emptypb.Empty, error) {
	if req.Data == nil {
		return nil, identityV1.ErrorBadRequest("invalid parameter")
	}
	// 更新用户
	if err := s.userRepo.Update(ctx, req); err != nil {
		s.log.Error(err)
		return nil, err
	}

	if len(req.GetPassword()) > 0 {
		if err := s.userCredentialRepo.ResetCredential(ctx, &authenticationV1.ResetCredentialRequest{
			IdentityType:  authenticationV1.UserCredential_USERNAME,
			Identifier:    req.Data.GetUsername(),
			NewCredential: req.GetPassword(),
		}); err != nil {
			return nil, err
		}
	}

	return &emptypb.Empty{}, nil
}

func (s *UserService) Delete(ctx context.Context, req *identityV1.DeleteUserRequest) (*emptypb.Empty, error) {
	// 获取将被删除的用户信息
	target, err := s.userRepo.Get(ctx, &identityV1.GetUserRequest{
		QueryBy: &identityV1.GetUserRequest_Id{
			Id: req.GetId(),
		},
	})
	if err != nil {
		return nil, err
	}

	// 操作者身份（系统/后台任务上下文取不到时为 0，不阻断管理端正常删除）
	var operatorUserId int64
	if md, mdErr := metadata.FromServerContext(ctx); mdErr == nil && md != nil {
		operatorUserId = int64(md.GetUserId())
	}

	// 禁止删除默认超级管理员：初始化时创建的平台级 admin（恒为 id=1，
	// 即便后续改名也由 id 兜底保护）。误删会导致系统失去超级管理员且无法自动重建。
	if target.GetId() == 1 ||
		(target.GetUsername() == constants.DefaultAdminUserName && target.GetTenantId() == 0) {
		s.log.Errorf("operator [%d] attempted to delete default admin user [%d]",
			operatorUserId, target.GetId())
		return nil, identityV1.ErrorBadRequest("default admin cannot be deleted")
	}

	// 禁止删除自己：误删自身账号将导致当前会话立即失去管理能力。
	if target.GetId() == operatorUserId {
		s.log.Errorf("operator [%d] attempted to delete self", operatorUserId)
		return nil, identityV1.ErrorBadRequest("cannot delete yourself")
	}

	err = s.userRepo.Delete(ctx, req)
	return &emptypb.Empty{}, err
}

func (s *UserService) UserExists(ctx context.Context, req *identityV1.UserExistsRequest) (*identityV1.UserExistsResponse, error) {
	return s.userRepo.UserExists(ctx, req)
}

// EditUserPassword 修改用户密码
func (s *UserService) EditUserPassword(ctx context.Context, req *identityV1.EditUserPasswordRequest) (*emptypb.Empty, error) {
	// 获取操作者的用户信息
	u, err := s.userRepo.Get(ctx, &identityV1.GetUserRequest{
		QueryBy: &identityV1.GetUserRequest_Id{
			Id: req.GetUserId(),
		},
	})
	if err != nil {
		return nil, err
	}

	if err = s.userCredentialRepo.ResetCredential(ctx, &authenticationV1.ResetCredentialRequest{
		IdentityType:  authenticationV1.UserCredential_USERNAME,
		Identifier:    u.GetUsername(),
		NewCredential: req.GetNewPassword(),
		NeedDecrypt:   false,
	}); err != nil {
		s.log.Errorf("reset user password err: %v", err)
		return nil, err
	}

	return &emptypb.Empty{}, nil
}

// createDefaultUser 创建默认用户，即超级用户
func (s *UserService) createDefaultUser(ctx context.Context) error {
	var err error

	// 创建默认用户，并记录实际生成的用户 ID（凭证绑定实际 ID，不假定其为 1）
	var defaultUserID int64
	for _, user := range constants.DefaultUsers {
		var created *identityV1.User
		if created, err = s.userRepo.Create(ctx, &identityV1.CreateUserRequest{
			Data: user,
		}); err != nil {
			s.log.Errorf("create default user err: %v", err)
			return err
		}
		if created.GetId() > 0 {
			defaultUserID = created.GetId()
		}
	}

	// 创建默认用户凭证
	for _, userCredential := range constants.DefaultUserCredentials {
		if defaultUserID > 0 {
			userCredential.UserId = trans.Ptr(defaultUserID)
		}
		if err = s.userCredentialRepo.Create(ctx, &authenticationV1.CreateUserCredentialRequest{
			Data: userCredential,
		}); err != nil {
			s.log.Errorf("create default user credential err: %v", err)
			return err
		}
	}

	switch constants.DefaultUserTenantRelationType {
	default:
		fallthrough
	case constants.UserTenantRelationOneToOne:
		// 创建默认用户角色关联关系
		for _, userRole := range constants.DefaultUserRoles {
			if err = s.userRepo.AssignUserRole(ctx, userRole); err != nil {
				s.log.Errorf("create default user role relation err: %v", err)
				return err
			}
		}

	case constants.UserTenantRelationOneToMany:
	}

	return err
}
