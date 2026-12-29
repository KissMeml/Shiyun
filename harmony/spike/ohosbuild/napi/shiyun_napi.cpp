// HarmonyOS NAPI 包装层：把 libshiyun_core.so 的 C 接口暴露给 ArkTS。
// 编译后与 libshiyun_core.so 一起放入 HAP 的 libs/arm64-v8a/。
// ArkTS 侧用法（后续接入 entry 时）：import shiyun from 'libshiyun_napi.so';
//   shiyun.providers() / shiyun.resolve(text, manualPwd, cookiesJson)
#include <cstddef>
#include <string>

#include "napi/native_api.h"

extern "C" {
char* ShiyunProviders(void);
char* ShiyunResolve(char* text, char* manualPwd, char* cookiesJSON);
char* ShiyunListShareDir(char* itemJSON, char* cookiesJSON);
char* ShiyunResolveDownloadLink(char* itemJSON, char* cookiesJSON);
char* ShiyunVerifyLoginCookie(char* platform, char* cookie);
char* ShiyunListDriveDir(char* platform, char* cookie, char* parentID, char* keyword);
char* ShiyunLoginWithPassword(char* platform, char* username, char* password);
char* ShiyunLoginXunleiPassword(char* username, char* password);
char* ShiyunSendSmsCode(char* platform, char* phone);
char* ShiyunLoginWithSms(char* platform, char* code);
char* ShiyunSaveShareToDrive(char* itemJSON, char* cookiesJSON, char* platform, char* targetDirID);
char* ShiyunFetchQuota(char* platform, char* cookie);
char* ShiyunDeleteDriveItems(char* platform, char* cookie, char* itemsJSON);
char* ShiyunRenameDriveItem(char* platform, char* cookie, char* itemJSON, char* newName);
char* ShiyunCreateFolder(char* platform, char* cookie, char* parentID, char* name);
char* ShiyunCreateShareLink(char* platform, char* cookie, char* itemsJSON, char* passcode, char* expireDays);
char* ShiyunMoveDriveItems(char* platform, char* cookie, char* itemsJSON, char* destParentID);
char* ShiyunUploadLocalFile(char* platform, char* cookie, char* parentID, char* localPath);
void ShiyunFree(char* value);
}

