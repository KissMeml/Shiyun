/*
 * Shiyun - 网盘分享链接解析与高速下载的 Android 应用
 * Copyright (C) 2026 KissMeml
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU Affero General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU Affero General Public License for more details.
 *
 * You should have received a copy of the GNU Affero General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

package com.yunget.app.util

import android.content.Context
import android.content.pm.PackageManager
import android.os.Build

/**
 * 是否运行在鸿蒙 NEXT 的「卓易通」安卓兼容容器里。
 *
 * 卓易通不是模拟器，而是共享内核容器：`Build.MANUFACTURER/MODEL` 会被伪装成普通安卓设备，
 * 唯一稳定的识别点是安装来源 —— 容器内 APK 的安装包名是 `com.zhuoyi.appstore.lite`
 * （集成的商城/安装器组件）。个别版本读不到安装来源时，退回「容器宿主包是否存在」。
 *
 * 识别结果只用来切换默认策略（存储 / 权限提示），不影响普通安卓设备的行为：
 *   - 默认下载目录改为应用专属的外部私有目录（免「所有文件访问」，容器里的公共存储授权走宿主代理）；
 *   - 不再要求系统设置的「所有文件访问」。
 */
object ZhuoyitongEnv {

    /** 卓易通容器侧的安装器/商城包名（安装来源判据） */
    private const val CONTAINER_INSTALLER_PACKAGE = "com.zhuoyi.appstore.lite"

    @Volatile
    private var cached: Boolean? = null

    /** 当前进程是否处于卓易通容器。检测异常一律按「不是」处理，避免影响普通设备。 */
    fun isZhuoyitong(context: Context): Boolean {
        cached?.let { return it }
        val app = context.applicationContext
        val detected = runCatching { detect(app) }.getOrDefault(false)
        cached = detected
        return detected
    }

    /** 安装来源包名（诊断日志用；可能为 null） */
    fun installerPackage(context: Context): String? = runCatching {
        val pm = context.applicationContext.packageManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val info = pm.getInstallSourceInfo(context.packageName)
            sequenceOf(info.initiatingPackageName, info.installingPackageName, info.originatingPackageName)
                .firstOrNull { !it.isNullOrBlank() }
        } else {
            @Suppress("DEPRECATION")
            pm.getInstallerPackageName(context.packageName)
        }
    }.getOrNull()

    /** 测试用：清掉缓存，让下一次检测重新查询 PackageManager */
    internal fun invalidate() {
        cached = null
    }

    private fun detect(context: Context): Boolean {
        if (installerPackage(context) == CONTAINER_INSTALLER_PACKAGE) return true
        // 有些容器版本不向 APK 暴露真实安装来源（返回 null / com.android.shell），
        // 此时以「容器安装器包是否存在于同一用户空间」作为兜底判据。
        val pm = context.packageManager
        return runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getPackageInfo(CONTAINER_INSTALLER_PACKAGE, PackageManager.PackageInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                pm.getPackageInfo(CONTAINER_INSTALLER_PACKAGE, 0)
            }
            true
        }.getOrDefault(false)
    }
}
