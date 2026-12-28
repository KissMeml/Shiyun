package uiapp

import (
	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/parser"
	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/policy"
	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/store"
	ui "github.com/KissMeml/Shiyun/shiyun-mygo/internal/mygoui"
)

// 百度非会员限速阈值：>300MB 提示（与 Android BAIDU_LIMIT_BYTES 对齐）。
const baiduLargeFileHintBytes = int64(300) * 1024 * 1024

// shouldPromptBaiduLargeFileLocked 判断本次下载是否需要在入队前弹出限速提示。
func (a *App) shouldPromptBaiduLargeFileLocked(items []parser.ResolvedItem, cfg store.Settings) bool {
	if cfg.BaiduLimitHintDismissed {
		return false
	}
	for _, it := range items {
		if it.IsDir || it.Size <= baiduLargeFileHintBytes {
			continue
		}
		if policy.SourceKey(it.Platform, it.URL, "") == "baidu" {
			return true
		}
	}
	return false
}

func (a *App) openBaiduLargeFilePromptLocked(items []parser.ResolvedItem, switchToDownload bool, onSuccess func()) {
	a.baiduLimitPending = append([]parser.ResolvedItem(nil), items...)
	a.baiduLimitSwitchToDownload = switchToDownload
	a.baiduLimitOnSuccess = onSuccess
	a.baiduLimitNeverShow = false
	a.showBaiduLimitPrompt = true
}

func (a *App) closeBaiduLargeFilePromptLocked() {
	a.showBaiduLimitPrompt = false
	a.baiduLimitNeverShow = false
	a.baiduLimitPending = nil
	a.baiduLimitOnSuccess = nil
	a.baiduLimitSwitchToDownload = false
}

func (a *App) confirmBaiduLargeFilePromptLocked() {
	if a.baiduLimitNeverShow {
		_ = a.store.UpdateSettings(func(st *store.Settings) { st.BaiduLimitHintDismissed = true })
	}
	items := a.baiduLimitPending
	switchToDownload := a.baiduLimitSwitchToDownload
	onSuccess := a.baiduLimitOnSuccess
	a.closeBaiduLargeFilePromptLocked()
	// 用已确认的待执行动作继续入队，不再重复弹提示（关闭提示时设置已更新，未关闭也应直接放行）。
	a.enqueueItemsNowLocked(items, switchToDownload, onSuccess)
}

func (a *App) renderBaiduLargeFilePromptModal(c *ui.Context, p Palette) {
	a.renderModalShell(c, p, "baidu-limit", 520, "下载大文件提示", func() { a.closeBaiduLargeFilePromptLocked() }, func() {
		ui.Text(c, "百度网盘非会员超过300MB会被限速，下载速度可能较慢。是否继续下载？").FontSize(13).TextColor(p.OnSurfaceVariant)
		neverShow := a.baiduLimitNeverShow
		if ui.Checkbox(c.Key("baidu-limit-never"), &neverShow, "不再显示此提示").Changed() {
			a.baiduLimitNeverShow = neverShow
		}
		ui.Row(c).FillWidth().Justify(ui.End).Gap(10).Children(func() {
			if OutlinedBtn(c.Key("baidu-limit-cancel"), p, "取消").Clicked() {
				a.closeBaiduLargeFilePromptLocked()
			}
			if PrimaryBtn(c.Key("baidu-limit-ok"), p, "继续下载").Clicked() {
				a.confirmBaiduLargeFilePromptLocked()
			}
		})
	})
}
