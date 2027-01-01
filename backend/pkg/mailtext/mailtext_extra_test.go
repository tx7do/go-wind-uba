package mailtext

import (
	"context"
	"testing"

	"github.com/stretchr/testify/assert"
)

func TestSmsAndRuleCopyHelpers(t *testing.T) {
	ctx := context.Background()

	title, body := RuleTestNotification(ctx, 42, "EVENT_USER_LOGIN")
	assert.NotEmpty(t, title)
	assert.Contains(t, body, "42")
	assert.Contains(t, body, "EVENT_USER_LOGIN")

	title, body = SmsPasswordResetCode(ctx, "654321")
	assert.NotEmpty(t, title)
	assert.Contains(t, body, "654321")

	title, body = PhoneBindCode(ctx, "112233")
	assert.NotEmpty(t, title)
	assert.Contains(t, body, "112233")

	title, body = ChannelTestSms(ctx, 7, 99)
	assert.NotEmpty(t, title)
	assert.Contains(t, body, "7")
	assert.Contains(t, body, "99")
}

func TestWithLocaleAndLocaleOfTag(t *testing.T) {
	assert.Equal(t, LocaleEnUS, Resolve(WithLocale(context.Background(), LocaleEnUS)))
	assert.Equal(t, LocaleZhCN, Resolve(WithLocale(context.Background(), LocaleZhCN)))

	loc, ok := LocaleOfTag("en-GB")
	assert.True(t, ok)
	assert.Equal(t, LocaleEnUS, loc)

	loc, ok = LocaleOfTag("  ZH-cn ")
	assert.True(t, ok)
	assert.Equal(t, LocaleZhCN, loc)

	loc, ok = LocaleOfTag("ja-JP")
	assert.False(t, ok)
	assert.Equal(t, LocaleZhCN, loc)
}
