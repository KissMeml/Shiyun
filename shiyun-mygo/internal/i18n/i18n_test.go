package i18n

import "testing"

func TestCoreLabelsTranslateInEnglish(t *testing.T) {
	SetLanguage("en")
	defer SetLanguage("zh")
	cases := map[string]string{
		"解析": "Resolve", "下载": "Downloads", "设置": "Settings",
		"新建下载任务": "New Download", "下载与引擎": "Downloads & Engine",
		"当前：下载": "Current: Downloads",
	}
	for zh, want := range cases {
		if got := T(zh); got != want {
			t.Errorf("T(%q) = %q, want %q", zh, got, want)
		}
	}
	if got := T("未收录的自定义文案"); got != "未收录的自定义文案" {
		t.Errorf("unknown string must fall back unchanged, got %q", got)
	}
	SetLanguage("zh")
	if got := T("下载"); got != "下载" {
		t.Errorf("Chinese mode changed label: %q", got)
	}
}
