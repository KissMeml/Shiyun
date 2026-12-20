package com.yunget.app.ui.components

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import top.yukonga.miuix.kmp.basic.TextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp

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
        label = com.yunget.app.ui.i18n.ShiyunI18n.t("分享链接 / 直链", "Share link / direct URL"),
        leadingIcon = { Icon(SharedIcons.link, contentDescription = null) },
        trailingIcon = {
            if (link.isNotEmpty()) {
                IconButton(onClick = onClear, modifier = Modifier.size(44.dp)) {
                    Icon(
                        SharedIcons.close,
                        contentDescription = com.yunget.app.ui.i18n.ShiyunI18n.t("清空链接和提取码", "Clear link and code"),
                    )
                }
            }
        },
        textStyle = MaterialTheme.typography.bodyLarge,
        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Uri),
        minLines = 2,
        maxLines = 5,
    )
}
