package core

import "testing"

// 不支持的平台必须返回错误，不能返回 nil 配额让调用方解引用崩溃（1.4.38 登录后闪退回归）。
func TestFetchQuotaUnsupportedPlatform(t *testing.T) {
	c := NewCore()
	for _, platform := range []string{"uc", "aliyundrive", "xunlei", "123", "tianyi", "unknown"} {
		out, err := c.FetchQuota(platform, "cookie=1")
		if err == nil {
			t.Fatalf("platform %q: expected error, got %q", platform, out)
		}
	}
}
