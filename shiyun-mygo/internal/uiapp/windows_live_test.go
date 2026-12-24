package uiapp

import (
	"testing"

	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/store"
	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/turbodl"
)

func TestProgressTextsAndTransferStatus(t *testing.T) {
	text, percent, fraction := progressTexts(0, 0)
	if text != "已下载 "+FormatBytes(0) || percent != "" || fraction != 0 {
		t.Fatalf("unknown total: got %q %q %v", text, percent, fraction)
	}
	text, percent, fraction = progressTexts(5*1024*1024, 10*1024*1024)
	if text != "5.0 MB / 10.0 MB" || percent != "50%" || fraction < 0.49 || fraction > 0.51 {
		t.Fatalf("half: got %q %q %v", text, percent, fraction)
	}
	_, percent, fraction = progressTexts(20, 10)
	if percent != "100%" || fraction != 1 {
		t.Fatalf("clamp: got %q %v", percent, fraction)
	}
	status, extra := transferStatusTexts(1024*1024, 3*1024*1024, 1024*1024)
	if status != "1.0 MB/s" {
		t.Fatalf("status = %q", status)
	}
	if extra != "剩余 2 秒" {
		t.Fatalf("extra = %q", extra)
	}
	if _, extra := transferStatusTexts(100, 100, 0); extra != "" {
		t.Fatalf("completed-speed extra should be empty, got %q", extra)
	}
}

func TestComputeThroughputDataAlignsLatestTicks(t *testing.T) {
	tasks := []store.DownloadRecord{
		{ID: "a", State: turbodl.StateTransferring},
		{ID: "b", State: turbodl.StateTransferring},
		{ID: "c", State: turbodl.StatePaused},
	}
	hist := map[string][]uint64{
		"a": {1, 2, 3, 4, 5},
		"b": {10, 20},
		"c": {999},
	}
	data := computeThroughputData(tasks, hist)
	if data.Bars[35] != 25 || data.Bars[34] != 14 || data.Bars[33] != 3 {
		t.Fatalf("unexpected bars tail: %v", data.Bars[33:])
	}
	if data.Bars[0] != 0 {
		t.Fatalf("paused task leaked into chart: %v", data.Bars[:4])
	}
	if data.Peak != 25 {
		t.Fatalf("peak = %d, want 25", data.Peak)
	}
}
