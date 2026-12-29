// ohos-bridge 把 shiyun-mygo/mobilebridge 编成 c-shared 动态库（libshiyun_core.so），
// 供鸿蒙 NAPI 包装层或 ArkTS 侧调用。接口与 iOS gomobile 导出的 JSON 契约保持一致。
package main

/*
#include <stdlib.h>
*/
import "C"

import (
	"encoding/json"
	"fmt"
	"sync"
	"unsafe"

	core "github.com/KissMeml/Shiyun/shiyun-mygo/mobilebridge"
)

var (
	coreMu   sync.Mutex
	coreInst = core.NewCore()
)

func cString(s string) *C.char {
	return C.CString(s)
}

func errorJSON(err error) string {
	payload := struct {
		Error string `json:"error"`
	}{Error: err.Error()}
	raw, _ := json.Marshal(payload)
	return string(raw)
}

//export ShiyunProviders
func ShiyunProviders() *C.char {
	return cString(coreInst.Providers())
}

//export ShiyunResolve
func ShiyunResolve(text, manualPwd, cookiesJSON *C.char) *C.char {
	coreMu.Lock()
	defer coreMu.Unlock()
	out, err := coreInst.Resolve(C.GoString(text), C.GoString(manualPwd), C.GoString(cookiesJSON))
	if err != nil {
		return cString(errorJSON(err))
	}
	return cString(out)
}

//export ShiyunListShareDir
func ShiyunListShareDir(itemJSON, cookiesJSON *C.char) *C.char {
	coreMu.Lock()
	defer coreMu.Unlock()
	out, err := coreInst.ListShareDir(C.GoString(itemJSON), C.GoString(cookiesJSON))
	if err != nil {
		return cString(errorJSON(err))
	}
	return cString(out)
}

//export ShiyunResolveDownloadLink
func ShiyunResolveDownloadLink(itemJSON, cookiesJSON *C.char) *C.char {
	coreMu.Lock()
	defer coreMu.Unlock()
	out, err := coreInst.ResolveDownloadLink(C.GoString(itemJSON), C.GoString(cookiesJSON))
	if err != nil {
		return cString(errorJSON(err))
	}
	return cString(out)
}


//export ShiyunVerifyLoginCookie
func ShiyunVerifyLoginCookie(platform, cookie *C.char) *C.char {
	out, err := coreInst.VerifyLoginCookie(C.GoString(platform), C.GoString(cookie))
	if err != nil {
		return cString(errorJSON(err))
	}
	return cString(out)
}

//export ShiyunListDriveDir
func ShiyunListDriveDir(platform, cookie, parentID, keyword *C.char) *C.char {
	out, err := coreInst.ListDriveDir(C.GoString(platform), C.GoString(cookie), C.GoString(parentID), C.GoString(keyword))
	if err != nil {
		return cString(errorJSON(err))
	}
	return cString(out)
}


//export ShiyunLoginWithPassword
func ShiyunLoginWithPassword(platform, username, password *C.char) *C.char {
	out, err := coreInst.LoginWithPassword(C.GoString(platform), C.GoString(username), C.GoString(password))
	if err != nil {
		return cString(errorJSON(err))
	}
	return cString(out)
}

//export ShiyunLoginXunleiPassword
func ShiyunLoginXunleiPassword(username, password *C.char) *C.char {
	out, err := coreInst.LoginXunleiPassword(C.GoString(username), C.GoString(password))
	if err != nil {
		return cString(errorJSON(err))
	}
	return cString(out)
}

//export ShiyunSendSmsCode
func ShiyunSendSmsCode(platform, phone *C.char) *C.char {
	out, err := coreInst.SendSmsCode(C.GoString(platform), C.GoString(phone))
	if err != nil {
		return cString(errorJSON(err))
	}
	return cString(out)
}

