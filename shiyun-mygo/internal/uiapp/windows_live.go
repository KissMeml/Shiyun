package uiapp

import (
	"fmt"
	"math"
	"time"

	ui "github.com/KissMeml/Shiyun/shiyun-mygo/internal/mygoui"
	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/store"
	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/turbodl"
)

// Windows 桌面下载页的实时进度通过 mygo 响应式信号局部更新，不再为了刷新
// 进度而重建整棵视图树。重建整树会丢弃按钮的悬停/按压节点状态：鼠标停在
// 暂停按钮上时每 400ms 重播一次悬停过渡，表现为按钮不停闪烁，按下与抬起
// 跨越重建时还会丢点击。

const throughputBars = 36

type throughputData struct {
	Bars [throughputBars]uint64
	Peak uint64
}

type taskLiveSignals struct {
	progress *ui.Signal[string]
	percent  *ui.Signal[string]
	status   *ui.Signal[string]
	extra    *ui.Signal[string]
	fraction *ui.Signal[float32]
}

type liveTaskSnapshot struct {
	id         string
	downloaded uint64
	total      int64
	speed      uint64
}

type liveUISnapshot struct {
	tasks     []liveTaskSnapshot
	speedText string
	chart     throughputData
}

func progressTexts(downloaded uint64, total int64) (text, percent string, fraction float32) {
	size := FormatBytes(int64(downloaded))
	if total <= 0 {
		return "已下载 " + size, "", 0
	}
	ratio := float64(downloaded) / float64(total)
	if ratio < 0 {
		ratio = 0
	} else if ratio > 1 {
		ratio = 1
	}
	fraction = float32(ratio)
	return size + " / " + FormatBytes(total), fmt.Sprintf("%d%%", int(ratio*100)), fraction
}

func transferStatusTexts(downloaded uint64, total int64, speed uint64) (status, extra string) {
	status = FormatSpeed(speed)
	if speed > 0 && total > int64(downloaded) {
		eta := (total - int64(downloaded)) / int64(speed)
		if eta > 0 {
			extra = "剩余 " + FormatETA(eta)
		}
	}
	return status, extra
}

func computeThroughputData(tasks []store.DownloadRecord, histories map[string][]uint64) throughputData {
	var data throughputData
	for _, task := range tasks {
		if task.State != turbodl.StateTransferring {
			continue
		}
		h := histories[task.ID]
		if len(h) > throughputBars {
			h = h[len(h)-throughputBars:]
		}
		offset := throughputBars - len(h)
		for i, bps := range h {
			at := offset + i
			data.Bars[at] += bps
			if data.Bars[at] > data.Peak {
				data.Peak = data.Bars[at]
			}
		}
	}
	return data
}

func (a *App) buildLiveUISnapshotLocked(totalSpeed uint64) liveUISnapshot {
	snap := liveUISnapshot{
		speedText: FormatSpeed(totalSpeed),
		chart:     computeThroughputData(a.tasks, a.speedHistory),
	}
	for _, t := range a.tasks {
		if t.State != turbodl.StateTransferring {
			continue
		}
		snap.tasks = append(snap.tasks, liveTaskSnapshot{
			id:         t.ID,
			downloaded: t.Downloaded,
			total:      t.TotalBytes,
			speed:      t.SpeedBytesSec,
		})
	}
	return snap
}

// taskLiveLocked 在下载页构建“下载中”任务卡片时取（或创建）其响应式信号，
// 并用当前任务值初始化，确保重建后立即显示正确进度。
func (a *App) taskLiveLocked(row store.DownloadRecord) *taskLiveSignals {
	if a.liveTasks == nil {
		a.liveTasks = map[string]*taskLiveSignals{}
	}
	progress, percent, fraction := progressTexts(row.Downloaded, row.TotalBytes)
	status, extra := transferStatusTexts(row.Downloaded, row.TotalBytes, row.SpeedBytesSec)
	s := a.liveTasks[row.ID]
	if s == nil {
		s = &taskLiveSignals{
			progress: ui.NewSignal(progress),
			percent:  ui.NewSignal(percent),
			status:   ui.NewSignal(status),
			extra:    ui.NewSignal(extra),
			fraction: ui.NewSignal(fraction),
		}
		a.liveTasks[row.ID] = s
		return s
	}
	setSignalIfChanged(s.progress, progress)
	setSignalIfChanged(s.percent, percent)
	setSignalIfChanged(s.status, status)
	setSignalIfChanged(s.extra, extra)
	setSignalIfChanged(s.fraction, fraction)
	return s
}

