package data

import (
	"context"
	"github.com/go-kratos/kratos/v2/log"
	"time"

	entCrud "github.com/tx7do/go-crud/entgo"
	"github.com/tx7do/go-utils/mapper"
	"github.com/tx7do/go-utils/timeutil"
	"github.com/tx7do/go-utils/trans"
	"github.com/tx7do/kratos-bootstrap/bootstrap"

	"go-wind-uba/app/core/service/internal/data/ent"
	"go-wind-uba/app/core/service/internal/data/ent/userrole"

	permissionV1 "go-wind-uba/api/gen/go/permission/service/v1"
)

type UserRoleRepo struct {
	log             *log.Helper
	entClient       *entCrud.EntClient[*ent.Client]
	statusConverter *mapper.EnumTypeConverter[permissionV1.UserRole_Status, userrole.Status]
}

func NewUserRoleRepo(ctx *bootstrap.Context, entClient *entCrud.EntClient[*ent.Client]) *UserRoleRepo {
	return &UserRoleRepo{
		log:       ctx.NewLoggerHelper("user-role/repo/core-service"),
		entClient: entClient,
		statusConverter: mapper.NewEnumTypeConverter[permissionV1.UserRole_Status, userrole.Status](
			permissionV1.UserRole_Status_name,
			permissionV1.UserRole_Status_value,
		),
	}
}

// CleanRelationsByUserID 删除会员的所有角色关联
func (r *UserRoleRepo) CleanRelationsByUserID(ctx context.Context, tx *ent.Tx, userID int64) error {
	if userID == 0 {
		return nil
	}

	if _, err := tx.UserRole.Delete().
		Where(
			userrole.UserIDEQ(userID),
		).
		Exec(ctx); err != nil {
		r.log.Errorf("delete old user roles failed: %s", err.Error())
		return permissionV1.ErrorInternalServerError("delete old user roles failed")
	}
	return nil
}

// CleanRelationsByUserIDs 删除多个会员的所有角色关联
func (r *UserRoleRepo) CleanRelationsByUserIDs(ctx context.Context, tx *ent.Tx, userIDs []int64) error {
	if len(userIDs) == 0 {
		return nil
	}

	if _, err := tx.UserRole.Delete().
		Where(
			userrole.UserIDIn(userIDs...),
		).
		Exec(ctx); err != nil {
		r.log.Errorf("delete old user roles by user ids failed: %s", err.Error())
		return permissionV1.ErrorInternalServerError("delete old user roles by user ids failed")
	}
	return nil
}

// CleanRelationsByRoleID 删除角色的所有用户关联
func (r *UserRoleRepo) CleanRelationsByRoleID(ctx context.Context, tx *ent.Tx, roleID int64) error {
	if roleID == 0 {
		return nil
	}

	if _, err := tx.UserRole.Delete().
		Where(
			userrole.RoleIDEQ(roleID),
		).
		Exec(ctx); err != nil {
		r.log.Errorf("delete old user roles by role id failed: %s", err.Error())
		return permissionV1.ErrorInternalServerError("delete old user roles by role id failed")
	}
	return nil
}

// CleanRelationsByRoleIDs 删除多个角色的所有用户关联
func (r *UserRoleRepo) CleanRelationsByRoleIDs(ctx context.Context, tx *ent.Tx, roleIDs []int64) error {
	if len(roleIDs) == 0 {
		return nil
	}

	if _, err := tx.UserRole.Delete().
		Where(
			userrole.RoleIDIn(roleIDs...),
		).
		Exec(ctx); err != nil {
		r.log.Errorf("delete old user roles by role ids failed: %s", err.Error())
		return permissionV1.ErrorInternalServerError("delete old user roles by role ids failed")
	}
	return nil
}

// RemoveRolesFromUser 从用户移除角色
func (r *UserRoleRepo) RemoveRolesFromUser(ctx context.Context, userID int64, roleIDs []int64) error {
	if len(roleIDs) == 0 || userID == 0 {
		return nil
	}

	_, err := r.entClient.Client().UserRole.Delete().
		Where(
			userrole.And(
				userrole.UserIDEQ(userID),
				userrole.RoleIDIn(roleIDs...),
			),
		).
		Exec(ctx)
	if err != nil {
		r.log.Errorf("remove roles from user failed: %s", err.Error())
		return permissionV1.ErrorInternalServerError("remove roles from user failed")
	}
	return nil
}

