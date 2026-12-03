package service

import (
	"context"
	"github.com/go-kratos/kratos/v2/log"

	paginationV1 "github.com/tx7do/go-crud/api/gen/go/pagination/v1"
	"github.com/tx7do/kratos-bootstrap/bootstrap"
	"google.golang.org/protobuf/types/known/emptypb"

	"go-wind-uba/app/core/service/internal/data"

	internalMessageV1 "go-wind-uba/api/gen/go/internal_message/service/v1"
)

type InternalMessageRecipientService struct {
	internalMessageV1.UnimplementedInternalMessageRecipientServiceServer

	log *log.Helper

	internalMessageRepo          *data.InternalMessageRepo
	internalMessageRecipientRepo *data.InternalMessageRecipientRepo
}

func NewInternalMessageRecipientService(
	ctx *bootstrap.Context,
	internalMessageRepo *data.InternalMessageRepo,
	internalMessageRecipientRepo *data.InternalMessageRecipientRepo,
) *InternalMessageRecipientService {
	return &InternalMessageRecipientService{
		log:                          ctx.NewLoggerHelper("internal-message-recipient/service/core-service"),
		internalMessageRepo:          internalMessageRepo,
		internalMessageRecipientRepo: internalMessageRecipientRepo,
	}
}

// ListUserInbox 获取用户的收件箱列表 (通知类)
func (s *InternalMessageRecipientService) ListUserInbox(ctx context.Context, req *paginationV1.PagingRequest) (*internalMessageV1.ListUserInboxResponse, error) {
	resp, err := s.internalMessageRecipientRepo.List(ctx, req)
	if err != nil {
		return nil, err
	}

	for _, d := range resp.Items {
		if d.MessageId == nil {
			continue
		}

		msg, err := s.internalMessageRepo.Get(ctx, &internalMessageV1.GetInternalMessageRequest{
			QueryBy: &internalMessageV1.GetInternalMessageRequest_Id{
				Id: d.GetMessageId(),
			},
		})
		if err != nil {
			s.log.Errorf("list user inbox failed, get message failed: %s", err)
			continue
		}

		d.Title = msg.Title
		d.Content = msg.Content
	}

	return resp, nil
}

// List 查询站内信收件记录列表
func (s *InternalMessageRecipientService) List(ctx context.Context, req *paginationV1.PagingRequest) (*internalMessageV1.ListInternalMessageRecipientResponse, error) {
	resp, err := s.internalMessageRecipientRepo.List(ctx, req)
	if err != nil {
		return nil, err
	}

	return &internalMessageV1.ListInternalMessageRecipientResponse{
		Items: resp.GetItems(),
		Total: resp.GetTotal(),
	}, nil
}

// Count 统计站内信收件记录数量
func (s *InternalMessageRecipientService) Count(ctx context.Context, req *paginationV1.PagingRequest) (*internalMessageV1.CountInternalMessageRecipientResponse, error) {
	resp, err := s.internalMessageRecipientRepo.List(ctx, req)
	if err != nil {
		return nil, err
	}

	return &internalMessageV1.CountInternalMessageRecipientResponse{
		Count: resp.GetTotal(),
	}, nil
}

// Get 查询站内信收件记录详情
func (s *InternalMessageRecipientService) Get(ctx context.Context, req *internalMessageV1.GetInternalMessageRecipientRequest) (*internalMessageV1.InternalMessageRecipient, error) {
	return s.internalMessageRecipientRepo.Get(ctx, req)
}

// Create 创建站内信收件记录
func (s *InternalMessageRecipientService) Create(ctx context.Context, req *internalMessageV1.CreateInternalMessageRecipientRequest) (*internalMessageV1.InternalMessageRecipient, error) {
	if req == nil || req.GetData() == nil {
		return nil, internalMessageV1.ErrorBadRequest("invalid parameter")
	}

	return s.internalMessageRecipientRepo.Create(ctx, req.GetData())
}

// Update 更新站内信收件记录
func (s *InternalMessageRecipientService) Update(ctx context.Context, req *internalMessageV1.UpdateInternalMessageRecipientRequest) (*emptypb.Empty, error) {
	if req == nil || req.GetData() == nil {
		return nil, internalMessageV1.ErrorBadRequest("invalid parameter")
	}

	if err := s.internalMessageRecipientRepo.Update(ctx, req); err != nil {
		return nil, err
	}

	return &emptypb.Empty{}, nil
}

// Delete 删除站内信收件记录
func (s *InternalMessageRecipientService) Delete(ctx context.Context, req *internalMessageV1.DeleteInternalMessageRecipientRequest) (*emptypb.Empty, error) {
	if req == nil || req.GetId() == 0 {
		return nil, internalMessageV1.ErrorBadRequest("invalid parameter")
	}

	if err := s.internalMessageRecipientRepo.Delete(ctx, req.GetId()); err != nil {
		return nil, err
	}

	return &emptypb.Empty{}, nil
}

// GetInternalMessageRecipientsByIds 根据ID批量获取收件记录
func (s *InternalMessageRecipientService) GetInternalMessageRecipientsByIds(ctx context.Context, req *internalMessageV1.GetInternalMessageRecipientsByIdsRequest) (*internalMessageV1.ListInternalMessageRecipientResponse, error) {
	if req == nil || len(req.GetIds()) == 0 {
		return &internalMessageV1.ListInternalMessageRecipientResponse{Items: []*internalMessageV1.InternalMessageRecipient{}}, nil
	}

	items, err := s.internalMessageRecipientRepo.ListByIDs(ctx, req.GetIds())
	if err != nil {
		return nil, err
	}

	return &internalMessageV1.ListInternalMessageRecipientResponse{
		Items: items,
		Total: int64(len(items)),
	}, nil
}

func (s *InternalMessageRecipientService) DeleteNotificationFromInbox(ctx context.Context, req *internalMessageV1.DeleteNotificationFromInboxRequest) (*emptypb.Empty, error) {
	var err error
	err = s.internalMessageRecipientRepo.DeleteNotificationFromInbox(ctx, req)
	return &emptypb.Empty{}, err
}

// MarkNotificationAsRead 将通知标记为已读
func (s *InternalMessageRecipientService) MarkNotificationAsRead(ctx context.Context, req *internalMessageV1.MarkNotificationAsReadRequest) (*emptypb.Empty, error) {
	var err error
	err = s.internalMessageRecipientRepo.MarkNotificationAsRead(ctx, req)
	return &emptypb.Empty{}, err
}

// MarkNotificationsStatus 标记特定用户的某些或所有通知的状态
func (s *InternalMessageRecipientService) MarkNotificationsStatus(ctx context.Context, req *internalMessageV1.MarkNotificationsStatusRequest) (*emptypb.Empty, error) {
	var err error
	err = s.internalMessageRecipientRepo.MarkNotificationsStatus(ctx, req)
	return &emptypb.Empty{}, err
}
