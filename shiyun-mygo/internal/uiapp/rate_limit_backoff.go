package uiapp

import (
	"encoding/json"
	"os"
	"path/filepath"
	"time"

	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/policy"
	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/store"
)

const (
	rateLimitBackoffTTL         = 30 * time.Minute
	rateLimitBackoffMaxFailures = 5
)

type rateLimitBackoffEntry struct {
	Failures int   `json:"failures"`
	Updated  int64 `json:"updated"`
}

// 与 Android RateLimitBackoffStore 对齐：按网盘来源把限流退让档位落盘，
// 进程重启后重新提交/恢复同一来源的任务仍按退让后的低并发起步，成功后清除。
// 以下方法均要求调用方持有 a.mu。

func (a *App) rateLimitBackoffPath() string {
	return filepath.Join(a.store.DataDir(), "rate_limit_backoff.json")
}

func (a *App) loadRateLimitBackoffLocked() {
	if a.rateLimitBackoffLoaded {
		return
	}
	a.rateLimitBackoffLoaded = true
	a.rateLimitBackoff = map[string]rateLimitBackoffEntry{}
	raw, err := os.ReadFile(a.rateLimitBackoffPath())
	if err != nil {
		return
	}
	var stored map[string]rateLimitBackoffEntry
	if json.Unmarshal(raw, &stored) == nil && stored != nil {
		a.rateLimitBackoff = stored
	}
}

func (a *App) saveRateLimitBackoffLocked() {
	raw, err := json.MarshalIndent(a.rateLimitBackoff, "", "  ")
	if err != nil {
		return
	}
	path := a.rateLimitBackoffPath()
	_ = os.MkdirAll(filepath.Dir(path), 0o755)
	tmp := path + ".tmp"
	if os.WriteFile(tmp, raw, 0o600) == nil {
		_ = os.Rename(tmp, path)
	}
}

func (a *App) rateLimitFailuresLocked(platform, rawURL, sourceLabel string) int {
	key := policy.SourceKey(platform, rawURL, sourceLabel)
	if key == "" {
		return 0
	}
	a.loadRateLimitBackoffLocked()
	entry, ok := a.rateLimitBackoff[key]
	if !ok || entry.Failures <= 0 {
		return 0
	}
	if entry.Updated <= 0 || time.Since(time.Unix(entry.Updated, 0)) > rateLimitBackoffTTL {
		delete(a.rateLimitBackoff, key)
		a.saveRateLimitBackoffLocked()
		return 0
	}
	if entry.Failures > rateLimitBackoffMaxFailures {
		return rateLimitBackoffMaxFailures
	}
	return entry.Failures
}

func (a *App) recordRateLimitFailureLocked(platform, rawURL, sourceLabel string) int {
	key := policy.SourceKey(platform, rawURL, sourceLabel)
	if key == "" {
		return 0
	}
	a.loadRateLimitBackoffLocked()
	failures := a.rateLimitBackoff[key].Failures + 1
	if failures > rateLimitBackoffMaxFailures {
		failures = rateLimitBackoffMaxFailures
	}
	if failures < 1 {
		failures = 1
	}
	a.rateLimitBackoff[key] = rateLimitBackoffEntry{Failures: failures, Updated: time.Now().Unix()}
	a.saveRateLimitBackoffLocked()
	return failures
}

func (a *App) clearRateLimitBackoffLocked(platform, rawURL, sourceLabel string) {
	key := policy.SourceKey(platform, rawURL, sourceLabel)
	if key == "" {
		return
	}
	a.loadRateLimitBackoffLocked()
	if _, ok := a.rateLimitBackoff[key]; !ok {
		return
	}
	delete(a.rateLimitBackoff, key)
	a.saveRateLimitBackoffLocked()
}

// effectiveConnectionsLocked 计算任务实际连接数：叠加已落盘的来源限流退让档位。
func (a *App) effectiveConnectionsLocked(platform, rawURL, sourceLabel string, cfg store.Settings) int {
	failures := a.rateLimitFailuresLocked(platform, rawURL, sourceLabel)
	conns := policy.EffectiveConnections(
		platform, rawURL, cfg.GlobalThreads, failures,
		cfg.ProviderSafeCapEnabled, cfg.ProviderThreadOverrides, policy.MaxDownloadThreads,
	)
	key := policy.SourceKey(platform, rawURL, sourceLabel)
	if failures > 0 && !policy.StrictThrottle(key) {
		shift := failures
		if shift > 3 {
			shift = 3
		}
		conns >>= shift
		if conns < 1 {
			conns = 1
		}
	}
	if conns < 1 {
		conns = 1
	}
	return conns
}