// AssignUserRole 分配角色
func (r *UserRoleRepo) AssignUserRole(ctx context.Context, tx *ent.Tx, data *permissionV1.UserRole) error {
	if data == nil {
		return nil
	}

	now := time.Now()

	_, err := tx.UserRole.
		Create().
		SetUserID(data.GetUserId()).
		SetRoleID(data.GetRoleId()).
		SetNillableStatus(r.statusConverter.ToEntity(data.Status)).
		SetNillableAssignedBy(data.AssignedBy).
		SetNillableAssignedAt(timeutil.TimestamppbToTime(data.AssignedAt)).
		SetNillableIsPrimary(data.IsPrimary).
		SetNillableStartAt(timeutil.TimestamppbToTime(data.StartAt)).
		SetNillableEndAt(timeutil.TimestamppbToTime(data.EndAt)).
		SetCreatedAt(now).
		SetNillableCreatedBy(data.CreatedBy).
		Save(ctx)
	if err != nil {
		r.log.Errorf("assign role to user failed: %s", err.Error())
		return permissionV1.ErrorInternalServerError("assign role to user failed")
	}

	return nil
}

// AssignUserRoles 分配角色
func (r *UserRoleRepo) AssignUserRoles(ctx context.Context, tx *ent.Tx, userID int64, datas []*permissionV1.UserRole) error {
	if len(datas) == 0 || userID == 0 {
		return nil
	}

	var err error

	// 删除该用户的所有旧关联
	if err = r.CleanRelationsByUserID(ctx, tx, userID); err != nil {
		return permissionV1.ErrorInternalServerError("clean old user roles failed")
	}

	now := time.Now()

	var userRoleCreates []*ent.UserRoleCreate
	for _, data := range datas {
		if data.StartAt == nil {
			data.StartAt = timeutil.TimeToTimestamppb(&now)
		}

		rm := tx.UserRole.
			Create().
			SetNillableTenantID(data.TenantId).
			SetUserID(userID).
			SetRoleID(data.GetRoleId()).
			SetNillableStatus(r.statusConverter.ToEntity(data.Status)).
			SetNillableAssignedBy(data.AssignedBy).
			SetNillableAssignedAt(timeutil.TimestamppbToTime(data.AssignedAt)).
			SetNillableIsPrimary(data.IsPrimary).
			SetNillableStartAt(timeutil.TimestamppbToTime(data.StartAt)).
			SetNillableEndAt(timeutil.TimestamppbToTime(data.EndAt)).
			SetCreatedAt(now).
			SetNillableCreatedBy(data.CreatedBy)
		userRoleCreates = append(userRoleCreates, rm)
	}

	_, err = tx.UserRole.CreateBulk(userRoleCreates...).Save(ctx)
	if err != nil {
		r.log.Errorf("assign roles to user failed: %s", err.Error())
		return permissionV1.ErrorInternalServerError("assign roles to user failed")
	}

	return nil
}

// ListRoleIDs 获取用户关联的角色ID列表
func (r *UserRoleRepo) ListRoleIDs(ctx context.Context, userID int64, excludeExpired bool) ([]int64, error) {
	if userID == 0 {
		return []int64{}, nil
	}

	q := r.entClient.Client().UserRole.Query().
		Where(
			userrole.UserIDEQ(userID),
		)

	if excludeExpired {
		now := time.Now()
		q = q.Where(
			userrole.Or(
				userrole.EndAtIsNil(),
				userrole.EndAtGT(now),
			),
		)
	}

	intIDs, err := q.
		Select(userrole.FieldRoleID).
		Ints(ctx)
	if err != nil {
		r.log.Errorf("query role ids by user id failed: %s", err.Error())
		return nil, permissionV1.ErrorInternalServerError("query role ids by user id failed")
	}
	ids := make([]int64, len(intIDs))
	for i, v := range intIDs {
		ids[i] = int64(v)
	}
	return ids, nil
}

// ListUserIDs 获取角色关联的用户ID列表
func (r *UserRoleRepo) ListUserIDs(ctx context.Context, roleID int64, excludeExpired bool) ([]int64, error) {
	if roleID == 0 {
		return []int64{}, nil
	}

	q := r.entClient.Client().UserRole.Query().
		Where(
			userrole.RoleIDEQ(roleID),
		)

	if excludeExpired {
		now := time.Now()
		q = q.Where(
			userrole.Or(
				userrole.EndAtIsNil(),
				userrole.EndAtGT(now),
			),
		)
	}

	intIDs, err := q.
		Select(userrole.FieldUserID).
		Ints(ctx)
	if err != nil {
		r.log.Errorf("query user ids by role id failed: %s", err.Error())
		return nil, permissionV1.ErrorInternalServerError("query user ids by role id failed")
	}
	ids := make([]int64, len(intIDs))
	for i, v := range intIDs {
		ids[i] = int64(v)
	}
	return ids, nil
}

