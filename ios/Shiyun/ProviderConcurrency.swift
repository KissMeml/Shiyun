import Foundation
import SwiftUI

/// 与 Android `ProviderDownloadPolicy` 对齐的分网盘并发策略。
/// 这些值只是默认安全上限，用户可在「分网盘并发」里按单个网盘覆盖、跟随全局，或关闭兜底。
struct ManagedProvider: Identifiable, Equatable {
    let key: String
    let zhName: String
    let enName: String
    let defaultSafeCap: Int
    let strictThrottle: Bool

    init(key: String, zhName: String, enName: String, defaultSafeCap: Int, strictThrottle: Bool = false) {
        self.key = key
        self.zhName = zhName
        self.enName = enName
        self.defaultSafeCap = defaultSafeCap
        self.strictThrottle = strictThrottle
    }

    var id: String { key }
    var displayName: String { L10n.t(zhName, enName) }
}

enum ProviderConcurrencyPolicy {
    static let maxConnections = 512

    static let managedProviders: [ManagedProvider] = [
        ManagedProvider(key: "xunlei", zhName: "迅雷网盘", enName: "Xunlei Drive", defaultSafeCap: 8, strictThrottle: true),
        ManagedProvider(key: "baidu", zhName: "百度网盘", enName: "Baidu Netdisk", defaultSafeCap: 4, strictThrottle: true),
        ManagedProvider(key: "pikpak", zhName: "PikPak", enName: "PikPak", defaultSafeCap: 8, strictThrottle: true),
        ManagedProvider(key: "aliyun", zhName: "阿里云盘", enName: "Aliyun Drive", defaultSafeCap: 8, strictThrottle: true),
        ManagedProvider(key: "ctfile", zhName: "城通网盘", enName: "Ctfile", defaultSafeCap: 8, strictThrottle: true),
        ManagedProvider(key: "uc", zhName: "UC 网盘", enName: "UC Drive", defaultSafeCap: 128, strictThrottle: true),
        ManagedProvider(key: "pan115", zhName: "115 网盘", enName: "115 Drive", defaultSafeCap: 16, strictThrottle: true),
        ManagedProvider(key: "pan123", zhName: "123 云盘", enName: "123 Pan", defaultSafeCap: 32),
        ManagedProvider(key: "c139", zhName: "139 移动云盘", enName: "China Mobile 139", defaultSafeCap: 32),
        ManagedProvider(key: "guangya", zhName: "光鸭云盘", enName: "Guangya Drive", defaultSafeCap: 32),
        ManagedProvider(key: "ilanzou", zhName: "蓝奏优享", enName: "Lanzou Pro", defaultSafeCap: 32),
        ManagedProvider(key: "lanzou", zhName: "蓝奏云", enName: "Lanzou", defaultSafeCap: 32),
        ManagedProvider(key: "feijipan", zhName: "小飞机网盘", enName: "Feijipan", defaultSafeCap: 32),
        ManagedProvider(key: "tianyi", zhName: "天翼云盘", enName: "Tianyi Drive", defaultSafeCap: 64),
        ManagedProvider(key: "wopan", zhName: "联通沃盘", enName: "WoPan", defaultSafeCap: 64),
        ManagedProvider(key: "weiyun", zhName: "腾讯微云", enName: "Weiyun", defaultSafeCap: 64),
        ManagedProvider(key: "quark", zhName: "夸克网盘", enName: "Quark Drive", defaultSafeCap: 32),
    ]

    private static let byKey: [String: ManagedProvider] = Dictionary(
        uniqueKeysWithValues: managedProviders.map { ($0.key, $0) }
    )

    static var tiers: [Int] { [8, 16, 32, 64, 128, 256, 512] }

    static func provider(for platform: String) -> ManagedProvider? {
        byKey[normalizedPlatform(platform)]
    }

    static func normalizedPlatform(_ raw: String) -> String {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        // 兼容少量历史标签写法。
        switch value {
        case "115": return "pan115"
        case "123", "123pan": return "pan123"
        case "139": return "c139"
        case "aliyunpan": return "aliyun"
        default: return value
        }
    }

