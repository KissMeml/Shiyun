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
import android.content.Intent
import android.net.Uri

/**
 * 应用对外的联系方式与仓库地址（引导页 / 设置页 / 关于页共用）。
 *
 * ★ 为什么要集中放：同一个仓库地址会在多个界面出现，就地写死的话改一处漏一处，
 *   所以对外入口一律从这里取常量。新增对外入口时，先往这里加常量，再到界面里引用。
 *
 * ★ 本二次开发版（Shiyun）**没有自己的社区群**，因此不设群号入口 ——
 *   上游 YunX 的社区群与本版无关，把上游群号放进来会让用户以为那是本版的支持渠道。
 *   问题反馈走 [GITHUB_REPO] 的 issue 即可。
 */
object AppLinks {

    /** Project repository: the single external entry point after removing upstream operations. */
    const val GITHUB_REPO = "https://github.com/KissMeml/Shiyun"
    const val GITHUB_REPO_DISPLAY = "github.com/KissMeml/Shiyun"

    /** Shiyun has no separate marketing site; link to the repository instead. */
    const val WEBSITE = GITHUB_REPO
    const val WEBSITE_DISPLAY = GITHUB_REPO_DISPLAY

    /** FAQ currently lives in the repository README. */
    const val FAQ_URL = GITHUB_REPO

    /** Issue tracker replaces the removed YunGet community service. */
    const val COMMUNITY_URL = "$GITHUB_REPO/issues"

    /** TurboDL is an independent MIT-licensed engine owned by its original author. */
    const val ENGINE_WEBSITE = "https://github.com/jiayuxuan123/TurboDL"
    const val ENGINE_WEBSITE_DISPLAY = "github.com/jiayuxuan123/TurboDL"
    const val ENGINE_REPO = "https://github.com/jiayuxuan123/TurboDL"

    /** No default upstream plugin marketplace: Shiyun starts without third-party plugin sources. */
    const val PLUGINS_REPO = GITHUB_REPO

    fun openRepo(context: Context): Boolean = open(context, GITHUB_REPO)

    fun openWebsite(context: Context): Boolean = open(context, WEBSITE)

    fun openEngineWebsite(context: Context): Boolean = open(context, ENGINE_WEBSITE)

    fun openPluginsRepo(context: Context): Boolean = open(context, PLUGINS_REPO)

    private fun open(context: Context, url: String): Boolean {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
        return runCatching { context.startActivity(intent) }.isSuccess
    }
}