// ListUserIDsByRoleIDs 获取多个角色关联的用户ID列表
func (r *UserRoleRepo) ListUserIDsByRoleIDs(ctx context.Context, roleIDs []int64, excludeExpired bool) ([]int64, error) {
	if len(roleIDs) == 0 {
		return nil, nil
	}

	q := r.entClient.Client().UserRole.Query().
		Where(
			userrole.RoleIDIn(roleIDs...),
		)

	if excludeExpired {
		now := time.Now()
		q = q.Where(
			userrole.Or(
				userrole.EndAtIsNil(),
				userrole.EndAtGT(now),
			),
		)
	}

	intIDs, err := q.
		Select(userrole.FieldUserID).
		Ints(ctx)
	if err != nil {
		r.log.Errorf("query user ids by role ids failed: %s", err.Error())
		return nil, permissionV1.ErrorInternalServerError("query user ids by role ids failed")
	}
	ids := make([]int64, len(intIDs))
	for i, v := range intIDs {
		ids[i] = int64(v)
	}
	return ids, nil
}

// ListByUserID 查询用户的角色绑定详情（含有效期）。
func (r *UserRoleRepo) ListByUserID(ctx context.Context, userID, tenantID int64, includeExpired bool) ([]*permissionV1.UserRole, error) {
	if userID == 0 {
		return []*permissionV1.UserRole{}, nil
	}

	q := r.entClient.Client().UserRole.Query().
		Where(userrole.UserIDEQ(userID))

	if tenantID > 0 {
		q = q.Where(userrole.TenantIDEQ(tenantID))
	}

	if !includeExpired {
		now := time.Now()
		q = q.Where(
			userrole.Or(
				userrole.EndAtIsNil(),
				userrole.EndAtGT(now),
			),
		)
	}

	entities, err := q.All(ctx)
	if err != nil {
		r.log.Errorf("query user roles by user id failed: %s", err.Error())
		return nil, permissionV1.ErrorInternalServerError("query user roles by user id failed")
	}

	items := make([]*permissionV1.UserRole, 0, len(entities))
	for _, e := range entities {
		dto := &permissionV1.UserRole{
			Id:         trans.Ptr(e.ID),
			TenantId:   e.TenantID,
			UserId:     e.UserID,
			RoleId:     e.RoleID,
			IsPrimary:  e.IsPrimary,
			AssignedAt: timeutil.TimeToTimestamppb(e.AssignedAt),
			AssignedBy: e.AssignedBy,
			StartAt:    timeutil.TimeToTimestamppb(e.StartAt),
			EndAt:      timeutil.TimeToTimestamppb(e.EndAt),
			CreatedBy:  e.CreatedBy,
			UpdatedBy:  e.UpdatedBy,
			CreatedAt:  timeutil.TimeToTimestamppb(e.CreatedAt),
			UpdatedAt:  timeutil.TimeToTimestamppb(e.UpdatedAt),
		}
		st := e.Status
		if p := r.statusConverter.ToDTO(&st); p != nil {
			dto.Status = p
		}
		items = append(items, dto)
	}

	return items, nil
}

// ReplaceUserRoles 用给定绑定全量替换用户的角色。
// tenantID > 0 时只替换该租户下的绑定，tenantID == 0 时替换该用户的全部绑定。
func (r *UserRoleRepo) ReplaceUserRoles(ctx context.Context, userID, tenantID int64, roles []*permissionV1.UserRole) error {
	if userID == 0 {
		return permissionV1.ErrorBadRequest("invalid parameter")
	}

	tx, err := r.entClient.Client().Tx(ctx)
	if err != nil {
		r.log.Errorf("start transaction failed: %s", err.Error())
		return permissionV1.ErrorInternalServerError("start transaction failed")
	}

	clean := tx.UserRole.Delete().
		Where(userrole.UserIDEQ(userID))
	if tenantID > 0 {
		clean = clean.Where(userrole.TenantIDEQ(tenantID))
	}
	if _, err = clean.Exec(ctx); err != nil {
		r.log.Errorf("clean old user roles failed: %s", err.Error())
		_ = tx.Rollback()
		return permissionV1.ErrorInternalServerError("clean old user roles failed")
	}

	now := time.Now()
	creates := make([]*ent.UserRoleCreate, 0, len(roles))
	for _, role := range roles {
		if role == nil || role.GetRoleId() == 0 {
			continue
		}

		assignedAt := now
		if role.AssignedAt != nil {
			if t := timeutil.TimestamppbToTime(role.AssignedAt); t != nil {
				assignedAt = *t
			}
		}

		creates = append(creates, tx.UserRole.Create().
			SetUserID(userID).
			SetRoleID(role.GetRoleId()).
			SetNillableTenantID(role.TenantId).
			SetNillableStatus(r.statusConverter.ToEntity(role.Status)).
			SetNillableAssignedBy(role.AssignedBy).
			SetNillableIsPrimary(role.IsPrimary).
			SetAssignedAt(assignedAt).
			SetNillableStartAt(timeutil.TimestamppbToTime(role.StartAt)).
			SetNillableEndAt(timeutil.TimestamppbToTime(role.EndAt)).
			SetCreatedAt(now).
			SetNillableCreatedBy(role.CreatedBy),
		)
	}

	if len(creates) > 0 {
		if _, err = tx.UserRole.CreateBulk(creates...).Save(ctx); err != nil {
			r.log.Errorf("assign roles to user failed: %s", err.Error())
			_ = tx.Rollback()
			return permissionV1.ErrorInternalServerError("assign roles to user failed")
		}
	}

	if err = tx.Commit(); err != nil {
		r.log.Errorf("transaction commit failed: %s", err.Error())
		return permissionV1.ErrorInternalServerError("transaction commit failed")
	}

	return nil
}

