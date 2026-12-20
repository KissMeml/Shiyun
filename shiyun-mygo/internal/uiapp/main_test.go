package uiapp

import (
	"os"
	"testing"

	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/i18n"
)

func TestMain(m *testing.M) {
	// UI assertions use the Chinese source labels regardless of runner locale.
	i18n.SetLanguage("zh")
	os.Exit(m.Run())
}
