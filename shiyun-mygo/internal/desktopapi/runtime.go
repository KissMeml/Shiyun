package desktopapi

import (
	"io/fs"
	"log"
	"os"
	"path/filepath"

	"github.com/egoist/mygo"

	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/i18n"
)

// RunDesktop launches the Windows Astryx + MyGo WebView2 desktop shell bound to the pure-Go backend.
func RunDesktop(distFS fs.FS) {
	svc, err := NewService("")
	if err != nil {
		log.Fatalf("init Shiyun desktop service: %v", err)
	}
	mygo.SetFrontend(distFS)
	mygo.BindAs("Shiyun", svc)

	mygo.App.SetName(i18n.T("拾云 Shiyun"))
	mygo.App.WhenReady(func() {
		w := mygo.NewWindow(mygo.WindowOptions{
			Title:     i18n.T("拾云 Shiyun ") + AppVersion,
			URL:       "/",
			Width:     1280,
			Height:    820,
			MinWidth:  980,
			MinHeight: 660,
		})
		svc.SetMainWindow(w)

		// Windows 系统托盘
		var iconBytes []byte
		if exe, err := os.Executable(); err == nil {
			if b, err := os.ReadFile(filepath.Join(filepath.Dir(exe), "resources", "icon.png")); err == nil {
				iconBytes = b
			}
		}
		if len(iconBytes) > 0 {
			trayMenu := mygo.NewMenu([]*mygo.MenuItem{
				{
					Label: i18n.T("显示拾云主窗口"),
					Click: func(_ *mygo.MenuItem, _ *mygo.Window) {
						w.Show()
						w.Focus()
					},
				},
				mygo.Separator(),
				{
					Label: i18n.T("全部继续下载"),
					Click: func(_ *mygo.MenuItem, _ *mygo.Window) {
						svc.ResumeAll()
					},
				},
				{
					Label: i18n.T("全部暂停下载"),
					Click: func(_ *mygo.MenuItem, _ *mygo.Window) {
						svc.PauseAll()
					},
				},
				{
					Label: i18n.T("打开下载目录"),
					Click: func(_ *mygo.MenuItem, _ *mygo.Window) {
						_ = svc.OpenDownloadDir()
					},
				},
				mygo.Separator(),
				{
					Label: i18n.T("打开官方社区"),
					Click: func(_ *mygo.MenuItem, _ *mygo.Window) {
						svc.OpenCommunityWindow("")
					},
				},
				mygo.Separator(),
				{
					Label: i18n.T("退出拾云"),
					Click: func(_ *mygo.MenuItem, _ *mygo.Window) {
						mygo.App.Quit()
					},
				},
			})
			_, _ = mygo.NewTray(mygo.TrayOptions{
				ID:      "yunget-desktop-tray",
				ToolTip: i18n.T("拾云 Shiyun ") + AppVersion,
				Icon:    iconBytes,
				Menu:    trayMenu,
			})
		}
	})

	mygo.App.OnBeforeQuit(func(_ *mygo.QuitEvent) {
		svc.Close()
	})

	if err := mygo.App.Run(); err != nil {
		log.Fatalf("mygo run failed: %v", err)
	}
}
