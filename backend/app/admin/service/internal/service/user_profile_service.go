package service

import (
	"context"
	"encoding/base64"
	"fmt"
	"github.com/go-kratos/kratos/v2/log"
	"net/http"
	"strings"

	"github.com/tx7do/go-utils/trans"
	"github.com/tx7do/kratos-bootstrap/bootstrap"
	"google.golang.org/protobuf/types/known/emptypb"
	"google.golang.org/protobuf/types/known/fieldmaskpb"

	adminV1 "go-wind-uba/api/gen/go/admin/service/v1"
	authenticationV1 "go-wind-uba/api/gen/go/authentication/service/v1"
	identityV1 "go-wind-uba/api/gen/go/identity/service/v1"
	permissionV1 "go-wind-uba/api/gen/go/permission/service/v1"
	storageV1 "go-wind-uba/api/gen/go/storage/service/v1"

	"go-wind-uba/pkg/middleware/auth"
)

type UserProfileService struct {
	adminV1.UserProfileServiceHTTPServer

	log *log.Helper

	userServiceClient     identityV1.UserServiceClient
	tenantServiceClient   identityV1.TenantServiceClient
	orgUnitServiceClient  identityV1.OrgUnitServiceClient
	positionServiceClient identityV1.PositionServiceClient

	roleServiceClient permissionV1.RoleServiceClient

	userCredentialServiceClient authenticationV1.UserCredentialServiceClient

	authenticationServiceClient authenticationV1.AuthenticationServiceClient

	fileTransferService *FileTransferService
}

func NewUserProfileService(
	ctx *bootstrap.Context,
	userServiceClient identityV1.UserServiceClient,
	tenantServiceClient identityV1.TenantServiceClient,
	orgUnitServiceClient identityV1.OrgUnitServiceClient,
	positionServiceClient identityV1.PositionServiceClient,
	roleServiceClient permissionV1.RoleServiceClient,
	userCredentialServiceClient authenticationV1.UserCredentialServiceClient,
	authenticationServiceClient authenticationV1.AuthenticationServiceClient,
	fileTransferService *FileTransferService,
) *UserProfileService {
	return &UserProfileService{
		log:                         ctx.NewLoggerHelper("user-profile/service/admin-service"),
		userServiceClient:           userServiceClient,
		tenantServiceClient:         tenantServiceClient,
		orgUnitServiceClient:        orgUnitServiceClient,
		positionServiceClient:       positionServiceClient,
		roleServiceClient:           roleServiceClient,
		userCredentialServiceClient: userCredentialServiceClient,
		authenticationServiceClient: authenticationServiceClient,
		fileTransferService:         fileTransferService,
	}
}

func (s *UserProfileService) GetUser(ctx context.Context, _ *emptypb.Empty) (*identityV1.User, error) {
	operator, err := auth.FromContext(ctx)
	if err != nil {
		return nil, err
	}

	resp, err := s.userServiceClient.Get(ctx, &identityV1.GetUserRequest{
		QueryBy: &identityV1.GetUserRequest_Id{
			Id: operator.UserId,
		},
	})
	if err != nil {
		return nil, err
	}

	return resp, nil
}

func (s *UserProfileService) UpdateUser(ctx context.Context, req *identityV1.UpdateUserRequest) (*emptypb.Empty, error) {
	if req == nil || req.Data == nil {
		return nil, adminV1.ErrorBadRequest("invalid parameter")
	}
	operator, err := auth.FromContext(ctx)
	if err != nil {
		return nil, err
	}

	req.Data.Id = trans.Ptr(operator.UserId)
	req.Id = operator.UserId
	req.Data.UpdatedBy = trans.Ptr(operator.UserId)

	// 无论是否传入 UpdateMask，一律清空租户/角色/状态/用户名/组织/密码等敏感字段，
	// 防止省略 update_mask 绕过白名单实现提权或篡改归属。
	req.Password = nil
	req.Data.TenantId = nil
	req.Data.Username = nil
	req.Data.Status = nil
	req.Data.RoleId = nil
	req.Data.RoleIds = nil
	req.Data.Roles = nil
	req.Data.OrgUnitId = nil
	req.Data.OrgUnitIds = nil
	req.Data.PositionId = nil
	req.Data.PositionIds = nil
	req.Data.CreatedBy = nil

	// 自服务更新仅允许修改个人资料字段，排除租户/身份/权限/审计等敏感字段。
	if req.UpdateMask != nil && len(req.UpdateMask.Paths) > 0 {
		allowed := map[string]struct{}{
			"nickname": {},
			"avatar":   {},
			"realname": {},
			"mobile":   {},
			"email":    {},
			"remark":   {},
			"gender":   {},
			"region":   {},
			"address":  {},
			"locale":   {},
		}
		filtered := req.UpdateMask.Paths[:0]
		for _, p := range req.UpdateMask.Paths {
			if _, ok := allowed[p]; ok {
				filtered = append(filtered, p)
			}
		}
		req.UpdateMask.Paths = filtered
	}

	return s.userServiceClient.Update(ctx, req)
}