//export ShiyunLoginWithSms
func ShiyunLoginWithSms(platform, code *C.char) *C.char {
	out, err := coreInst.LoginWithSms(C.GoString(platform), C.GoString(code))
	if err != nil {
		return cString(errorJSON(err))
	}
	return cString(out)
}


//export ShiyunSaveShareToDrive
func ShiyunSaveShareToDrive(itemJSON, cookiesJSON, platform, targetDirID *C.char) *C.char {
	coreMu.Lock()
	defer coreMu.Unlock()
	out, err := coreInst.SaveShareToDrive(C.GoString(itemJSON), C.GoString(cookiesJSON), C.GoString(platform), C.GoString(targetDirID))
	if err != nil {
		return cString(errorJSON(err))
	}
	return cString(out)
}

//export ShiyunFetchQuota
func ShiyunFetchQuota(platform, cookie *C.char) *C.char {
	coreMu.Lock()
	defer coreMu.Unlock()
	out, err := coreInst.FetchQuota(C.GoString(platform), C.GoString(cookie))
	if err != nil {
		return cString(errorJSON(err))
	}
	return cString(out)
}

//export ShiyunDeleteDriveItems
func ShiyunDeleteDriveItems(platform, cookie, itemsJSON *C.char) *C.char {
	coreMu.Lock()
	defer coreMu.Unlock()
	out, err := coreInst.DeleteDriveItems(C.GoString(platform), C.GoString(cookie), C.GoString(itemsJSON))
	if err != nil {
		return cString(errorJSON(err))
	}
	return cString(out)
}

//export ShiyunRenameDriveItem
func ShiyunRenameDriveItem(platform, cookie, itemJSON, newName *C.char) *C.char {
	coreMu.Lock()
	defer coreMu.Unlock()
	out, err := coreInst.RenameDriveItem(C.GoString(platform), C.GoString(cookie), C.GoString(itemJSON), C.GoString(newName))
	if err != nil {
		return cString(errorJSON(err))
	}
	return cString(out)
}

//export ShiyunCreateFolder
func ShiyunCreateFolder(platform, cookie, parentID, name *C.char) *C.char {
	coreMu.Lock()
	defer coreMu.Unlock()
	out, err := coreInst.CreateFolder(C.GoString(platform), C.GoString(cookie), C.GoString(parentID), C.GoString(name))
	if err != nil {
		return cString(errorJSON(err))
	}
	return cString(out)
}

//export ShiyunCreateShareLink
func ShiyunCreateShareLink(platform, cookie, itemsJSON, passcode, expireDays *C.char) *C.char {
	coreMu.Lock()
	defer coreMu.Unlock()
	days := 0
	_, _ = fmt.Sscanf(C.GoString(expireDays), "%d", &days)
	out, err := coreInst.CreateShareLink(C.GoString(platform), C.GoString(cookie), C.GoString(itemsJSON), C.GoString(passcode), days)
	if err != nil {
		return cString(errorJSON(err))
	}
	return cString(out)
}

//export ShiyunMoveDriveItems
func ShiyunMoveDriveItems(platform, cookie, itemsJSON, destParentID *C.char) *C.char {
	coreMu.Lock()
	defer coreMu.Unlock()
	out, err := coreInst.MoveDriveItems(C.GoString(platform), C.GoString(cookie), C.GoString(itemsJSON), C.GoString(destParentID))
	if err != nil {
		return cString(errorJSON(err))
	}
	return cString(out)
}

//export ShiyunUploadLocalFile
func ShiyunUploadLocalFile(platform, cookie, parentID, localPath *C.char) *C.char {
	coreMu.Lock()
	defer coreMu.Unlock()
	out, err := coreInst.UploadLocalFile(C.GoString(platform), C.GoString(cookie), C.GoString(parentID), C.GoString(localPath))
	if err != nil {
		return cString(errorJSON(err))
	}
	return cString(out)
}

//export ShiyunFree
func ShiyunFree(value *C.char) {
	C.free(unsafe.Pointer(value))
}

func main() {}
