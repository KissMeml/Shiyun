package uiapp

import (
	"testing"

	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/store"
)

func newBackoffTestApp(t *testing.T) (*App, *store.Store, string) {
	t.Helper()
	dir := t.TempDir()
	st, err := store.Open(dir)
	if err != nil {
		t.Fatalf("store.Open: %v", err)
	}
	if err := st.UpdateSettings(func(s *store.Settings) {
		s.GlobalThreads = 32
		s.ProviderSafeCapEnabled = true
		s.ProviderThreadOverrides = map[string]int{"xunlei": 512}
	}); err != nil {
		t.Fatalf("UpdateSettings: %v", err)
	}
	return &App{store: st}, st, dir
}

func TestRateLimitBackoffPersistsAcrossRestartAndClearsOnSuccess(t *testing.T) {
	app, st, dir := newBackoffTestApp(t)
	cfg := st.Settings()
	url := "https://cdn.sandai.net/file.bin"

	if got := app.effectiveConnectionsLocked("xunlei", url, "", cfg); got != 512 {
		t.Fatalf("before rate limit expected 512, got %d", got)
	}
	// 首次失败即收敛到迅雷安全上限 8，并落盘
	if got := app.recordRateLimitFailureLocked("xunlei", url, ""); got != 1 {
		t.Fatalf("expected failures=1, got %d", got)
	}
	if got := app.effectiveConnectionsLocked("xunlei", url, "", cfg); got != 8 {
		t.Fatalf("after first rate limit expected 8, got %d", got)
	}

	// 新进程（重新打开同一数据目录）仍沿用退让档位
	st2, err := store.Open(dir)
	if err != nil {
		t.Fatalf("reopen store: %v", err)
	}
	app2 := &App{store: st2}
	if got := app2.effectiveConnectionsLocked("xunlei", url, "", st2.Settings()); got != 8 {
		t.Fatalf("after restart expected 8, got %d", got)
	}
	if got := app2.recordRateLimitFailureLocked("xunlei", url, ""); got != 2 {
		t.Fatalf("expected failures=2 after second failure, got %d", got)
	}
	if got := app2.effectiveConnectionsLocked("xunlei", url, "", st2.Settings()); got != 4 {
		t.Fatalf("after second rate limit expected 4, got %d", got)
	}

	// 成功下载后清除退让档位，恢复用户配置的 512
	app2.clearRateLimitBackoffLocked("xunlei", url, "")
	if got := app2.effectiveConnectionsLocked("xunlei", url, "", st2.Settings()); got != 512 {
		t.Fatalf("after success expected 512, got %d", got)
	}
}

func TestRateLimitBackoffExpiresAfterTTL(t *testing.T) {
	app, st, _ := newBackoffTestApp(t)
	url := "https://cdn.sandai.net/file.bin"
	app.recordRateLimitFailureLocked("xunlei", url, "")
	app.loadRateLimitBackoffLocked()
	entry := app.rateLimitBackoff["xunlei"]
	entry.Updated = entry.Updated - int64((rateLimitBackoffTTL.Seconds() + 60))
	app.rateLimitBackoff["xunlei"] = entry

	if got := app.effectiveConnectionsLocked("xunlei", url, "", st.Settings()); got != 512 {
		t.Fatalf("expired backoff should reset to 512, got %d", got)
	}
}
