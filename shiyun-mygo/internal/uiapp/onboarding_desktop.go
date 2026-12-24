package uiapp

import (
	"fmt"

	ui "github.com/KissMeml/Shiyun/shiyun-mygo/internal/mygoui"
	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/store"
)

// 桌面端首次启动引导（4 页：欢迎 / 解析与下载 / 引擎与速度 / 隐私与须知）。
// 首次启动自动弹出；完成或跳过后写入 Settings.OnboardingDone，可在设置「关于拾云」重新查看。
func (a *App) renderDesktopOnboarding(c *ui.Context, p Palette, cfg store.Settings) {
	step := a.desktopOnboardingStep
	if step < 0 || step > 3 {
		step = 0
	}
	finish := func() {
		a.desktopOnboardingOpen = false
		a.desktopOnboardingStep = 0
		_ = a.store.UpdateSettings(func(s *store.Settings) { s.OnboardingDone = true })
		a.invalidate()
	}
	scrim := ui.RGBA(8, 12, 20, 175)
	if !p.Dark {
		scrim = ui.RGBA(16, 24, 40, 108)
	}
	panelBg := p.Surface
	if p.Dark {
		panelBg = p.SurfaceContainer
	}

	bullet := func(icon *ui.SVG, title, desc string) ui.Element {
		return ui.Row(c).FillWidth().Gap(12).AlignItems(ui.Start).Children(func() {
			box := ui.Box(c).Width(32).Height(32).Radius(10).Background(p.PrimaryContainer).Center()
			box.Children(func() {
				ui.Icon(c, icon).Size(17, 17).TextColor(p.OnPrimaryContainer)
			})
			ui.Column(c).Grow(1).Gap(2).Children(func() {
				ui.Text(c, title).FontSize(14).Bold().TextColor(p.OnSurface)
				if desc != "" {
					ui.Text(c, desc).FontSize(12).TextColor(p.OnSurfaceVariant)
				}
			})
		})
	}
	stepCard := func(number, text string) ui.Element {
		return ui.Row(c).FillWidth().Padding(12, 14).Gap(12).AlignItems(ui.Center).Radius(14).Background(p.SurfaceContainerLow).Children(func() {
			ui.Box(c).Width(28).Height(28).Radius(14).Background(p.Primary).Center().Children(func() {
				ui.Text(c, number).FontSize(13).Bold().TextColor(p.OnPrimary)
			})
			ui.Text(c, text).FontSize(13).TextColor(p.OnSurface).Grow(1)
		})
	}

	ui.Box(c.Key("desk-onboarding-scrim")).Absolute().Fill().Background(scrim).Center().Padding(24).Modal().Children(func() {
		ui.Column(c.Key("desk-onboarding-card")).Width(620).Padding(24).Radius(18).Background(panelBg).Gap(14).Children(func() {
			ui.Row(c).FillWidth().AlignItems(ui.Center).Children(func() {
				ui.Text(c, "欢迎使用拾云").FontSize(20).Bold().TextColor(p.OnSurface)
				ui.Text(c, fmt.Sprintf(" · 第 %d / 4 页", step+1)).FontSize(13).TextColor(p.OnSurfaceVariant).Grow(1)
				if step < 3 {
					if OutlinedBtn(c.Key("donb-skip"), p, "跳过").Clicked() {
						finish()
					}
				}
			})
			HDivider(c, p)

			ui.Column(c).FillWidth().Gap(12).Children(func() {
				switch step {
				case 0:
					ui.Column(c).FillWidth().AlignItems(ui.Center).Gap(4).Children(func() {
						ui.Text(c, "网盘分享解析与多协议高速下载").FontSize(16).Bold().TextColor(p.Primary)
						ui.Text(c, "拾云 Shiyun").FontSize(12).TextColor(p.OnSurfaceVariant)
					})
					bullet(IconCloud, "17+ 网盘解析",
						"支持夸克、UC、百度、115、123、139、迅雷、阿里云、天翼等 17+ 网盘")
					bullet(IconVideo, "视频 / 社交 / GitHub",
						"支持视频与社交平台链接，以及 GitHub 仓库、Release 解析")
					bullet(IconInfo, "本地处理",
						"解析、登录与下载全部在本机完成")
					bullet(IconCode, "AGPL-3.0 开源",
						"欢迎审计与反馈 · github.com/KissMeml/Shiyun")
				case 1:
					ui.Text(c, "三步完成下载").FontSize(18).Bold().TextColor(p.OnSurface)
					stepCard("1", "粘贴分享链接或口令，提取码可选")
					stepCard("2", "解析后选择文件，或进入子文件夹；文件行右侧可「下载」或「转存到网盘」")
					stepCard("3", "在「下载」页查看进度，支持暂停/继续/重试、断点续传和完成预览")
					ui.Text(c, "「解析」「网盘」「下载」「设置」四个标签页，分别负责取链、账号与网盘浏览、任务管理、引擎与传输设置。").
						FontSize(12).TextColor(p.OnSurfaceVariant)
				case 2:
					ui.Text(c, "TurboDL 原生引擎").FontSize(18).Bold().TextColor(p.OnSurface)
					bullet(IconBoltIcon(), "三端统一内核",
						"HTTP/1.1–3、FTP/SFTP、HLS/DASH、Metalink、磁力/BT")
					bullet(IconSettings, "按网盘自动收敛并发",
						"夸克/123/139 32、UC 128、115 16、迅雷 8、百度 4，可在「分网盘并发」里单独覆盖")
					bullet(IconDownload, "传输参数可调",
						"最大同时任务数、全局限速、失败重试次数与慢启动")
					bullet(IconInfo, "小提示",
						"设置页长按版本号，可打开隐藏的连接诊断")
					ui.Text(c, "修改并发与传输参数只影响之后新添加的任务。").FontSize(12).TextColor(p.OnSurfaceVariant)
				default:
					ui.Text(c, "隐私与使用须知").FontSize(18).Bold().TextColor(p.OnSurface)
					bullet(IconCloud, "本机处理与本地凭证",
						"链接解析、下载与账号凭证均在本机处理；Cookie / Token 只保存在本机钥匙串或加密存储中")
					bullet(IconDownload, "文件直接落盘",
						"下载文件直接保存到本机目录，不经过拾云服务器")
					bullet(IconInfo, "开源许可",
						"本项目遵循 AGPL-3.0；TurboDL 等第三方组件版权见「关于」与 NOTICE")
					bullet(IconInfo, "合规使用",
						"请仅下载你有权保存和分发的文件，并遵守各网盘服务条款及当地法律法规")
					ui.Text(c, "以上须知在首次使用时确认；之后可在设置或关于页重新查看本引导。").
						FontSize(12).TextColor(p.OnSurfaceVariant)
				}
			})

			ui.Row(c).FillWidth().Justify(ui.Center).Gap(8).Children(func() {
				for i := 0; i < 4; i++ {
					w := float32(8)
					col := p.OutlineVariant
					if i == step {
						w = 24
						col = p.Primary
					}
					ui.Box(c).Width(w).Height(8).Radius(4).Background(col)
				}
			})
			ui.Row(c).FillWidth().Gap(10).Children(func() {
				if step > 0 {
					if OutlinedBtn(c.Key("donb-prev"), p, "上一步").Clicked() {
						a.desktopOnboardingStep = step - 1
						a.invalidate()
					}
				}
				if step < 3 {
					if TonalButton(c.Key("donb-next"), p, "下一步").Clicked() {
						a.desktopOnboardingStep = step + 1
						a.invalidate()
					}
				} else {
					if PrimaryBtn(c.Key("donb-done"), p, "开始使用").Clicked() {
						finish()
					}
				}
			})
		})
	})
}

// IconBoltIcon 返回引导页用的闪电图标，避免占用全局变量名。
func IconBoltIcon() *ui.SVG {
	return navIcon(`<path d="M13 2 4 14h6l-1 8 9-12h-6l1-8Z"/>`)
}
