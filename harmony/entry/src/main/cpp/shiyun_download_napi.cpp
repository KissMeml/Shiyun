// 拾云 × TurboDL 下载引擎 HarmonyOS NAPI 桥接层。
//
// 对应上游 native/engine/src/jni.cpp，把 libturbodl_engine.so 的 C ABI（turbodl/engine.h）
// 暴露给 ArkTS 模块 `shiyun_download`。所有句柄用递增整数 ID 经注册表映射，
// 不把 64 位指针塞进 JS number。
#include <turbodl/engine.h>
#include <napi/native_api.h>

#include <atomic>
#include <cstdint>
#include <map>
#include <memory>
#include <mutex>
#include <stdexcept>
#include <string>
#include <vector>

namespace {

struct EngineInstance {
  td_engine* engine = nullptr;
  ~EngineInstance() {
    if (engine != nullptr) {
      td_engine_destroy(engine);
    }
  }
};

std::mutex g_registryMutex;
std::map<int64_t, std::shared_ptr<EngineInstance>> g_registry;
std::atomic<int64_t> g_nextHandle{0};

std::shared_ptr<EngineInstance> instanceOf(int64_t id) {
  std::lock_guard<std::mutex> lock(g_registryMutex);
  auto it = g_registry.find(id);
  if (it == g_registry.end()) {
    throw std::invalid_argument("download engine is closed or unknown");
  }
  return it->second;
}

void throwError(napi_env env, const char* message) {
  napi_throw_error(env, nullptr, message);
}

void throwCode(napi_env env, int32_t code, const char* fallback) {
  std::string message = std::string(fallback) + " (code " + std::to_string(code) + ")";
  const char* last = td_last_error();
  if (last != nullptr && last[0] != '\0') {
    message += ": ";
    message += last;
  }
  throwError(env, message.c_str());
}

void checked(napi_env env, int32_t code, const char* what) {
  if (code != TD_OK) {
    throwCode(env, code, what);
    throw std::runtime_error(what);
  }
}

double numberValue(napi_env env, napi_value value, double fallback) {
  if (value == nullptr) {
    return fallback;
  }
  napi_valuetype type = napi_undefined;
  if (napi_typeof(env, value, &type) != napi_ok || type != napi_number) {
    return fallback;
  }
  double out = fallback;
  if (napi_get_value_double(env, value, &out) != napi_ok) {
    return fallback;
  }
  return out;
}

std::string getString(napi_env env, napi_value value) {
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

std::string propString(napi_env env, napi_value obj, const char* key, const std::string& fallback = "") {
  napi_value value = nullptr;
  if (napi_get_named_property(env, obj, key, &value) != napi_ok) {
    return fallback;
  }
  napi_valuetype type = napi_undefined;
  if (napi_typeof(env, value, &type) != napi_ok || type != napi_string) {
    return fallback;
  }
  return getString(env, value);
}

double propNumber(napi_env env, napi_value obj, const char* key, double fallback) {
  napi_value value = nullptr;
  if (napi_get_named_property(env, obj, key, &value) != napi_ok) {
    return fallback;
  }
  napi_valuetype type = napi_undefined;
  if (napi_typeof(env, value, &type) != napi_ok || type != napi_number) {
    return fallback;
  }
  double out = fallback;
  if (napi_get_value_double(env, value, &out) != napi_ok) {
    return fallback;
  }
  return out;
}

bool propBool(napi_env env, napi_value obj, const char* key, bool fallback) {
  napi_value value = nullptr;
  if (napi_get_named_property(env, obj, key, &value) != napi_ok) {
    return fallback;
  }
  napi_valuetype type = napi_undefined;
  if (napi_typeof(env, value, &type) != napi_ok || type != napi_boolean) {
    return fallback;
  }
  bool out = fallback;
  if (napi_get_value_bool(env, value, &out) != napi_ok) {
    return fallback;
  }
  return out;
}

int64_t argHandle(napi_env env, napi_value value) {
  double raw = 0;
  if (napi_get_value_double(env, value, &raw) != napi_ok || raw < 0) {
    throw std::invalid_argument("invalid engine handle");
  }
  return static_cast<int64_t>(raw);
}

int64_t argInt64(napi_env env, napi_value value, const char* name) {
  double raw = 0;
  if (napi_get_value_double(env, value, &raw) != napi_ok || raw < 0) {
    throw std::invalid_argument(std::string("invalid ") + name);
  }
  return static_cast<int64_t>(raw);
}

struct HeaderInput {
  std::vector<std::string> names;
  std::vector<std::string> values;
  std::vector<td_header> headers;

  void read(napi_env env, napi_value obj) {
    if (obj == nullptr) {
      return;
    }
    napi_valuetype type = napi_undefined;
    if (napi_typeof(env, obj, &type) != napi_ok || type != napi_object) {
      return;
    }
    napi_value keys = nullptr;
    if (napi_get_property_names(env, obj, &keys) != napi_ok || keys == nullptr) {
      return;
    }
    uint32_t count = 0;
    if (napi_get_array_length(env, keys, &count) != napi_ok) {
      return;
    }
    if (count > 64) {
      throw std::invalid_argument("too many headers (max 64)");
    }
    for (uint32_t i = 0; i < count; ++i) {
      napi_value key = nullptr;
      napi_value value = nullptr;
      if (napi_get_element(env, keys, i, &key) != napi_ok) {
        continue;
      }
      if (napi_get_property(env, obj, key, &value) != napi_ok) {
        continue;
      }
      names.push_back(getString(env, key));
      values.push_back(getString(env, value));
    }
    for (size_t i = 0; i < names.size(); ++i) {
      headers.push_back(td_header{names[i].c_str(), values[i].c_str()});
    }
  }
};

struct SubmitInput {
  std::string url;
  std::string destination;
  std::string stableKey;
  std::string expectedSha256;
  HeaderInput headers;
  td_network_options network{};
  td_transfer_policy policy{};
  td_task_options options{};
  std::string username;
  std::string password;
  std::string proxy;
  std::string caBundle;
  std::string sshKnownHosts;
  std::string sshPublicKey;
  std::string sshPrivateKey;
  std::string dohUrl;
  std::string cooldownGroup;
  td_source_options source{};

  void read(napi_env env, napi_value obj) {
    url = propString(env, obj, "url");
    destination = propString(env, obj, "destination");
    stableKey = propString(env, obj, "stableKey");
    expectedSha256 = propString(env, obj, "expectedSha256");
    username = propString(env, obj, "username");
    password = propString(env, obj, "password");
    proxy = propString(env, obj, "proxy");
    caBundle = propString(env, obj, "caBundle");
    sshKnownHosts = propString(env, obj, "sshKnownHosts");
    sshPublicKey = propString(env, obj, "sshPublicKey");
    sshPrivateKey = propString(env, obj, "sshPrivateKey");
    dohUrl = propString(env, obj, "dohUrl");
    cooldownGroup = propString(env, obj, "cooldownGroup");
    if (url.empty() || destination.empty()) {
      throw std::invalid_argument("url and destination are required");
    }

    const uint32_t connections = static_cast<uint32_t>(propNumber(env, obj, "connections", 8));
    const uint32_t httpVersion = static_cast<uint32_t>(propNumber(env, obj, "httpVersion", 0));
    const bool insecureTls = propBool(env, obj, "insecureTls", false);
    const bool autoConcurrency = propBool(env, obj, "autoConcurrency", false);
    const bool skipFinalHash = propBool(env, obj, "skipFinalHash", false);
    const bool slowStart = propBool(env, obj, "slowStart", false);
    const bool disableDynamicSplit = propBool(env, obj, "disableDynamicSplit", false);
    const bool disableTailAssist = propBool(env, obj, "disableTailAssist", false);
    const uint32_t retries = static_cast<uint32_t>(propNumber(env, obj, "retries", 3));
    const uint32_t maxHost = static_cast<uint32_t>(propNumber(env, obj, "maxConnectionsPerHost", connections));

    napi_value headersValue = nullptr;
    if (napi_get_named_property(env, obj, "headers", &headersValue) == napi_ok) {
      headers.read(env, headersValue);
    }

    network = td_network_options{};
    network.struct_size = sizeof(network);
    network.abi_version = TD_ABI_VERSION;
    network.username = username.empty() ? nullptr : username.c_str();
    network.password = password.empty() ? nullptr : password.c_str();
    network.proxy = proxy.empty() ? nullptr : proxy.c_str();
    network.ca_bundle = caBundle.empty() ? nullptr : caBundle.c_str();
    network.ssh_known_hosts = sshKnownHosts.empty() ? nullptr : sshKnownHosts.c_str();
    network.ssh_public_key = sshPublicKey.empty() ? nullptr : sshPublicKey.c_str();
    network.ssh_private_key = sshPrivateKey.empty() ? nullptr : sshPrivateKey.c_str();
    network.doh_url = dohUrl.empty() ? nullptr : dohUrl.c_str();
    network.http_version = httpVersion;
    network.reserved = insecureTls ? TD_NET_INSECURE_TLS : 0u;

    policy = td_transfer_policy{};
    policy.struct_size = sizeof(policy);
    policy.abi_version = TD_ABI_VERSION;
    policy.retry_count = retries;
    policy.max_connections_per_host = maxHost;
    policy.cooldown_group = cooldownGroup.empty() ? nullptr : cooldownGroup.c_str();

    uint32_t flags = 0;
    if (autoConcurrency) flags |= TD_TRANSFER_AUTO_CONCURRENCY;
    if (skipFinalHash) flags |= TD_TRANSFER_SKIP_FINAL_HASH;
    if (slowStart) flags |= TD_TRANSFER_SLOW_START;
    if (disableDynamicSplit) flags |= TD_TRANSFER_DISABLE_DYNAMIC_SPLIT;
    if (disableTailAssist) flags |= TD_TRANSFER_DISABLE_TAIL_ASSIST;

    options = td_task_options{};
    options.struct_size = sizeof(options);
    options.abi_version = TD_ABI_VERSION;
    options.url = url.c_str();
    options.destination = destination.c_str();
    options.stable_key = stableKey.c_str();
    options.expected_sha256 = expectedSha256.empty() ? nullptr : expectedSha256.c_str();
    options.headers = headers.headers.empty() ? nullptr : headers.headers.data();
    options.header_count = static_cast<uint32_t>(headers.headers.size());
    options.connections = connections;
    const double windowBytes = propNumber(env, obj, "windowBytes", 4.0 * 1024 * 1024);
    if (windowBytes < 8192 || windowBytes > 67108864) {
      throw std::invalid_argument("windowBytes must be between 8192 and 67108864");
    }
    options.request_window_bytes = static_cast<uint64_t>(windowBytes);
    options.connect_timeout_ms = static_cast<uint32_t>(propNumber(env, obj, "connectTimeoutMs", 15000));
    options.read_timeout_ms = static_cast<uint32_t>(propNumber(env, obj, "readTimeoutMs", 30000));
    options.network = &network;
    options.policy = &policy;
    options.transfer_flags = flags;
  }

};

napi_value setNumber(napi_env env, napi_value obj, const char* key, double value) {
  napi_value number = nullptr;
  napi_create_double(env, value, &number);
  napi_set_named_property(env, obj, key, number);
  return obj;
}

napi_value setString(napi_env env, napi_value obj, const char* key, const std::string& value) {
  napi_value text = nullptr;
  napi_create_string_utf8(env, value.c_str(), value.size(), &text);
  napi_set_named_property(env, obj, key, text);
  return obj;
}

napi_value snapshotToJs(napi_env env, const td_snapshot& s) {
  napi_value obj = nullptr;
  napi_create_object(env, &obj);
  setNumber(env, obj, "taskId", static_cast<double>(s.task_id));
  setNumber(env, obj, "generation", static_cast<double>(s.generation));
  setNumber(env, obj, "state", static_cast<double>(s.state));
  setNumber(env, obj, "error", static_cast<double>(s.error));
  setNumber(env, obj, "downloadedBytes", static_cast<double>(s.downloaded_bytes));
  setNumber(env, obj, "durableBytes", static_cast<double>(s.durable_bytes));
  setNumber(env, obj, "wireBytes", static_cast<double>(s.wire_bytes));
  setNumber(env, obj, "totalBytes", static_cast<double>(s.total_bytes));
  setNumber(env, obj, "requestCount", static_cast<double>(s.request_count));
  setNumber(env, obj, "activeRequests", static_cast<double>(s.active_requests));
  setNumber(env, obj, "peakActiveRequests", static_cast<double>(s.peak_active_requests));
  setNumber(env, obj, "httpStatus", static_cast<double>(s.http_status));
  setString(env, obj, "sha256", std::string(s.sha256));
  setString(env, obj, "message", std::string(s.message));
  return obj;
}

napi_value eventToJs(napi_env env, const td_event& e) {
  napi_value obj = snapshotToJs(env, e.snapshot);
  setNumber(env, obj, "sequence", static_cast<double>(e.sequence));
  setNumber(env, obj, "kind", static_cast<double>(e.kind));
  return obj;
}

napi_value makeString(napi_env env, const std::string& value) {
  napi_value result = nullptr;
  napi_create_string_utf8(env, value.c_str(), value.size(), &result);
  return result;
}

#define NAPI_TRY_BEGIN try {
#define NAPI_TRY_END(env) \
  } catch (const std::exception& e) { \
    bool pending = false; \
    napi_is_exception_pending(env, &pending); \
    if (!pending) { \
      throwError(env, e.what()); \
    } \
    return nullptr; \
  } catch (...) { \
    bool pending = false; \
    napi_is_exception_pending(env, &pending); \
    if (!pending) { \
      throwError(env, "native download engine call failed"); \
    } \
    return nullptr; \
  }

// create(directory, maxActiveTasks, maxTotalConnections, bufferBudgetBytes) -> handle
napi_value Create(napi_env env, napi_callback_info info) {
  NAPI_TRY_BEGIN
  size_t argc = 4;
  napi_value args[4] = {nullptr, nullptr, nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  std::string dir = getString(env, args[0]);
  uint32_t tasks = static_cast<uint32_t>(numberValue(env, args[1], 4));
  uint32_t connections = static_cast<uint32_t>(numberValue(env, args[2], 32));
  uint64_t buffer = static_cast<uint64_t>(numberValue(env, args[3], 0));
  if (dir.empty()) {
    throw std::invalid_argument("checkpoint directory is required");
  }
  td_engine_options options{};
  options.struct_size = sizeof(options);
  options.abi_version = TD_ABI_VERSION;
  options.checkpoint_directory = dir.c_str();
  options.max_active_tasks = tasks;
  options.max_total_connections = connections;
  options.buffer_budget_bytes = buffer;
  auto holder = std::make_shared<EngineInstance>();
  int32_t rc = td_engine_create(&options, &holder->engine);
  if (rc != TD_OK) {
    throwCode(env, rc, "engine create failed");
    return nullptr;
  }
  int64_t id = ++g_nextHandle;
  {
    std::lock_guard<std::mutex> lock(g_registryMutex);
    g_registry[id] = holder;
  }
  napi_value result = nullptr;
  napi_create_double(env, static_cast<double>(id), &result);
  return result;
  NAPI_TRY_END(env)
}

napi_value Destroy(napi_env env, napi_callback_info info) {
  NAPI_TRY_BEGIN
  size_t argc = 1;
  napi_value args[1] = {nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  int64_t id = argHandle(env, args[0]);
  std::shared_ptr<EngineInstance> holder;
  {
    std::lock_guard<std::mutex> lock(g_registryMutex);
    auto it = g_registry.find(id);
    if (it != g_registry.end()) {
      holder = it->second;
      g_registry.erase(it);
    }
  }
  return nullptr;
  NAPI_TRY_END(env)
}

napi_value Capabilities(napi_env env, napi_callback_info info) {
  (void)info;
  const char* caps = td_engine_capabilities();
  return makeString(env, caps != nullptr ? std::string(caps) : std::string("{}"));
}

napi_value NetworkChanged(napi_env env, napi_callback_info info) {
  NAPI_TRY_BEGIN
  size_t argc = 1;
  napi_value args[1] = {nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  auto holder = instanceOf(argHandle(env, args[0]));
  checked(env, td_engine_network_changed(holder->engine), "network changed failed");
  return nullptr;
  NAPI_TRY_END(env)
}

napi_value SetSpeedLimit(napi_env env, napi_callback_info info) {
  NAPI_TRY_BEGIN
  size_t argc = 2;
  napi_value args[2] = {nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  auto holder = instanceOf(argHandle(env, args[0]));
  uint64_t bps = static_cast<uint64_t>(argInt64(env, args[1], "speed limit"));
  checked(env, td_engine_set_speed_limit(holder->engine, bps), "set speed limit failed");
  return nullptr;
  NAPI_TRY_END(env)
}

napi_value SetMaxActiveTasks(napi_env env, napi_callback_info info) {
  NAPI_TRY_BEGIN
  size_t argc = 2;
  napi_value args[2] = {nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  auto holder = instanceOf(argHandle(env, args[0]));
  int64_t tasks = argInt64(env, args[1], "max active tasks");
  if (tasks < 1 || tasks > 64) {
    throw std::invalid_argument("max active tasks must be in 1..64");
  }
  checked(env, td_engine_set_max_active_tasks(holder->engine, static_cast<uint32_t>(tasks)), "set max active tasks failed");
  return nullptr;
  NAPI_TRY_END(env)
}

napi_value TaskSetSpeedLimit(napi_env env, napi_callback_info info) {
  NAPI_TRY_BEGIN
  size_t argc = 3;
  napi_value args[3] = {nullptr, nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  auto holder = instanceOf(argHandle(env, args[0]));
  td_task_id task = static_cast<td_task_id>(argInt64(env, args[1], "task id"));
  uint64_t bps = static_cast<uint64_t>(argInt64(env, args[2], "speed limit"));
  checked(env, td_task_set_speed_limit(holder->engine, task, bps), "set task speed limit failed");
  return nullptr;
  NAPI_TRY_END(env)
}

napi_value Submit(napi_env env, napi_callback_info info) {
  NAPI_TRY_BEGIN
  size_t argc = 2;
  napi_value args[2] = {nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  auto holder = instanceOf(argHandle(env, args[0]));
  SubmitInput input;
  input.read(env, args[1]);
  td_task_id task = 0;
  int32_t rc = td_task_submit(holder->engine, &input.options, &task);
  if (rc != TD_OK) {
    throwCode(env, rc, "task submit failed");
    return nullptr;
  }
  napi_value result = nullptr;
  napi_create_double(env, static_cast<double>(task), &result);
  return result;
  NAPI_TRY_END(env)
}

napi_value Query(napi_env env, napi_callback_info info) {
  NAPI_TRY_BEGIN
  size_t argc = 2;
  napi_value args[2] = {nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  auto holder = instanceOf(argHandle(env, args[0]));
  td_task_id task = static_cast<td_task_id>(argInt64(env, args[1], "task id"));
  td_snapshot snapshot{};
  snapshot.struct_size = sizeof(snapshot);
  snapshot.abi_version = TD_ABI_VERSION;
  checked(env, td_task_query(holder->engine, task, &snapshot), "task query failed");
  return snapshotToJs(env, snapshot);
  NAPI_TRY_END(env)
}

napi_value PollInternal(napi_env env, napi_callback_info info, bool wait) {
  NAPI_TRY_BEGIN
  size_t argc = 3;
  napi_value args[3] = {nullptr, nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  auto holder = instanceOf(argHandle(env, args[0]));
  int64_t capacity = argInt64(env, args[1], "event capacity");
  if (capacity < 0 || capacity > 256) {
    throw std::invalid_argument("event capacity is invalid");
  }
  uint32_t timeoutMs = 0;
  if (wait) {
    timeoutMs = static_cast<uint32_t>(argInt64(env, args[2], "timeout"));
  }
  std::vector<td_event> events(static_cast<size_t>(capacity));
  uint32_t count = 0;
  int32_t rc = wait
      ? td_engine_wait(holder->engine, events.data(), static_cast<uint32_t>(capacity), &count, timeoutMs)
      : td_engine_poll(holder->engine, events.data(), static_cast<uint32_t>(capacity), &count);
  checked(env, rc, wait ? "engine wait failed" : "engine poll failed");
  napi_value result = nullptr;
  napi_create_array_with_length(env, count, &result);
  for (uint32_t i = 0; i < count; ++i) {
    napi_value item = eventToJs(env, events[i]);
    napi_set_element(env, result, i, item);
  }
  return result;
  NAPI_TRY_END(env)
}

napi_value Poll(napi_env env, napi_callback_info info) {
  return PollInternal(env, info, false);
}

napi_value Wait(napi_env env, napi_callback_info info) {
  return PollInternal(env, info, true);
}

napi_value Control(napi_env env, napi_callback_info info) {
  NAPI_TRY_BEGIN
  size_t argc = 3;
  napi_value args[3] = {nullptr, nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  auto holder = instanceOf(argHandle(env, args[0]));
  td_task_id task = static_cast<td_task_id>(argInt64(env, args[1], "task id"));
  uint32_t command = static_cast<uint32_t>(argInt64(env, args[2], "command"));
  checked(env, td_task_control(holder->engine, task, command), "task control failed");
  return nullptr;
  NAPI_TRY_END(env)
}

napi_value Forget(napi_env env, napi_callback_info info) {
  NAPI_TRY_BEGIN
  size_t argc = 2;
  napi_value args[2] = {nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  auto holder = instanceOf(argHandle(env, args[0]));
  td_task_id task = static_cast<td_task_id>(argInt64(env, args[1], "task id"));
  checked(env, td_task_forget(holder->engine, task), "task forget failed");
  return nullptr;
  NAPI_TRY_END(env)
}

napi_value ReplaceSource(napi_env env, napi_callback_info info) {
  NAPI_TRY_BEGIN
  size_t argc = 4;
  napi_value args[4] = {nullptr, nullptr, nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  auto holder = instanceOf(argHandle(env, args[0]));
  td_task_id task = static_cast<td_task_id>(argInt64(env, args[1], "task id"));
  std::string url = getString(env, args[2]);
  if (url.empty()) {
    throw std::invalid_argument("source url is required");
  }
  HeaderInput headers;
  if (argc >= 4) {
    headers.read(env, args[3]);
  }
  td_source_options source{};
  source.struct_size = sizeof(source);
  source.abi_version = TD_ABI_VERSION;
  source.url = url.c_str();
  source.headers = headers.headers.empty() ? nullptr : headers.headers.data();
  source.header_count = static_cast<uint32_t>(headers.headers.size());
  checked(env, td_task_replace_source(holder->engine, task, &source), "source replacement failed");
  return nullptr;
  NAPI_TRY_END(env)
}

napi_value TransferStats(napi_env env, napi_callback_info info) {
  NAPI_TRY_BEGIN
  size_t argc = 2;
  napi_value args[2] = {nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  auto holder = instanceOf(argHandle(env, args[0]));
  td_task_id task = static_cast<td_task_id>(argInt64(env, args[1], "task id"));
  td_transfer_stats stats{};
  stats.struct_size = sizeof(stats);
  stats.abi_version = TD_ABI_VERSION;
  checked(env, td_task_transfer_stats(holder->engine, task, &stats), "transfer stats failed");
  napi_value obj = nullptr;
  napi_create_object(env, &obj);
  setNumber(env, obj, "reusedBytes", static_cast<double>(stats.reused_bytes));
  setNumber(env, obj, "invalidatedBytes", static_cast<double>(stats.invalidated_bytes));
  setNumber(env, obj, "tailHandoffs", static_cast<double>(stats.tail_handoffs));
  setNumber(env, obj, "rangeBytes", static_cast<double>(stats.range_bytes));
  setNumber(env, obj, "concurrencyTarget", static_cast<double>(stats.concurrency_target));
  setNumber(env, obj, "identity", static_cast<double>(stats.identity));
  return obj;
  NAPI_TRY_END(env)
}

napi_value HttpMetrics(napi_env env, napi_callback_info info) {
  NAPI_TRY_BEGIN
  size_t argc = 2;
  napi_value args[2] = {nullptr, nullptr};
  napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
  auto holder = instanceOf(argHandle(env, args[0]));
  td_task_id task = static_cast<td_task_id>(argInt64(env, args[1], "task id"));
  td_http_metrics metrics{};
  metrics.struct_size = sizeof(metrics);
  metrics.abi_version = TD_ABI_VERSION;
  checked(env, td_task_http_metrics(holder->engine, task, &metrics), "http metrics failed");
  napi_value obj = nullptr;
  napi_create_object(env, &obj);
  setNumber(env, obj, "finishedRequests", static_cast<double>(metrics.finished_requests));
  setNumber(env, obj, "newConnections", static_cast<double>(metrics.new_connections));
  setNumber(env, obj, "negotiatedVersions", static_cast<double>(metrics.negotiated_versions));
  setNumber(env, obj, "activeStreams", static_cast<double>(metrics.active_streams));
  setNumber(env, obj, "activeConnections", static_cast<double>(metrics.active_connections));
  setNumber(env, obj, "peakConnections", static_cast<double>(metrics.peak_connections));
  return obj;
  NAPI_TRY_END(env)
}

napi_value Init(napi_env env, napi_value exports) {
  napi_property_descriptor descriptors[] = {
    {"create", nullptr, Create, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"destroy", nullptr, Destroy, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"capabilities", nullptr, Capabilities, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"networkChanged", nullptr, NetworkChanged, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"setSpeedLimit", nullptr, SetSpeedLimit, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"setMaxActiveTasks", nullptr, SetMaxActiveTasks, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"taskSetSpeedLimit", nullptr, TaskSetSpeedLimit, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"submit", nullptr, Submit, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"query", nullptr, Query, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"poll", nullptr, Poll, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"wait", nullptr, Wait, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"control", nullptr, Control, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"forget", nullptr, Forget, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"replaceSource", nullptr, ReplaceSource, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"transferStats", nullptr, TransferStats, nullptr, nullptr, nullptr, napi_default, nullptr},
    {"httpMetrics", nullptr, HttpMetrics, nullptr, nullptr, nullptr, napi_default, nullptr},
  };
  napi_define_properties(env, exports, sizeof(descriptors) / sizeof(descriptors[0]), descriptors);
  return exports;
}

napi_module g_shiyunDownloadModule = {
  NAPI_MODULE_VERSION,
  0,
  nullptr,
  Init,
  "shiyun_download",
  nullptr,
  {nullptr, nullptr, nullptr, nullptr},
};

}  // namespace

extern "C" __attribute__((constructor)) void RegisterShiyunDownloadModule(void) {
  napi_module_register(&g_shiyunDownloadModule);
}
