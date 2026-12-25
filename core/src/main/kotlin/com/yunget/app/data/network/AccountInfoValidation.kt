/*
 * YunX (云析) - A network drive share-link parser and high-speed downloader for Android.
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

package com.yunget.app.data.network

import org.json.JSONObject

/**
 * 解析并校验夸克 / UC 的 `/account/info` 响应，返回昵称；**游客态返回 null**。
 *
 * 为什么不能只看 Cookie 里有没有 `__pus` / `__puus`：
 * 这两个字段在未登录（游客）会话里也会下发；旧流程再给 `null` 昵称兜底成
 * 「夸克用户 / UC用户」，结果把游客 Cookie 保存成已登录账号，
 * 打开网盘全部 401 / `require login [guest]`（QQ 群视频 2026-12-25）。
 * 必须与 Go 解析器 `verifyQuarkUCAccountInfo` 一致：success=true（或 code=OK）
 * 且至少拿到昵称、账号标识或容量之一，才算真实登录态。
 */
internal fun parseQuarkUcAccountInfo(body: String?, fallbackNickname: String): String? {
    if (body.isNullOrBlank()) return null
    val json = runCatching { JSONObject(body) }.getOrNull() ?: return null
    val ok = json.optBoolean("success", false) ||
        json.optString("code").trim().equals("OK", ignoreCase = true)
    if (!ok) return null
    val data = json.optJSONObject("data") ?: return null
    val nickname = data.optString("nickname").trim()
    if (nickname.isNotEmpty()) return nickname
    val hasId = nonEmptyAccountId(data.opt("uid")) ||
        nonEmptyAccountId(data.opt("user_id")) ||
        nonEmptyAccountId(data.opt("userId")) ||
        data.optString("openid").trim().isNotEmpty() ||
        data.optString("mobile").trim().isNotEmpty()
    val hasCapacity = data.optLong("total_capacity") > 0 ||
        data.optLong("use_capacity") > 0 ||
        data.optLong("totalCapacity") > 0 ||
        data.optLong("useCapacity") > 0
    return if (hasId || hasCapacity) fallbackNickname else null
}

private fun nonEmptyAccountId(value: Any?): Boolean {
    if (value == null || value == JSONObject.NULL) return false
    val text = value.toString().trim()
    return text.isNotEmpty() && text != "0"
}