// RemoveUserRoles 移除用户的角色绑定，返回实际移除与不存在的角色ID。
// removeAll 为 true 时忽略 roleIDs，移除该用户（在 tenantID 范围内）的全部绑定。
func (r *UserRoleRepo) RemoveUserRoles(ctx context.Context, userID, tenantID int64, roleIDs []int64, removeAll bool) (removedRoleIDs []int64, notFoundRoleIDs []int64, err error) {
	if userID == 0 {
		return nil, nil, permissionV1.ErrorBadRequest("invalid parameter")
	}
	if !removeAll && len(roleIDs) == 0 {
		return []int64{}, []int64{}, nil
	}

	q := r.entClient.Client().UserRole.Query().
		Where(userrole.UserIDEQ(userID))
	if tenantID > 0 {
		q = q.Where(userrole.TenantIDEQ(tenantID))
	}
	if !removeAll {
		q = q.Where(userrole.RoleIDIn(roleIDs...))
	}

	intIDs, err := q.Select(userrole.FieldRoleID).Ints(ctx)
	if err != nil {
		r.log.Errorf("query user roles failed: %s", err.Error())
		return nil, nil, permissionV1.ErrorInternalServerError("query user roles failed")
	}

	existing := make(map[int64]struct{}, len(intIDs))
	removedRoleIDs = make([]int64, 0, len(intIDs))
	for _, id := range intIDs {
		rid := int64(id)
		if _, ok := existing[rid]; ok {
			continue
		}
		existing[rid] = struct{}{}
		removedRoleIDs = append(removedRoleIDs, rid)
	}

	if !removeAll {
		seenMissing := make(map[int64]struct{}, len(roleIDs))
		for _, rid := range roleIDs {
			if _, ok := existing[rid]; ok {
				continue
			}
			if _, ok := seenMissing[rid]; ok {
				continue
			}
			seenMissing[rid] = struct{}{}
			notFoundRoleIDs = append(notFoundRoleIDs, rid)
		}
	}

	if len(removedRoleIDs) == 0 {
		return removedRoleIDs, notFoundRoleIDs, nil
	}

	del := r.entClient.Client().UserRole.Delete().
		Where(
			userrole.UserIDEQ(userID),
			userrole.RoleIDIn(removedRoleIDs...),
		)
	if tenantID > 0 {
		del = del.Where(userrole.TenantIDEQ(tenantID))
	}
	if _, err = del.Exec(ctx); err != nil {
		r.log.Errorf("remove roles from user failed: %s", err.Error())
		return nil, nil, permissionV1.ErrorInternalServerError("remove roles from user failed")
	}

	return removedRoleIDs, notFoundRoleIDs, nil
}

