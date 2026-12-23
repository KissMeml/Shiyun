package uiapp

import "testing"

func TestSplitBatchResolveLinesSingleXunleiShareText(t *testing.T) {
	text := "分享文件: 叮叮猫\n链接: https://pan.xunlei.com/s/VP9OAG7UMaOVAclDzMALjk6NA1\n提取码: cidk\n复制这段内容后打开手机迅雷App，查看更方便"
	if lines := splitBatchResolveLines(text); len(lines) != 0 {
		t.Fatalf("single share text with boilerplate must use normal resolve path, got batch lines: %#v", lines)
	}
}

func TestSplitBatchResolveLinesMultipleLinks(t *testing.T) {
	text := "https://pan.xunlei.com/s/VP9OAG7UMaOVAclDzMALjk6NA1\n提取码: cidk\nhttps://pan.xunlei.com/s/VN12345678?pwd=abcd"
	lines := splitBatchResolveLines(text)
	if len(lines) != 2 {
		t.Fatalf("expected 2 batch links, got %#v", lines)
	}
}
