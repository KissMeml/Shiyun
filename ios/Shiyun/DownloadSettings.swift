import Foundation

/// iOS 传输参数设置（与 Android 下载设置对齐的常用项）：
/// 最大同时下载任务数、全局限速、失败重试次数与慢启动开关。
/// 关键值存 UserDefaults，下载器在创建引擎/提交任务时读取最新值。
enum DownloadSettings {
    static let maxActiveTasksKey = "ios_max_active_tasks"
    static let speedLimitKBpsKey = "ios_speed_limit_kbps"
    static let retryCountKey = "ios_retry_count"
    static let slowStartKey = "ios_slow_start"
    static let baiduLimitHintDismissedKey = "ios_baidu_limit_hint_dismissed"

    static let maxActiveTasksOptions = [1, 2, 3, 4, 6, 8]
    static let speedLimitKBpsOptions = [0, 256, 512, 1024, 2048, 4096, 8192, 16384]
    static let retryCountOptions = [0, 1, 2, 3, 5, 10]

    static var maxActiveTasks: Int {
        guard UserDefaults.standard.object(forKey: maxActiveTasksKey) != nil else { return 1 }
        return max(1, min(8, UserDefaults.standard.integer(forKey: maxActiveTasksKey)))
    }

    static var speedLimitKBps: Int {
        guard UserDefaults.standard.object(forKey: speedLimitKBpsKey) != nil else { return 0 }
        return max(0, UserDefaults.standard.integer(forKey: speedLimitKBpsKey))
    }

    static var speedLimitBytesPerSecond: UInt64 {
        let kbps = speedLimitKBps
        return kbps > 0 ? UInt64(kbps) * 1024 : 0
    }

    static var retryCount: Int {
        guard UserDefaults.standard.object(forKey: retryCountKey) != nil else { return 5 }
        return max(0, min(20, UserDefaults.standard.integer(forKey: retryCountKey)))
    }

    static var slowStart: Bool {
        UserDefaults.standard.bool(forKey: slowStartKey)
    }

    static var baiduLimitHintDismissed: Bool {
        get { UserDefaults.standard.bool(forKey: baiduLimitHintDismissedKey) }
        set { UserDefaults.standard.set(newValue, forKey: baiduLimitHintDismissedKey) }
    }
}
