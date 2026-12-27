package uiapp

import (
	"time"

	ui "github.com/KissMeml/Shiyun/shiyun-mygo/internal/mygoui"
	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/version"
)

// 桌面端统一排版尺度：四个主页面共用同一套页边距、标题层级与限宽规则，
// 避免各页面各自硬编码 padding/字号 导致视觉基线漂移。
const (
	desktopPagePadX      float32 = 28
	desktopPagePadTop    float32 = 24
	desktopPagePadBottom float32 = 32
	desktopPageGap       float32 = 16
	desktopPageMax       float32 = 1120
	desktopTableMax      float32 = 1240
	desktopSettingsMax   float32 = 860
	desktopSettingsSideW float32 = 204
	desktopCardRadius    float32 = 14
)

// pressedColor 计算按下态背景：浅色主题压暗、深色主题提亮，保证按压反馈清晰但不刺眼。
func pressedColor(p Palette, base ui.Color) ui.Color {
	if p.Dark {
		return mixRGB(base, ui.RGB(255, 255, 255), 0.10)
	}
	return mixRGB(base, ui.RGB(0, 0, 0), 0.12)
}

// desktopColorMotion 构建仅过渡颜色/圆角的状态切换动画（选中态页签、侧栏项等）。
func desktopColorMotion(d time.Duration) ui.ElementTransition {
	return ui.ElementTransition{Animation: ui.Animation{Duration: d}}
}

// desktopScrollPage 渲染可滚动的桌面页面：外层滚动，内容列居中并限制最大宽度。
func desktopScrollPage(c *ui.Context, key string, maxWidth, padTop float32, body func()) {
	ui.Scroll(c.Key(key)).Fill().Children(func() {
		ui.Row(c).FillWidth().Justify(ui.Center).Children(func() {
			ui.Column(c).FillWidth().MaxWidth(maxWidth).Padding(padTop, desktopPagePadX, desktopPagePadBottom, desktopPagePadX).Gap(desktopPageGap).Children(body)
		})
	})
}

// desktopFillPage 渲染固定视口高度的桌面页面（页面内部自行滚动列表），
// 内容列水平居中并限制最大宽度，保证超宽窗口下表格/表单不会无限拉伸。
func desktopFillPage(c *ui.Context, maxWidth, padTop float32, body func()) {
	ui.Row(c).Fill().Justify(ui.Center).Children(func() {
		ui.Column(c).FillHeight().FillWidth().MaxWidth(maxWidth).Padding(padTop, desktopPagePadX, 0, desktopPagePadX).Gap(desktopPageGap).Children(body)
	})
}

// desktopPageHeader 渲染统一页头：主标题 + 说明文字 + 右侧主操作区。
func desktopPageHeader(c *ui.Context, p Palette, title, subtitle string, actions func()) {
	ui.Row(c).FillWidth().AlignItems(ui.Center).Gap(16).Children(func() {
		ui.Column(c).Grow(1).Gap(4).Children(func() {
			ui.Text(c, title).FontSize(26).Bold().TextColor(p.OnSurface)
			if subtitle != "" {
				ui.Text(c, subtitle).FontSize(13).TextColor(p.OnSurfaceVariant).MaxLines(2)
			}
		})
		if actions != nil {
			ui.Row(c).Gap(8).AlignItems(ui.Center).Wrap().Children(actions)
		}
	})
}

// desktopTabItem 描述下划线页签栏中的一个页签。
type desktopTabItem struct {
	Key       string
	Label     string
	Count     int
	ShowCount bool
	Selected  bool
	OnSelect  func()
}