func (s *UserProfileService) ChangePassword(ctx context.Context, req *identityV1.ChangePasswordRequest) (*emptypb.Empty, error) {
	// 获取操作人信息
	operator, err := auth.FromContext(ctx)
	if err != nil {
		return nil, err
	}

	if _, err = s.userCredentialServiceClient.ChangeCredential(ctx, &authenticationV1.ChangeCredentialRequest{
		IdentityType:  authenticationV1.UserCredential_USERNAME,
		Identifier:    operator.GetUsername(),
		OldCredential: req.GetOldPassword(),
		NewCredential: req.GetNewPassword(),
	}); err != nil {
		return nil, err
	}

	// 改密成功后吊销本人全部客户端类型的令牌（含当前会话），
	// 防止凭据泄露后旧令牌继续可用；前端在成功回调中引导重新登录。
	for _, clientType := range []authenticationV1.ClientType{
		authenticationV1.ClientType_admin,
		authenticationV1.ClientType_collector,
	} {
		if _, rErr := s.authenticationServiceClient.Logout(ctx, &authenticationV1.LogoutRequest{
			UserId:     operator.GetUserId(),
			ClientType: clientType,
		}); rErr != nil {
			s.log.Errorf("revoke tokens after password change failed for user [%d] [%v]: %v",
				operator.GetUserId(), clientType, rErr)
		}
	}

	return &emptypb.Empty{}, nil
}

// UploadAvatar 上传/设置头像。支持外部 URL 或 Base64 图片（落 MinIO 后写回用户头像）。
func (s *UserProfileService) UploadAvatar(ctx context.Context, req *identityV1.UploadAvatarRequest) (*identityV1.UploadAvatarResponse, error) {
	operator, err := auth.FromContext(ctx)
	if err != nil {
		return nil, err
	}
	if req == nil {
		return nil, adminV1.ErrorBadRequest("invalid parameter")
	}

	var avatarURL string

	switch {
	case req.GetImageUrl() != "":
		avatarURL = req.GetImageUrl()

	case req.GetImageBase64() != "":
		imageData, mimeType, derr := decodeImageBase64(req.GetImageBase64())
		if derr != nil || len(imageData) == 0 {
			return nil, adminV1.ErrorBadRequest("invalid image data")
		}
		if mimeType == "" {
			mimeType = http.DetectContentType(imageData)
		}
		if !strings.HasPrefix(mimeType, "image/") {
			return nil, adminV1.ErrorBadRequest("avatar must be an image")
		}

		uploadResp, uerr := s.fileTransferService.UploadFile(ctx, &storageV1.UploadFileRequest{
			StorageObject: &storageV1.StorageObject{
				FileDirectory: trans.Ptr(fmt.Sprintf("user/%d/avatar", operator.GetUserId())),
			},
			Source:         &storageV1.UploadFileRequest_File{File: imageData},
			SourceFileName: trans.Ptr("avatar" + imageFileExtension(mimeType)),
			Mime:           trans.Ptr(mimeType),
			Size:           trans.Ptr(int64(len(imageData))),
			TenantId:       operator.TenantId,
			UserId:         trans.Ptr(operator.GetUserId()),
		})
		if uerr != nil {
			return nil, uerr
		}
		avatarURL = uploadResp.GetObjectName()
		if avatarURL == "" {
			return nil, adminV1.ErrorInternalServerError("upload avatar failed")
		}

	default:
		return nil, adminV1.ErrorBadRequest("image_url or image_base64 is required")
	}

	if err = s.updateAvatar(ctx, operator.GetUserId(), avatarURL); err != nil {
		return nil, err
	}

	return &identityV1.UploadAvatarResponse{Url: avatarURL}, nil
}

// DeleteAvatar 清空头像
func (s *UserProfileService) DeleteAvatar(ctx context.Context, _ *emptypb.Empty) (*emptypb.Empty, error) {
	operator, err := auth.FromContext(ctx)
	if err != nil {
		return nil, err
	}

	if err = s.updateAvatar(ctx, operator.GetUserId(), ""); err != nil {
		return nil, err
	}

	return &emptypb.Empty{}, nil
}

