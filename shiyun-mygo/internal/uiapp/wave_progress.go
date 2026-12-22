package uiapp

import (
	"math"
	"time"

	ui "github.com/KissMeml/Shiyun/shiyun-mygo/internal/mygoui"
)

// WavyProgressBar 绘制带流动波浪高亮的进度条；animated=false 时退化为静态线性进度条。
func WavyProgressBar(c *ui.Context, trackColor, activeColor ui.Color, ratio float64, animated bool) {
	if ratio < 0 {
		ratio = 0
	}
	if ratio > 1 {
		ratio = 1
	}
	const height float32 = 7
	radius := height / 2
	ui.Row(c).FillWidth().Height(height).Gap(4).AlignItems(ui.Center).Children(func() {
		if ratio > 0.001 {
			ui.Box(c).Grow(float32(ratio)).Height(height).Radius(radius).Clip().Draw(func(p *ui.Painter, r ui.Rect) {
				p.Fill(r, activeColor, radius)
				if !animated || r.W <= 2 {
					return
				}
				phase := float32(math.Mod(float64(time.Now().UnixNano())/1e9*3.2, 2*math.Pi))
				amp := r.H * 0.28
				highlight := mixRGB(activeColor, ui.RGBA(255, 255, 255, 1), 0.36)
				const waveLen float32 = 18
				for x := float32(0); x < r.W; x += 3 {
					y := r.Y + r.H/2 + float32(math.Sin(float64((x/waveLen)*2*math.Pi-phase)))*amp
					p.Fill(ui.Rect{X: r.X + x, Y: y - 1.25, W: 3, H: 2.5}, highlight, 1.25)
				}
			})
		}
		if ratio < 0.999 {
			ui.Box(c).Grow(float32(1 - ratio)).Height(height).Radius(radius).Background(trackColor)
		}
	})
}

// M3WavyProgressBar 是 M3 配色的波浪版本；仅下载中传 animated=true。
func M3WavyProgressBar(c *ui.Context, s M3Scheme, ratio float64, activeColor ui.Color, animated bool) {
	WavyProgressBar(c, s.SurfaceContainerHighest, activeColor, ratio, animated)
}
