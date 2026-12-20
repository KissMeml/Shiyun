//go:build windows

package i18n

import "syscall"

var procGetUserDefaultUILanguage = syscall.NewLazyDLL("kernel32.dll").NewProc("GetUserDefaultUILanguage")

func systemLanguage() string {
	r, _, _ := procGetUserDefaultUILanguage.Call()
	// LANGID low 10 bits are the primary language id; 0x04 is Chinese.
	if uint32(r)&0x3ff == 0x04 {
		return "zh"
	}
	return "en"
}
