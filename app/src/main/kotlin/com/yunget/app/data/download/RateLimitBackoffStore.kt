package com.yunget.app.data.download

import android.content.Context
import java.util.Locale

/**
 * 跨进程保存「按来源的限流退让档位」。
 *
 * 进程被杀/重启后，同一网盘来源再次恢复任务时如果只依赖内存计数会归零，
 * 用户为易风控网盘设置的并发覆盖（例如迅雷 512）会原样重新拉满、再次触发 503。
 * 这里把失败次数落盘：恢复任务仍按退让后的低并发起步，成功后清除。
 */
internal class RateLimitBackoffStore(
    context: Context,
    private val nowMs: () -> Long = System::currentTimeMillis,
) {
    private val prefs = context.applicationContext
        .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    /** 返回仍在有效期内的限流失败次数；过期条目顺手清掉。 */
    fun failures(sourceKey: String): Int {
        val key = normalize(sourceKey) ?: return 0
        val failures = prefs.getInt(KEY_FAILURES_PREFIX + key, 0)
        if (failures <= 0) return 0
        val updatedAt = prefs.getLong(KEY_UPDATED_PREFIX + key, 0L)
        if (updatedAt <= 0L || nowMs() - updatedAt > FAILURE_TTL_MS) {
            prefs.edit()
                .remove(KEY_FAILURES_PREFIX + key)
                .remove(KEY_UPDATED_PREFIX + key)
                .apply()
            return 0
        }
        return failures.coerceIn(1, MAX_FAILURES)
    }

    fun recordFailure(sourceKey: String, failures: Int) {
        val key = normalize(sourceKey) ?: return
        prefs.edit()
            .putInt(KEY_FAILURES_PREFIX + key, failures.coerceIn(1, MAX_FAILURES))
            .putLong(KEY_UPDATED_PREFIX + key, nowMs())
            .apply()
    }

    fun clear(sourceKey: String) {
        val key = normalize(sourceKey) ?: return
        prefs.edit()
            .remove(KEY_FAILURES_PREFIX + key)
            .remove(KEY_UPDATED_PREFIX + key)
            .apply()
    }

    private fun normalize(sourceKey: String): String? {
        val key = sourceKey.trim().lowercase(Locale.ROOT)
        return key.takeIf { it.isNotEmpty() }
    }

    companion object {
        const val MAX_FAILURES = 5
        const val FAILURE_TTL_MS = 30L * 60L * 1000L
        private const val PREFS_NAME = "yunget_rate_limit_backoff"
        private const val KEY_FAILURES_PREFIX = "failures_"
        private const val KEY_UPDATED_PREFIX = "updated_"
    }
}