func setSignalIfChanged[T comparable](sig *ui.Signal[T], v T) {
	if sig == nil {
		return
	}
	if sig.Peek() != v {
		sig.Set(v)
	}
}

func (a *App) applyLiveUISnapshot(snap liveUISnapshot) {
	for _, t := range snap.tasks {
		s := a.liveTasks[t.id]
		if s == nil {
			continue
		}
		progress, percent, fraction := progressTexts(t.downloaded, t.total)
		status, extra := transferStatusTexts(t.downloaded, t.total, t.speed)
		setSignalIfChanged(s.progress, progress)
		setSignalIfChanged(s.percent, percent)
		setSignalIfChanged(s.status, status)
		setSignalIfChanged(s.extra, extra)
		setSignalIfChanged(s.fraction, fraction)
	}
	if a.liveSpeedSig != nil {
		setSignalIfChanged(a.liveSpeedSig, snap.speedText)
	}
	if a.liveChart != nil {
		setSignalIfChanged(a.liveChart, snap.chart)
	}
}

func (a *App) scheduleLiveUIApplyLocked(snap liveUISnapshot) {
	if a.livePostScheduled || a.viewCtrl == nil {
		return
	}
	a.livePostScheduled = true
	a.viewCtrl.Post(func() {
		a.mu.Lock()
		a.livePostScheduled = false
		a.mu.Unlock()
		a.applyLiveUISnapshot(snap)
	})
}

func (a *App) pruneLiveTasksLocked() {
	if len(a.liveTasks) == 0 {
		return
	}
	alive := make(map[string]struct{}, len(a.tasks))
	for _, t := range a.tasks {
		alive[t.ID] = struct{}{}
	}
	for id := range a.liveTasks {
		if _, ok := alive[id]; !ok {
			delete(a.liveTasks, id)
		}
	}
}

// reactiveTaskProgress 绘制下载中任务的响应式进度文本与波浪条。
func reactiveTaskProgress(c *ui.Context, p Palette, row store.DownloadRecord, color ui.Color, width float32, live *taskLiveSignals) {
	column := ui.Column(c).Gap(7)
	if width > 0 {
		column.Width(width)
	} else {
		column.FillWidth()
	}
	column.Children(func() {
		if row.TotalBytes <= 0 {
			ui.ReactiveText(c, live.progress).FontSize(12).TextColor(p.OnSurfaceVariant)
			return
		}
		ui.Row(c).FillWidth().Gap(6).AlignItems(ui.Center).Children(func() {
			ui.ReactiveText(c, live.progress).FontSize(12).TextColor(p.OnSurfaceVariant).Grow(1).MaxLines(1).TooltipTruncated()
			ui.ReactiveText(c, live.percent).FontSize(12).Bold().TextColor(p.OnSurface)
		})
		const height float32 = 7
		const radius = height / 2
		trackColor := p.SurfaceContainerHighest
		ui.Row(c).FillWidth().Height(height).Gap(4).AlignItems(ui.Center).Children(func() {
			ui.Box(c).GrowFunc(func() float32 { return live.fraction.Get() }).Height(height).Radius(radius).Clip().Draw(func(pt *ui.Painter, r ui.Rect) {
				pt.Fill(r, color, radius)
				pt.AnimationFrameRate(12)
				if r.W <= 2 {
					return
				}
				phase := float32(math.Mod(float64(time.Now().UnixNano())/1e9*3.2, 2*math.Pi))
				amp := r.H * 0.28
				highlight := mixRGB(color, ui.RGBA(255, 255, 255, 1), 0.36)
				const waveLen float32 = 18
				for x := float32(0); x < r.W; x += 3 {
					y := r.Y + r.H/2 + float32(math.Sin(float64((x/waveLen)*2*math.Pi-phase)))*amp
					pt.Fill(ui.Rect{X: r.X + x, Y: y - 1.25, W: 3, H: 2.5}, highlight, 1.25)
				}
			})
			ui.Box(c).GrowFunc(func() float32 {
				v := 1 - live.fraction.Get()
				if v < 0 {
					return 0
				}
				return v
			}).Height(height).Radius(radius).Background(trackColor)
		})
	})
}
