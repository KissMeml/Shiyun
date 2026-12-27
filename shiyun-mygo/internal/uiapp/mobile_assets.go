package uiapp

import (
	"embed"
	"sync"

	ui "github.com/KissMeml/Shiyun/shiyun-mygo/internal/mygoui"
)

//go:embed assets/*.png
var mobileAssetFS embed.FS

var (
	mobileImgOnce  sync.Once
	mobileImgCache map[string]ui.ImageSource

	// 直接来自原版 app/src/main/res/drawable/logo_feijipan.xml 与 logo_ctfile.xml
	svgLogoFeijipan = ui.MustParseSVG([]byte(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 96"><path fill="#1677FF" d="M22,18h52a8,8 0,0 1,8 8v44a8,8 0,0 1,-8 8h-52a8,8 0,0 1,-8 -8v-44a8,8 0,0 1,8 -8z"/><path fill="#FFFFFF" d="M23,33l51,-13 -19,55 -10,-20zM33,43l12,9 17,-24 -24,18z"/></svg>`))
	svgLogoCtfile   = ui.MustParseSVG([]byte(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 96"><path fill="#F47B20" d="M48,6a42,42 0,1 0,0 84a42,42 0,1 0,0 -84z"/><path fill="#FFFFFF" d="M42,25h12v27h14l-20,23 -20,-23h14z"/></svg>`))
	svgLogoSquircle = `M26,8h44a18,18 0 0 1 18,18v44a18,18 0 0 1 -18,18h-44a18,18 0 0 1 -18,-18v-44a18,18 0 0 1 18,-18z`
	svgLogoCloud    = `M59,63H42a14,14 0 1 1 13.42 -18h3.58a9,9 0 1 1 0,18z`
	svgLogoAliyun   = ui.MustParseSVG([]byte(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 96"><path fill="#4C6FFF" d="` + svgLogoSquircle + `"/><path fill="#FFFFFF" d="` + svgLogoCloud + `"/><path fill="#4C6FFF" d="M44,42L58,51L44,60z"/></svg>`))
	svgLogoTianyi   = ui.MustParseSVG([]byte(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 96"><path fill="#1A8CFF" d="` + svgLogoSquircle + `"/><path fill="#FFFFFF" d="` + svgLogoCloud + `"/><path fill="#FF9F1A" d="M70,20a6,6 0 1 0 0,12a6,6 0 1 0 0,-12z"/></svg>`))
	svgLogoWeiyun   = ui.MustParseSVG([]byte(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 96"><path fill="#2F9BFF" d="` + svgLogoSquircle + `"/><path fill="#FFFFFF" d="` + svgLogoCloud + `"/><path fill="#2F9BFF" d="M40,51h16v5H40z"/></svg>`))
	svgLogoWopan    = ui.MustParseSVG([]byte(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 96"><path fill="#E61F2E" d="` + svgLogoSquircle + `"/><path fill="none" stroke="#FFFFFF" stroke-width="8" stroke-linecap="round" stroke-linejoin="round" d="M24,34L35,66L48,42L61,66L72,34"/></svg>`))
	svgLogoPikpak   = ui.MustParseSVG([]byte(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 96"><path fill="#1769FF" d="` + svgLogoSquircle + `"/><path fill="#FFFFFF" d="M54,14L24,54H44L38,82L74,42H52z"/></svg>`))
)

var platformLogoFileMap = map[string]string{
	"quark":     "assets/logo_quark.png",
	"baidu":     "assets/logo_baidu.png",
	"uc":        "assets/logo_uc.png",
	"xunlei":    "assets/logo_xunlei.png",
	"c139":      "assets/logo_c139.png",
	"pan123":    "assets/logo_123pan.png",
	"pan115":    "assets/logo_pan115.png",
	"guangya":   "assets/logo_guangya.png",
	"ilanzou":   "assets/logo_ilanzou.png",
	"lanzou":    "assets/logo_lanzou.png",
	"bilibili":  "assets/logo_bilibili.png",
	"douyin":    "assets/logo_douyin.png",
	"kuaishou":  "assets/logo_kuaishou.png",
	"xhs":       "assets/logo_xhs.png",
	"pixiv":     "assets/logo_pixiv.png",
	"acfun":     "assets/logo_acfun.png",
	"weibo":     "assets/logo_weibo.png",
	"github":    "assets/logo_github.png",
	"app_mark":  "assets/shiyun_mark.png",
	"weixin_qr": "assets/weixin.png",
	"alipay_qr": "assets/alipay_qr.png",
}

func loadMobileImage(key string) ui.ImageSource {
	mobileImgOnce.Do(func() {
		mobileImgCache = map[string]ui.ImageSource{}
		for k, path := range platformLogoFileMap {
			if raw, err := mobileAssetFS.ReadFile(path); err == nil && len(raw) > 0 {
				if src, err := ui.DecodeImage(raw); err == nil {
					mobileImgCache[k] = src
				}
			}
		}
	})
	return mobileImgCache[key]
}

var platformLogoSVGs = map[string]*ui.SVG{
	"aliyun": svgLogoAliyun,
	"tianyi": svgLogoTianyi,
	"weiyun": svgLogoWeiyun,
	"wopan":  svgLogoWopan,
	"pikpak": svgLogoPikpak,
}

// RenderPlatformLogo 1:1 对齐原版 PlatformLogos.kt，优先渲染真实 PNG/SVG 平台图标，无素材时回退到二级容器圆角字标。
func RenderPlatformLogo(c *ui.Context, s M3Scheme, key, fallback string, size float32) {
	if key == "feijipan" {
		ui.Image(c, svgLogoFeijipan).Fit(ui.Contain).Size(size, size)
		return
	}
	if key == "ctfile" {
		ui.Image(c, svgLogoCtfile).Fit(ui.Contain).Size(size, size)
		return
	}
	if svg := platformLogoSVGs[key]; svg != nil {
		ui.Image(c, svg).Fit(ui.Contain).Size(size, size)
		return
	}
	if src := loadMobileImage(key); src != nil {
		ui.Box(c).Width(size).Height(size).Radius(size * 0.25).Children(func() {
			ui.Image(c, src).Fit(ui.Contain).Width(size).Height(size)
		})
		return
	}
	r := size * 0.4
	if r > 16 {
		r = 16
	}
	ui.Box(c).Width(size).Height(size).Radius(r).Background(s.SecondaryContainer).Center().Children(func() {
		ui.Text(c, fallback).FontSize(size * 0.34).Bold().TextColor(s.OnSecondaryContainer)
	})
}

// RenderAppMark 渲染原版拾云官方应用标（shiyun_mark.png）。
func RenderAppMark(c *ui.Context, s M3Scheme, size float32) {
	if src := loadMobileImage("app_mark"); src != nil {
		ui.Image(c, src).Fit(ui.Contain).Width(size).Height(size)
		return
	}
	ui.Box(c).Width(size).Height(size).Radius(size * 0.25).Background(s.Primary).Center().Children(func() {
		ui.Text(c, "拾云").FontSize(size * 0.32).Bold().TextColor(s.OnPrimary)
	})
}
