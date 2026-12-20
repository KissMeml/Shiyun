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

import android.util.Base64

/**
 * 「安全提示」弹窗的文本常量（异或 + Base64 存表，运行时解密）。
 *
 * ★ 为什么加密存：安全提示的作用是告诉用户「本应用免费、官方来源在哪」，
 *   二次打包者最先改的就是这几句（换成自己的收费渠道），明文常量改起来一行就够；
 *   存成密文至少要先把解密逻辑读一遍，抬高了「顺手改文案」的成本。
 * ★ 只保留 [SafetyNoticeDialog] 真正用到的那几条：上游 TextCipher 里还有一批
 *   与「防篡改探测 / 动态加载」相关的路径常量，那是上游别的机制在用的，
 *   本二次开发版没有对应实现，整表搬过来只会留一堆无人引用的死常量。
 *   若以后移植那些机制，把对应常量按同样方式补进来即可（K 表必须与上游一致）。
 * ★ 本版把 [dBody] / [dUrl] 里的仓库地址换成了**本二次开发版的仓库**
 *   （与「关于」页一致）：弹窗要让用户去核对的是自己这个版本从哪里来的。
 */
internal object TextCipher {

    // Shiyun: plain strings (no longer encrypted upstream copy). The storage key keeps the
    // legacy key name so previously acknowledged installs do not see the notice again.
    private const val P_NOTICE_FLAG = "shiyun_safety_notice_ack"

    val pNoticeFlag get() = P_NOTICE_FLAG
    val dTitle get() = "安全提示"
    val dOfficial get() = "拾云 · 开源版"
    val dBody get() = "本应用完全免费并开源，项目地址：\nhttps://github.com/KissMeml/Shiyun\n若您从非官方渠道获取并被要求付费，说明您下载了被篡改的版本，请立即卸载。"
    val dBtn get() = "我知道了"
    val dCountdown get() = "%d 秒后可关闭"
    val dUrl get() = "https://github.com/KissMeml/Shiyun"
    val dCopied get() = "已复制仓库地址"
    val dCopy get() = "复制链接"
}