// desktopTabBar 渲染统一的下划线页签栏（下载筛选与设置分组共用）。
func desktopTabBar(c *ui.Context, p Palette, items []desktopTabItem) {
	ui.Row(c).AlignItems(ui.Center).Gap(4).Children(func() {
		for _, item := range items {
			it := item
			selected := it.Selected
			color := p.OnSurfaceVariant
			if selected {
				color = p.Primary
			}
			tabBtn := ui.ButtonBase(c.Key(it.Key)).Radius(9).HoverBackground(p.SurfaceContainer).PressFeedback(p.SurfaceContainerHigh, 0.97).Children(func() {
				ui.Column(c).Gap(8).Children(func() {
					ui.Row(c).Gap(6).Padding(8, 10, 0, 10).AlignItems(ui.Center).Children(func() {
						t := ui.Text(c, it.Label).TextColor(color).FontSize(14)
						if selected {
							t.Bold()
						}
						if it.ShowCount {
							badgeBg := p.SurfaceContainer
							badgeFg := p.OnSurfaceVariant
							if selected {
								badgeBg = p.PrimaryContainer
								badgeFg = p.OnPrimaryContainer
							}
							ui.Box(c).Height(20).MinWidth(22).Padding(0, 6).Radius(10).Background(badgeBg).Center().Children(func() {
								ui.Textf(c, "%d", it.Count).FontSize(11).Bold().TextColor(badgeFg)
							})
						}
					})
					bar := ui.Box(c).FillWidth().Height(2).Radius(1).Transition(desktopColorMotion(160 * time.Millisecond))
					if selected {
						bar.Background(color)
					}
				})
			})
			if tabBtn.Clicked() {
				if it.OnSelect != nil {
					it.OnSelect()
				}
			}
		}
	})
}

// desktopSettingsGroup 描述设置页左侧分类。
type desktopSettingsGroup struct {
	ID      string
	Label   string
	Summary string
	Icon    *ui.SVG
}

var desktopSettingsGroups = []desktopSettingsGroup{
	{ID: "下载与引擎", Label: "下载与引擎", Summary: "下载目录、重名策略、TurboDL 引擎与全局限速", Icon: IconDownload},
	{ID: "网络与扩展", Label: "网络与扩展", Summary: "代理镜像、账号凭证、浏览器接管与插件", Icon: deskGlobe},
	{ID: "外观与通知", Label: "外观与通知", Summary: "主题风格、托盘通知、剪贴板与桌面体验", Icon: IconImage},
	{ID: "备份与迁移", Label: "备份与迁移", Summary: "升级自检、配置备份、WebDAV 与诊断日志", Icon: IconArchive},
	{ID: "关于拾云", Label: "关于拾云", Summary: "版本更新、开源声明与项目链接", Icon: deskInfo},
}

func settingsGroupSummary(id string) string {
	for _, g := range desktopSettingsGroups {
		if g.ID == id {
			return g.Summary
		}
	}
	return ""
}

// desktopSettingsNav 渲染设置页在宽窗口下的左侧分类栏。
func desktopSettingsNav(c *ui.Context, p Palette, selected string, onSelect func(string)) {
	ui.Column(c).Width(desktopSettingsSideW).Shrink(0).FillHeight().Padding(desktopPagePadTop, 20, 16, 20).Gap(4).Background(p.SurfaceContainerLow).Children(func() {
		ui.Column(c).FillWidth().Padding(4, 6, 4, 14).Gap(3).Children(func() {
			ui.Text(c, "设置").FontSize(26).Bold().TextColor(p.OnSurface)
			ui.Text(c, "偏好与系统配置").FontSize(12).TextColor(p.OnSurfaceVariant)
		})
		for _, g := range desktopSettingsGroups {
			group := g
			active := selected == group.ID
			fg, bg := p.OnSurfaceVariant, ui.Transparent
			if active {
				fg, bg = p.OnPrimaryContainer, p.PrimaryContainer
			}
			pressedBg := p.SurfaceContainerHigh
			if active {
				pressedBg = pressedColor(p, p.PrimaryContainer)
			}
			btn := ui.ButtonBase(c.Key("settings-group-"+group.ID)).FillWidth().Height(42).Radius(9).Background(bg).HoverBackground(p.SurfaceContainerHigh).PressFeedback(pressedBg, 0).Transition(desktopColorMotion(160 * time.Millisecond)).Tooltip(group.Summary).Label(group.Label)
			if btn.Children(func() {
				ui.Row(c).FillWidth().Height(42).Padding(0, 12).Gap(10).AlignItems(ui.Center).Children(func() {
					ui.Icon(c, group.Icon).Size(19, 19).TextColor(fg)
					t := ui.Text(c, group.Label).FontSize(14).TextColor(fg)
					if active {
						t.Bold()
					}
				})
			}).Clicked() {
				if onSelect != nil {
					onSelect(group.ID)
				}
			}
		}
		ui.Box(c).Grow(1)
		ui.Column(c).FillWidth().Padding(4, 0, 4, 4).Gap(2).Children(func() {
			ui.Text(c, "拾云 Shiyun v"+version.Current).FontSize(12).TextColor(p.OnSurfaceVariant)
			ui.Text(c, "本地解析 · 本地下载").FontSize(11).TextColor(p.OnSurfaceVariant)
		})
	})
}
