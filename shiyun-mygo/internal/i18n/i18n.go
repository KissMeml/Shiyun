// Package i18n provides a tiny Chinese-to-English UI dictionary for the
// desktop client. Untranslated strings fall back to the original Chinese.
package i18n

import (
	"os"
	"strings"
	"sync/atomic"
)

var current atomic.Value // string: "zh" or "en"

func init() {
	current.Store(detectLanguage())
}

func detectLanguage() string {
	for _, key := range []string{"SHIYUN_LANG", "LANG", "LC_ALL"} {
		value := strings.ToLower(strings.TrimSpace(os.Getenv(key)))
		if value == "" {
			continue
		}
		if strings.HasPrefix(value, "zh") {
			return "zh"
		}
		if strings.HasPrefix(value, "en") {
			return "en"
		}
	}
	return systemLanguage()
}

func SetLanguage(code string) {
	code = strings.ToLower(strings.TrimSpace(code))
	if code == "en" {
		current.Store("en")
		return
	}
	current.Store("zh")
}

func Language() string {
	v, _ := current.Load().(string)
	if v == "" {
		return "zh"
	}
	return v
}

func IsEnglish() bool { return Language() == "en" }

// T translates a static Chinese UI label. Unknown strings are returned as-is.
func T(text string) string {
	if !IsEnglish() || text == "" {
		return text
	}
	trimmed := strings.TrimSpace(text)
	if translated, ok := enDictionary[trimmed]; ok {
		return translated
	}
	for _, rule := range dynamicRules {
		if strings.HasPrefix(trimmed, rule.prefix) {
			return rule.english + T(strings.TrimPrefix(trimmed, rule.prefix))
		}
	}
	return text
}
