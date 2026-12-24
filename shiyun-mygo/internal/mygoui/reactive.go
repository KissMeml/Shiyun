package mygoui

import (
	s "github.com/egoist/mygo/style"
	realui "github.com/egoist/mygo/ui"
)

// Signal 是 mygo 1.0 响应式信号；用于下载进度等高频数据局部更新，
// 避免整棵视图重建导致悬停态丢失、按钮闪烁或点击被重建打断。
type Signal[T comparable] = realui.Signal[T]

func NewSignal[T comparable](v T) *Signal[T] { return realui.NewSignal(v) }

// ReactiveText 绑定字符串信号，值变化时只更新该文本节点。
func ReactiveText(c *Context, sig *Signal[string]) Element {
	el := realui.Text(sig)
	k := c.takeKey()
	if k != "" {
		el.Key(k)
	}
	return Element{raw: el, ctx: c, key: k}
}

// ReactiveTextf 绑定带信号的格式化文本，值变化时只更新该文本节点。
func ReactiveTextf(c *Context, format string, args ...any) Element {
	el := realui.Textf(format, args...)
	k := c.takeKey()
	if k != "" {
		el.Key(k)
	}
	return Element{raw: el, ctx: c, key: k}
}

// GrowFunc 绑定动态 flex 权重，供进度条比例等随信号变化而无需重建整棵树。
func (e Element) GrowFunc(fn func() float32) Element {
	e.raw.Style(s.Grow(fn))
	return e
}

// DynamicChildren 在子级内建立只追踪函数内所读信号的响应式区域；
// 信号变化时仅替换该区域，不重建父级与其他兄弟控件。
func (e Element) DynamicChildren(fn func()) Element {
	e.raw.Children(func() {
		realui.Dynamic(fn)
	})
	return e
}
