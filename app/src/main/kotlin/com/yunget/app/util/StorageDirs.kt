/*
 * Shiyun - 网盘分享链接解析与高速下载的 Android 应用
 * 本文件取自上游 YunX (https://github.com/CYQawa/YunX)
 * Copyright (C) 2026 CYQawa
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
import android.os.Environment
import java.io.File

/**
 * 下载目录的公共口径（内置分片下载器与 Gopeed 引擎共用，别各自写死一份）。
 *
 * 两套下载器的落盘方式完全不同 —— 内置的走 MediaStore/SAF（写 `content://`，Android 10+ 免存储权限），
 * 引擎是原生核心、**只能按真实文件路径写** —— 但**默认目录是同一个**：
 * 普通安卓设备是公共 `Download` 根目录（`/storage/emulated/0/Download/`）；
 * 卓易通容器内改为应用专属的外部私有目录（`Android/data/<包名>/files/Download`）——
 * 容器里的公共存储要由「卓易通」宿主代理授权，私有目录同 uid 免权、一定能写；
 * 无论内置下载器还是引擎，容器内都不再依赖「所有文件访问」。
 */
object StorageDirs {

    /**
     * 默认下载目录。
     *
     * 普通设备：公共 `Download` 根目录（内置下载器落点是 MediaStore 的 `RELATIVE_PATH = Download`，
     * 引擎直接拿绝对路径）。
     * 卓易通容器：应用专属目录 [containerDownloadDir]（免宿主存储授权）。
     */
    fun defaultDownloadDir(context: Context): File =
        if (ZhuoyitongEnv.isZhuoyitong(context)) containerDownloadDir(context) else publicDownloadDir()

    /** 公共 `Download` 根目录（`getExternalStoragePublicDirectory` 已废弃，但引擎必须用真实路径） */
    @Suppress("DEPRECATION")
    fun publicDownloadDir(): File =
        Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)

    /**
     * 卓易通容器内的默认下载目录：`<外部私有目录>/Download`。
     *
     * 用户可在鸿蒙侧「文件管理 → 兼容应用数据/卓易通」或卓易通的「文件互传」里找到；
     * 设不了外部私有目录（极少见）时退回内部 `filesDir/Download`。
     */
    fun containerDownloadDir(context: Context): File =
        File(context.getExternalFilesDir(null) ?: context.filesDir, "Download")

    /** 默认下载目录的绝对路径（UI 展示用） */
    fun defaultDownloadPath(context: Context): String = defaultDownloadDir(context).absolutePath

    /** 默认下载目录的短标签（设置页右侧 valueText） */
    fun defaultDownloadLabel(context: Context): String =
        if (ZhuoyitongEnv.isZhuoyitong(context)) "Download（应用专属）" else "Download"

    /** 兼容旧调用：不感知上下文的默认目录 = 公共 `Download` 根目录 */
    fun publicDownloadPath(): String = publicDownloadDir().absolutePath
}
