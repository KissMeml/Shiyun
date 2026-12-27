package uiapp

import (
	"testing"

	ui "github.com/KissMeml/Shiyun/shiyun-mygo/internal/mygoui"
)

// TestDesktopKeyboardFocusPersistsAcrossRebuild 验证桌面端键盘焦点在整树重建后不丢失，
// 且 Tab 顺序覆盖左侧导航与页面控件。
func TestDesktopKeyboardFocusPersistsAcrossRebuild(t *testing.T) {
	a := newTestApp(t)
	defer func() {
		a.stopPollLoop()
		if a.relaySrv != nil {
			a.relaySrv.Stop()
		}
		if a.engine != nil {
			_ = a.engine.Close()
		}
	}()
	a.mu.Lock()
	a.currentTab = TabResolve
	a.mu.Unlock()

	tt := ui.NewTester(a.view, 1200, 800)
	tt.Key(0, ui.KeyTab)
	if !tt.Raw().Focused("链接解析") {
		t.Fatalf("first Tab should focus nav item 链接解析")
	}
	// 强制整树重建（等同下载进度/异步状态刷新），焦点应仍停留在原控件。
	tt.Frame()
	if !tt.Raw().Focused("链接解析") {
		t.Fatalf("keyboard focus lost after full rebuild")
	}
	tt.Key(0, ui.KeyTab)
	if !tt.Raw().Focused("我的网盘") {
		t.Fatalf("second Tab should move to nav item 我的网盘")
	}
	tt.Frame()
	if !tt.Raw().Focused("我的网盘") {
		t.Fatalf("keyboard focus lost after rebuild while on second item")
	}
}