// ReplaceRoleUsers 用给定用户全量替换角色的成员。
// tenantID > 0 时只替换该租户下的绑定，tenantID == 0 时替换该角色的全部绑定。
func (r *UserRoleRepo) ReplaceRoleUsers(ctx context.Context, roleID, tenantID int64, userIDs []int64, operatorID int64) error {
	if roleID == 0 {
		return permissionV1.ErrorBadRequest("invalid parameter")
	}

	tx, err := r.entClient.Client().Tx(ctx)
	if err != nil {
		r.log.Errorf("start transaction failed: %s", err.Error())
		return permissionV1.ErrorInternalServerError("start transaction failed")
	}

	clean := tx.UserRole.Delete().
		Where(userrole.RoleIDEQ(roleID))
	if tenantID > 0 {
		clean = clean.Where(userrole.TenantIDEQ(tenantID))
	}
	if _, err = clean.Exec(ctx); err != nil {
		r.log.Errorf("clean old role users failed: %s", err.Error())
		_ = tx.Rollback()
		return permissionV1.ErrorInternalServerError("clean old role users failed")
	}

	now := time.Now()
	var tenantIDPtr *int64
	if tenantID > 0 {
		tenantIDPtr = trans.Ptr(tenantID)
	}

	creates := make([]*ent.UserRoleCreate, 0, len(userIDs))
	seen := make(map[int64]struct{}, len(userIDs))
	for _, userID := range userIDs {
		if userID == 0 {
			continue
		}
		if _, ok := seen[userID]; ok {
			continue
		}
		seen[userID] = struct{}{}

		creates = append(creates, tx.UserRole.Create().
			SetUserID(userID).
			SetRoleID(roleID).
			SetNillableTenantID(tenantIDPtr).
			SetStatus(userrole.StatusActive).
			SetNillableAssignedBy(trans.Ptr(operatorID)).
			SetNillableIsPrimary(trans.Ptr(false)).
			SetAssignedAt(now).
			SetCreatedAt(now).
			SetNillableCreatedBy(trans.Ptr(operatorID)),
		)
	}

	if len(creates) > 0 {
		if _, err = tx.UserRole.CreateBulk(creates...).Save(ctx); err != nil {
			r.log.Errorf("assign users to role failed: %s", err.Error())
			_ = tx.Rollback()
			return permissionV1.ErrorInternalServerError("assign users to role failed")
		}
	}

	if err = tx.Commit(); err != nil {
		r.log.Errorf("transaction commit failed: %s", err.Error())
		return permissionV1.ErrorInternalServerError("transaction commit failed")
	}

	return nil
}

// RemoveUsersFromRole 移除角色下的用户绑定，返回实际移除与不存在的用户ID。
// removeAll 为 true 时忽略 userIDs，移除该角色（在 tenantID 范围内）的全部绑定。
func (r *UserRoleRepo) RemoveUsersFromRole(ctx context.Context, roleID, tenantID int64, userIDs []int64, removeAll bool) (removedUserIDs []int64, notFoundUserIDs []int64, err error) {
	if roleID == 0 {
		return nil, nil, permissionV1.ErrorBadRequest("invalid parameter")
	}
	if !removeAll && len(userIDs) == 0 {
		return []int64{}, []int64{}, nil
	}

	q := r.entClient.Client().UserRole.Query().
		Where(userrole.RoleIDEQ(roleID))
	if tenantID > 0 {
		q = q.Where(userrole.TenantIDEQ(tenantID))
	}
	if !removeAll {
		q = q.Where(userrole.UserIDIn(userIDs...))
	}

	intIDs, err := q.Select(userrole.FieldUserID).Ints(ctx)
	if err != nil {
		r.log.Errorf("query role users failed: %s", err.Error())
		return nil, nil, permissionV1.ErrorInternalServerError("query role users failed")
	}

	existing := make(map[int64]struct{}, len(intIDs))
	removedUserIDs = make([]int64, 0, len(intIDs))
	for _, id := range intIDs {
		uid := int64(id)
		if _, ok := existing[uid]; ok {
			continue
		}
		existing[uid] = struct{}{}
		removedUserIDs = append(removedUserIDs, uid)
	}

	if !removeAll {
		seenMissing := make(map[int64]struct{}, len(userIDs))
		for _, uid := range userIDs {
			if _, ok := existing[uid]; ok {
				continue
			}
			if _, ok := seenMissing[uid]; ok {
				continue
			}
			seenMissing[uid] = struct{}{}
			notFoundUserIDs = append(notFoundUserIDs, uid)
		}
	}

	if len(removedUserIDs) == 0 {
		return removedUserIDs, notFoundUserIDs, nil
	}

	del := r.entClient.Client().UserRole.Delete().
		Where(
			userrole.RoleIDEQ(roleID),
			userrole.UserIDIn(removedUserIDs...),
		)
	if tenantID > 0 {
		del = del.Where(userrole.TenantIDEQ(tenantID))
	}
	if _, err = del.Exec(ctx); err != nil {
		r.log.Errorf("remove users from role failed: %s", err.Error())
		return nil, nil, permissionV1.ErrorInternalServerError("remove users from role failed")
	}

	return removedUserIDs, notFoundUserIDs, nil
}