    /// 与 Android `ProviderDownloadPolicy.sourceKey` 对齐：优先看平台标识，其次按直链域名识别网盘来源。
    static func sourceKey(platform: String, url: String = "") -> String? {
        let key = normalizedPlatform(platform)
        if byKey[key] != nil { return key }
        guard let host = URL(string: url)?.host?.lowercased() else { return nil }
        func under(_ domain: String) -> Bool { host == domain || host.hasSuffix("." + domain) }
        if under("quark.cn") { return "quark" }
        if under("uc.cn") || under("ucweb.com") { return "uc" }
        if under("xunlei.com") || under("sandai.net") { return "xunlei" }
        if under("baidu.com") || under("baidupcs.com") || under("baidubce.com") { return "baidu" }
        if under("115.com") || under("115cdn.com") || under("115cdn.net") || under("115rc.com") { return "pan115" }
        if under("139.com") || under("mcloud.139.com") || under("yun.139.com") || under("caiyun.139.com") { return "c139" }
        if under("mypikpak.com") || under("mypikpak.net") || under("pikpakdrive.com") { return "pikpak" }
        if under("alipan.com") || under("aliyundrive.com") || under("aliyundrive.net") || under("aliyundrive.cloud") { return "aliyun" }
        if under("189.cn") || under("cloud.189.cn") { return "tianyi" }
        if under("wo.cn") || under("wocloud.cn") { return "wopan" }
        if under("weiyun.com") || under("ftn.qq.com") { return "weiyun" }
        if under("ctfile.com") || under("ctfile.net") || under("545c.com") || under("400gb.com") || under("pipipan.com") { return "ctfile" }
        if under("guangyapan.com") { return "guangya" }
        if under("ilanzou.com") { return "ilanzou" }
        if under("feijipan.com") || under("feijix.com") { return "feijipan" }
        if under("lanzou.com") || host.contains("lanzou") || host.contains("lanzoux") || host.contains("lanzoui") { return "lanzou" }
        if host.range(of: #"(?:^|\.)123(?:pan|\d+)\.(?:com|cn)$"#, options: .regularExpression) != nil { return "pan123" }
        return nil
    }

    /// 计算某个平台实际生效的连接数（与 Android 同一套规则）：
    /// 1. 用户设置了 1..512 的自定义值 → 直接用（绕过安全封顶）；
    /// 2. 用户设为 0（跟随全局）→ 用全局线程数；全局为「自动」时回落到该网盘默认；
    /// 3. 未单独设置 → 全局为手动值时按安全封顶取 min（关闭兜底则不封顶）；全局为自动时用网盘默认；
    /// 4. 严格限流网盘（迅雷/百度等）在 failures > 0 时先收敛到安全上限，再逐轮减半。
    static func effectiveConnections(
        platform: String,
        globalThreads: Int,
        safeCapEnabled: Bool,
        overrides: [String: Int],
        failures: Int = 0
    ) -> Int {
        let key = normalizedPlatform(platform)
        let cap = byKey[key]?.defaultSafeCap ?? 32
        let global = max(0, min(maxConnections, globalThreads))
        var resolved: Int
        if let custom = overrides[key] {
            if custom == 0 {
                resolved = global > 0 ? global : cap
            } else {
                resolved = max(1, min(maxConnections, custom))
            }
        } else if key == "uc" && safeCapEnabled {
            resolved = max(1, min(maxConnections, cap))
        } else if global > 0 {
            resolved = safeCapEnabled ? max(1, min(global, cap)) : global
        } else {
            resolved = max(1, cap)
        }
        if let profile = byKey[key], profile.strictThrottle, failures > 0 {
            let afterLimit = min(resolved, profile.defaultSafeCap)
            let shift = resolved > profile.defaultSafeCap ? failures - 1 : failures
            resolved = max(1, afterLimit >> min(max(shift, 0), 3))
        }
        return resolved
    }
}

/// 分网盘并发设置的持久化（UserDefaults）。
enum ProviderConcurrencySettings {
    static let safeCapKey = "ios_provider_safe_cap_enabled"
    static let overridesKey = "ios_provider_thread_overrides"
    static let globalThreadsKey = "ios_download_threads"

