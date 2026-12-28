package uiapp

import (
	"testing"

	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/parser"
	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/store"
)

func TestShouldPromptBaiduLargeFileLocked(t *testing.T) {
	cfg := store.Settings{}
	largeBaidu := parser.ResolvedItem{
		ID: "1", Name: "movie.mkv", Size: baiduLargeFileHintBytes + 1,
		Platform: "baidu", URL: "https://d.pcs.baidu.com/file",
	}
	smallBaidu := largeBaidu
	smallBaidu.Size = baiduLargeFileHintBytes
	largeXunlei := largeBaidu
	largeXunlei.Platform = "xunlei"
	folder := largeBaidu
	folder.IsDir = true

	app := &App{}
	if !app.shouldPromptBaiduLargeFileLocked([]parser.ResolvedItem{largeBaidu}, cfg) {
		t.Fatal("expected >300MB Baidu file to trigger prompt")
	}
	if app.shouldPromptBaiduLargeFileLocked([]parser.ResolvedItem{smallBaidu}, cfg) {
		t.Fatal("300MB exactly should not trigger prompt")
	}
	if app.shouldPromptBaiduLargeFileLocked([]parser.ResolvedItem{largeXunlei}, cfg) {
		t.Fatal("non-Baidu file should not trigger prompt")
	}
	if app.shouldPromptBaiduLargeFileLocked([]parser.ResolvedItem{folder}, cfg) {
		t.Fatal("folder should not trigger prompt")
	}
	dismissed := cfg
	dismissed.BaiduLimitHintDismissed = true
	if app.shouldPromptBaiduLargeFileLocked([]parser.ResolvedItem{largeBaidu}, dismissed) {
		t.Fatal("dismissed hint should not trigger prompt")
	}
}

func TestConfirmBaiduLargeFilePromptPersistsNeverShowAndProceeds(t *testing.T) {
	st, err := store.Open(t.TempDir())
	if err != nil {
		t.Fatalf("store.Open: %v", err)
	}
	app := &App{store: st}
	largeBaidu := parser.ResolvedItem{
		ID: "1", Name: "movie.mkv", Size: baiduLargeFileHintBytes + 1, Platform: "baidu",
	}
	app.openBaiduLargeFilePromptLocked([]parser.ResolvedItem{largeBaidu}, true, nil)
	if !app.showBaiduLimitPrompt {
		t.Fatal("prompt should be open")
	}
	app.baiduLimitNeverShow = true
	app.confirmBaiduLargeFilePromptLocked()
	if app.showBaiduLimitPrompt {
		t.Fatal("prompt should be closed after confirm")
	}
	if !app.store.Settings().BaiduLimitHintDismissed {
		t.Fatal("never-show should persist BaiduLimitHintDismissed")
	}
}