// BindContact 绑定手机号/邮箱。
// 注：短信/邮件验证码的下发与会话校验链路尚未接入，此处只更新账号联系方式；
// 请求中的验证码在验证码服务落地后再补充校验。
func (s *UserProfileService) BindContact(ctx context.Context, req *identityV1.BindContactRequest) (*emptypb.Empty, error) {
	operator, err := auth.FromContext(ctx)
	if err != nil {
		return nil, err
	}
	if req == nil {
		return nil, adminV1.ErrorBadRequest("invalid parameter")
	}

	data := &identityV1.User{
		Id:        trans.Ptr(operator.GetUserId()),
		UpdatedBy: trans.Ptr(operator.GetUserId()),
	}
	var paths []string

	switch contact := req.GetContact().(type) {
	case *identityV1.BindContactRequest_Phone:
		phone := contact.Phone.GetPhone()
		if phone == "" {
			return nil, adminV1.ErrorBadRequest("phone is required")
		}
		data.Mobile = trans.Ptr(phone)
		paths = []string{"id", "mobile", "updated_by"}

	case *identityV1.BindContactRequest_Email:
		email := contact.Email.GetEmail()
		if email == "" {
			return nil, adminV1.ErrorBadRequest("email is required")
		}
		data.Email = trans.Ptr(email)
		paths = []string{"id", "email", "updated_by"}

	default:
		return nil, adminV1.ErrorBadRequest("invalid contact")
	}

	if _, err = s.userServiceClient.Update(ctx, &identityV1.UpdateUserRequest{
		Id:         operator.GetUserId(),
		Data:       data,
		UpdateMask: &fieldmaskpb.FieldMask{Paths: paths},
	}); err != nil {
		return nil, err
	}

	return &emptypb.Empty{}, nil
}

// VerifyContact 校验联系方式是否已绑定到当前账号。
// 注：验证码下发/存储链路尚未接入，当前按"与账号已绑定联系方式一致"判定。
func (s *UserProfileService) VerifyContact(ctx context.Context, req *identityV1.VerifyContactRequest) (*emptypb.Empty, error) {
	operator, err := auth.FromContext(ctx)
	if err != nil {
		return nil, err
	}
	if req == nil {
		return nil, adminV1.ErrorBadRequest("invalid parameter")
	}

	user, err := s.userServiceClient.Get(ctx, &identityV1.GetUserRequest{
		QueryBy: &identityV1.GetUserRequest_Id{Id: operator.GetUserId()},
	})
	if err != nil {
		return nil, err
	}

	switch contact := req.GetContact().(type) {
	case *identityV1.VerifyContactRequest_Phone:
		if contact.Phone.GetPhone() == "" {
			return nil, adminV1.ErrorBadRequest("phone is required")
		}
		if contact.Phone.GetPhone() != user.GetMobile() {
			return nil, adminV1.ErrorBadRequest("phone does not match the bound contact")
		}

	case *identityV1.VerifyContactRequest_Email:
		if contact.Email.GetEmail() == "" {
			return nil, adminV1.ErrorBadRequest("email is required")
		}
		if contact.Email.GetEmail() != user.GetEmail() {
			return nil, adminV1.ErrorBadRequest("email does not match the bound contact")
		}

	default:
		return nil, adminV1.ErrorBadRequest("invalid contact")
	}

	return &emptypb.Empty{}, nil
}

// updateAvatar 更新当前用户头像字段
func (s *UserProfileService) updateAvatar(ctx context.Context, userID int64, avatar string) error {
	_, err := s.userServiceClient.Update(ctx, &identityV1.UpdateUserRequest{
		Id: userID,
		Data: &identityV1.User{
			Id:        trans.Ptr(userID),
			Avatar:    trans.Ptr(avatar),
			UpdatedBy: trans.Ptr(userID),
		},
		UpdateMask: &fieldmaskpb.FieldMask{Paths: []string{"id", "avatar", "updated_by"}},
	})
	return err
}

// decodeImageBase64 解析纯 Base64 或 data URI 形式的图片
func decodeImageBase64(raw string) ([]byte, string, error) {
	mimeType := ""
	payload := raw

	if strings.HasPrefix(raw, "data:") {
		parts := strings.SplitN(raw, ",", 2)
		if len(parts) != 2 {
			return nil, "", fmt.Errorf("invalid data uri")
		}
		header := strings.TrimPrefix(parts[0], "data:")
		mimeType = strings.Split(header, ";")[0]
		payload = parts[1]
	}

	data, err := base64.StdEncoding.DecodeString(payload)
	if err != nil {
		// 兼容 URL-safe Base64
		if data, err = base64.RawURLEncoding.DecodeString(payload); err != nil {
			return nil, "", err
		}
	}

	return data, mimeType, nil
}

func imageFileExtension(mimeType string) string {
	switch mimeType {
	case "image/png":
		return ".png"
	case "image/jpeg", "image/jpg":
		return ".jpg"
	case "image/gif":
		return ".gif"
	case "image/webp":
		return ".webp"
	case "image/svg+xml":
		return ".svg"
	default:
		return ".img"
	}
}