    static func safeCapEnabled() -> Bool {
        if let value = UserDefaults.standard.object(forKey: safeCapKey) as? Bool {
            return value
        }
        return true
    }

    static func setSafeCapEnabled(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: safeCapKey)
    }

    static func overrides() -> [String: Int] {
        guard let raw = UserDefaults.standard.dictionary(forKey: overridesKey) else { return [:] }
        var result: [String: Int] = [:]
        for (key, value) in raw {
            if let intValue = value as? Int {
                result[key] = intValue
            } else if let number = value as? NSNumber {
                result[key] = number.intValue
            }
        }
        return result
    }

    static func setOverrides(_ value: [String: Int]) {
        if value.isEmpty {
            UserDefaults.standard.removeObject(forKey: overridesKey)
        } else {
            UserDefaults.standard.set(value, forKey: overridesKey)
        }
    }
}

/// 分网盘并发设置页（iOS 版「分网盘并发快捷调节」）。
struct ProviderConcurrencyView: View {
    @AppStorage("ios_download_threads") private var globalThreads = 0
    @State private var safeCapEnabled = ProviderConcurrencySettings.safeCapEnabled()
    @State private var overrides = ProviderConcurrencySettings.overrides()

    var body: some View {
        Form {
            Section {
                Toggle(isOn: Binding(
                    get: { safeCapEnabled },
                    set: { newValue in
                        safeCapEnabled = newValue
                        ProviderConcurrencySettings.setSafeCapEnabled(newValue)
                    }
                )) {
                    HStack(spacing: 12) {
                        SettingsGlyph(
                            systemName: "lock.shield.fill",
                            colors: [ShiyunPalette.green, ShiyunPalette.mint]
                        )
                        Text(L10n.t("启用分网盘默认安全兜底", "Use per-drive safe caps"))
                            .font(.body)
                            .foregroundColor(.primary)
                    }
                }
                Text(safeCapDescription)
                    .font(.caption)
                    .foregroundColor(.secondary)
            } header: {
                Text(L10n.t("安全兜底", "Safe caps"))
            } footer: {
                Text(L10n.t(
                    "未单独设置的网盘使用推荐上限；手动全局线程时生效。全局为「自动」时始终按各网盘默认上限执行。",
                    "Unconfigured drives use recommended caps when a manual global thread count is set. Auto always follows per-drive defaults."
                ))
            }

            Section {
                ForEach(ProviderConcurrencyPolicy.managedProviders) { provider in
                    providerRow(provider)
                }
            } header: {
                Text(L10n.t("分网盘并发", "Per-drive concurrency"))
            } footer: {
                Text(L10n.t(
                    "点选每个网盘的档位即可覆盖默认值：默认 = 推荐安全上限，跟随全局 = 用设置页的全局线程数，或直接选 8–512。修改只影响之后新添加的任务。",
                    "Tap a tier to override the default: Default = recommended cap, Follow global = use the global thread count in Settings, or pick 8–512. Applies to new downloads only."
                ))
            }

            Section {
                Button {
                    overrides = [:]
                    ProviderConcurrencySettings.setOverrides([:])
                    safeCapEnabled = true
                    ProviderConcurrencySettings.setSafeCapEnabled(true)
                } label: {
                    Label(L10n.t("恢复全部默认", "Reset all to defaults"), systemImage: "arrow.counterclockwise")
                }
            }
        }
        .tint(ShiyunPalette.blue)
        .navigationTitle(L10n.t("分网盘并发", "Per-drive concurrency"))
        .onAppear {
            safeCapEnabled = ProviderConcurrencySettings.safeCapEnabled()
            overrides = ProviderConcurrencySettings.overrides()
        }
    }

