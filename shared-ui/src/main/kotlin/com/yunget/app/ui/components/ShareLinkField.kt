package com.yunget.app.ui.components

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import com.yunget.app.ui.i18n.ShiyunI18n
import top.yukonga.miuix.kmp.basic.Icon
import top.yukonga.miuix.kmp.basic.IconButton
import top.yukonga.miuix.kmp.basic.TextField

@Composable
internal fun ShareLinkField(
    link: String,
    onChange: (String) -> Unit,
    onClear: () -> Unit,
    modifier: Modifier = Modifier,
) {
    TextField(
        value = link,
        onValueChange = onChange,
        modifier = modifier.fillMaxWidth(),
        label = ShiyunI18n.t("粘贴网盘分享链接或直链", "Paste a share link or direct URL"),
        useLabelAsPlaceholder = true,
        leadingIcon = { Icon(SharedIcons.link, contentDescription = null) },
        trailingIcon = {
            if (link.isNotEmpty()) {
                IconButton(onClick = onClear, modifier = Modifier.size(40.dp)) {
                    Icon(
                        SharedIcons.close,
                        contentDescription = ShiyunI18n.t("清空链接和提取码", "Clear link and code"),
                    )
                }
            }
        },
        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Uri),
        minLines = 3,
        maxLines = 5,
    )
}