namespace {

std::string readString(napi_env env, napi_value value) {
  if (value == nullptr) {
    return std::string();
  }
  napi_valuetype type = napi_undefined;
  if (napi_typeof(env, value, &type) != napi_ok || type != napi_string) {
    return std::string();
  }
  size_t length = 0;
  if (napi_get_value_string_utf8(env, value, nullptr, 0, &length) != napi_ok) {
    return std::string();
  }
  std::string out(length + 1, '\0');
  size_t written = 0;
  if (napi_get_value_string_utf8(env, value, out.data(), out.size(), &written) != napi_ok) {
    return std::string();
  }
  out.resize(written);
  return out;
}

napi_value makeString(napi_env env, const std::string& value) {
  napi_value result = nullptr;
  napi_create_string_utf8(env, value.c_str(), value.size(), &result);
  return result;
}

napi_value takeCString(napi_env env, char* raw) {
  if (raw == nullptr) {
    return makeString(env, "{\"error\":\"core returned null\"}");
  }
  std::string value(raw);
  ShiyunFree(raw);
  return makeString(env, value);
}

napi_value Providers(napi_env env, napi_callback_info info) {
  (void)info;
  return takeCString(env, ShiyunProviders());
}

napi_value Resolve(napi_env env, napi_callback_info info) {
  size_t argc = 3;
  napi_value args[3] = {nullptr, nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  std::string text = argc > 0 ? readString(env, args[0]) : std::string();
  std::string manualPwd = argc > 1 ? readString(env, args[1]) : std::string();
  std::string cookies = argc > 2 ? readString(env, args[2]) : std::string("{}");
  return takeCString(env, ShiyunResolve(text.data(), manualPwd.data(), cookies.data()));
}

napi_value ListShareDir(napi_env env, napi_callback_info info) {
  size_t argc = 2;
  napi_value args[2] = {nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  std::string item = argc > 0 ? readString(env, args[0]) : std::string();
  std::string cookies = argc > 1 ? readString(env, args[1]) : std::string("{}");
  return takeCString(env, ShiyunListShareDir(item.data(), cookies.data()));
}

napi_value ResolveDownloadLink(napi_env env, napi_callback_info info) {
  size_t argc = 2;
  napi_value args[2] = {nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  std::string item = argc > 0 ? readString(env, args[0]) : std::string();
  std::string cookies = argc > 1 ? readString(env, args[1]) : std::string("{}");
  return takeCString(env, ShiyunResolveDownloadLink(item.data(), cookies.data()));
}

napi_value VerifyLoginCookie(napi_env env, napi_callback_info info) {
  size_t argc = 2;
  napi_value args[2] = {nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  std::string platform = argc > 0 ? readString(env, args[0]) : std::string();
  std::string cookie = argc > 1 ? readString(env, args[1]) : std::string();
  return takeCString(env, ShiyunVerifyLoginCookie(platform.data(), cookie.data()));
}

napi_value ListDriveDir(napi_env env, napi_callback_info info) {
  size_t argc = 4;
  napi_value args[4] = {nullptr, nullptr, nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  std::string platform = argc > 0 ? readString(env, args[0]) : std::string();
  std::string cookie = argc > 1 ? readString(env, args[1]) : std::string();
  std::string parentID = argc > 2 ? readString(env, args[2]) : std::string();
  std::string keyword = argc > 3 ? readString(env, args[3]) : std::string();
  return takeCString(env, ShiyunListDriveDir(platform.data(), cookie.data(), parentID.data(), keyword.data()));
}

napi_value LoginWithPassword(napi_env env, napi_callback_info info) {
  size_t argc = 3;
  napi_value args[3] = {nullptr, nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  std::string platform = argc > 0 ? readString(env, args[0]) : std::string();
  std::string username = argc > 1 ? readString(env, args[1]) : std::string();
  std::string password = argc > 2 ? readString(env, args[2]) : std::string();
  return takeCString(env, ShiyunLoginWithPassword(platform.data(), username.data(), password.data()));
}

napi_value LoginXunleiPassword(napi_env env, napi_callback_info info) {
  size_t argc = 2;
  napi_value args[2] = {nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  std::string username = argc > 0 ? readString(env, args[0]) : std::string();
  std::string password = argc > 1 ? readString(env, args[1]) : std::string();
  return takeCString(env, ShiyunLoginXunleiPassword(username.data(), password.data()));
}

napi_value SendSmsCode(napi_env env, napi_callback_info info) {
  size_t argc = 2;
  napi_value args[2] = {nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  std::string platform = argc > 0 ? readString(env, args[0]) : std::string();
  std::string phone = argc > 1 ? readString(env, args[1]) : std::string();
  return takeCString(env, ShiyunSendSmsCode(platform.data(), phone.data()));
}

napi_value LoginWithSms(napi_env env, napi_callback_info info) {
  size_t argc = 2;
  napi_value args[2] = {nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  std::string platform = argc > 0 ? readString(env, args[0]) : std::string();
  std::string code = argc > 1 ? readString(env, args[1]) : std::string();
  return takeCString(env, ShiyunLoginWithSms(platform.data(), code.data()));
}

napi_value SaveShareToDrive(napi_env env, napi_callback_info info) {
  size_t argc = 4;
  napi_value args[4] = {nullptr, nullptr, nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  std::string item = argc > 0 ? readString(env, args[0]) : std::string();
  std::string cookies = argc > 1 ? readString(env, args[1]) : std::string("{}");
  std::string platform = argc > 2 ? readString(env, args[2]) : std::string();
  std::string target = argc > 3 ? readString(env, args[3]) : std::string();
  return takeCString(env, ShiyunSaveShareToDrive(item.data(), cookies.data(), platform.data(), target.data()));
}

napi_value FetchQuota(napi_env env, napi_callback_info info) {
  size_t argc = 2;
  napi_value args[2] = {nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  std::string platform = argc > 0 ? readString(env, args[0]) : std::string();
  std::string cookie = argc > 1 ? readString(env, args[1]) : std::string();
  return takeCString(env, ShiyunFetchQuota(platform.data(), cookie.data()));
}

napi_value DeleteDriveItems(napi_env env, napi_callback_info info) {
  size_t argc = 3;
  napi_value args[3] = {nullptr, nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  std::string platform = argc > 0 ? readString(env, args[0]) : std::string();
  std::string cookie = argc > 1 ? readString(env, args[1]) : std::string();
  std::string items = argc > 2 ? readString(env, args[2]) : std::string("[]");
  return takeCString(env, ShiyunDeleteDriveItems(platform.data(), cookie.data(), items.data()));
}

napi_value RenameDriveItem(napi_env env, napi_callback_info info) {
  size_t argc = 4;
  napi_value args[4] = {nullptr, nullptr, nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  std::string platform = argc > 0 ? readString(env, args[0]) : std::string();
  std::string cookie = argc > 1 ? readString(env, args[1]) : std::string();
  std::string item = argc > 2 ? readString(env, args[2]) : std::string();
  std::string newName = argc > 3 ? readString(env, args[3]) : std::string();
  return takeCString(env, ShiyunRenameDriveItem(platform.data(), cookie.data(), item.data(), newName.data()));
}

napi_value CreateFolder(napi_env env, napi_callback_info info) {
  size_t argc = 4;
  napi_value args[4] = {nullptr, nullptr, nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  std::string platform = argc > 0 ? readString(env, args[0]) : std::string();
  std::string cookie = argc > 1 ? readString(env, args[1]) : std::string();
  std::string parentID = argc > 2 ? readString(env, args[2]) : std::string();
  std::string name = argc > 3 ? readString(env, args[3]) : std::string();
  return takeCString(env, ShiyunCreateFolder(platform.data(), cookie.data(), parentID.data(), name.data()));
}

napi_value CreateShareLink(napi_env env, napi_callback_info info) {
  size_t argc = 5;
  napi_value args[5] = {nullptr, nullptr, nullptr, nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  std::string platform = argc > 0 ? readString(env, args[0]) : std::string();
  std::string cookie = argc > 1 ? readString(env, args[1]) : std::string();
  std::string items = argc > 2 ? readString(env, args[2]) : std::string("[]");
  std::string passcode = argc > 3 ? readString(env, args[3]) : std::string();
  std::string days = argc > 4 ? readString(env, args[4]) : std::string("7");
  return takeCString(env, ShiyunCreateShareLink(platform.data(), cookie.data(), items.data(), passcode.data(), days.data()));
}

napi_value MoveDriveItems(napi_env env, napi_callback_info info) {
  size_t argc = 4;
  napi_value args[4] = {nullptr, nullptr, nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  std::string platform = argc > 0 ? readString(env, args[0]) : std::string();
  std::string cookie = argc > 1 ? readString(env, args[1]) : std::string();
  std::string items = argc > 2 ? readString(env, args[2]) : std::string("[]");
  std::string dest = argc > 3 ? readString(env, args[3]) : std::string();
  return takeCString(env, ShiyunMoveDriveItems(platform.data(), cookie.data(), items.data(), dest.data()));
}

napi_value UploadLocalFile(napi_env env, napi_callback_info info) {
  size_t argc = 4;
  napi_value args[4] = {nullptr, nullptr, nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  std::string platform = argc > 0 ? readString(env, args[0]) : std::string();
  std::string cookie = argc > 1 ? readString(env, args[1]) : std::string();
  std::string parent = argc > 2 ? readString(env, args[2]) : std::string();
  std::string localPath = argc > 3 ? readString(env, args[3]) : std::string();
  return takeCString(env, ShiyunUploadLocalFile(platform.data(), cookie.data(), parent.data(), localPath.data()));
}

napi_value Init(napi_env env, napi_value exports) {
  napi_property_descriptor descriptors[] = {
    {"providers", nullptr, Providers, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"resolve", nullptr, Resolve, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"listShareDir", nullptr, ListShareDir, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"resolveDownloadLink", nullptr, ResolveDownloadLink, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"verifyLoginCookie", nullptr, VerifyLoginCookie, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"listDriveDir", nullptr, ListDriveDir, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"loginWithPassword", nullptr, LoginWithPassword, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"loginXunleiPassword", nullptr, LoginXunleiPassword, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"sendSmsCode", nullptr, SendSmsCode, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"loginWithSms", nullptr, LoginWithSms, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"saveShareToDrive", nullptr, SaveShareToDrive, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"fetchQuota", nullptr, FetchQuota, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"deleteDriveItems", nullptr, DeleteDriveItems, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"renameDriveItem", nullptr, RenameDriveItem, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"createFolder", nullptr, CreateFolder, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"createShareLink", nullptr, CreateShareLink, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"moveDriveItems", nullptr, MoveDriveItems, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"uploadLocalFile", nullptr, UploadLocalFile, nullptr, nullptr, nullptr, napi_default, nullptr},
  };
  napi_define_properties(env, exports, sizeof(descriptors) / sizeof(descriptors[0]), descriptors);
  return exports;
}

napi_module shiyunCoreModule = {
  NAPI_MODULE_VERSION,
  0,
  nullptr,
  Init,
  "shiyun_napi",
  nullptr,
  {nullptr, nullptr, nullptr, nullptr},
};

}  // namespace

extern "C" __attribute__((constructor)) void RegisterShiyunCoreModule(void) {
  napi_module_register(&shiyunCoreModule);
}