    private var safeCapDescription: String {
        if !safeCapEnabled {
            return L10n.t(
                "已关闭兜底：手动全局线程时，未单独设置的网盘全部跟随全局 \(globalThreads) 线程。",
                "Safe caps off: unconfigured drives follow the manual global (\(globalThreads) threads)."
            )
        }
        if globalThreads > 0 {
            return L10n.t(
                "已开启：未单独设置的网盘不超过各自推荐上限；全局当前 \(globalThreads) 线程。",
                "On: unconfigured drives are capped at their recommended limits; global is \(globalThreads) threads."
            )
        }
        return L10n.t(
            "当前全局为「自动」：各网盘按推荐上限执行。",
            "Global is Auto: each drive uses its recommended cap."
        )
    }

    @ViewBuilder
    private func providerRow(_ provider: ManagedProvider) -> some View {
        let effective = ProviderConcurrencyPolicy.effectiveConnections(
            platform: provider.key,
            globalThreads: globalThreads,
            safeCapEnabled: safeCapEnabled,
            overrides: overrides
        )
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                ProviderLogoTile(platform: provider.key, size: 26)
                Text(provider.displayName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer(minLength: 8)
                Text(statusText(provider: provider, effective: effective))
                    .font(.caption)
                    .foregroundColor(ShiyunPalette.blue)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    tierChip(
                        L10n.t("默认(\(provider.defaultSafeCap))", "Default (\(provider.defaultSafeCap))"),
                        selected: overrides[provider.key] == nil,
                        action: { updateOverride(provider.key, value: nil) }
                    )
                    tierChip(
                        L10n.t("跟随全局", "Follow global"),
                        selected: overrides[provider.key] == 0,
                        action: { updateOverride(provider.key, value: 0) }
                    )
                    ForEach(ProviderConcurrencyPolicy.tiers, id: \.self) { tier in
                        tierChip(
                            "\(tier)",
                            selected: overrides[provider.key] == tier,
                            action: { updateOverride(provider.key, value: tier) }
                        )
                    }
                }
                .padding(.vertical, 1)
            }
        }
        .padding(.vertical, 4)
    }

    private func statusText(provider: ManagedProvider, effective: Int) -> String {
        if let custom = overrides[provider.key] {
            if custom == 0 {
                if globalThreads > 0 {
                    return L10n.t("跟随全局（当前 \(effective) 线程）", "Follow global (now \(effective) threads)")
                }
                return L10n.t("跟随全局 / 自动（当前 \(effective) 线程）", "Follow global / Auto (now \(effective) threads)")
            }
            return L10n.t("自定义 \(custom) 线程", "Custom \(custom) threads")
        }
        if safeCapEnabled {
            return L10n.t("推荐默认（上限 \(provider.defaultSafeCap)，当前 \(effective)）",
                          "Default (cap \(provider.defaultSafeCap), now \(effective))")
        }
        if globalThreads > 0 {
            return L10n.t("跟随全局（当前 \(effective) 线程）", "Follow global (now \(effective) threads)")
        }
        return L10n.t("推荐默认（当前 \(effective)）", "Default (now \(effective))")
    }

    private func updateOverride(_ key: String, value: Int?) {
        var next = overrides
        if let value {
            next[key] = value
        } else {
            next.removeValue(forKey: key)
        }
        overrides = next
        ProviderConcurrencySettings.setOverrides(next)
    }

    private func tierChip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(selected ? .semibold : .regular)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule().fill(selected ? ShiyunPalette.blue.opacity(0.16) : Color(UIColor.secondarySystemFill))
                )
                .overlay(
                    Capsule().stroke(
                        selected ? ShiyunPalette.blue.opacity(0.5) : Color.clear,
                        lineWidth: 0.8
                    )
                )
                .foregroundColor(selected ? ShiyunPalette.blue : .primary)
        }
        .buttonStyle(.plain)
    }
}
