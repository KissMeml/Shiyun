// MiuiX-backed compatibility components.
// Drop-in counterparts for the Material3 components used across Shiyun screens so every
// control renders with MiuiX's HyperOS styling while call sites stay readable.
@file:Suppress("DEPRECATION")

package com.yunget.app.ui.miuix

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.AlertDialogDefaults
import androidx.compose.material3.ButtonColors as M3ButtonColors
import androidx.compose.material3.ButtonDefaults as M3ButtonDefaults
import androidx.compose.material3.ButtonElevation
import androidx.compose.material3.CardColors as M3CardColors
import androidx.compose.material3.CardDefaults as M3CardDefaults
import androidx.compose.material3.CardElevation
import androidx.compose.material3.CheckboxColors as M3CheckboxColors
import androidx.compose.material3.CheckboxDefaults as M3CheckboxDefaults
import androidx.compose.material3.DividerDefaults
import androidx.compose.material3.IconButtonColors as M3IconButtonColors
import androidx.compose.material3.IconButtonDefaults as M3IconButtonDefaults
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.LocalTextStyle
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.RadioButtonColors as M3RadioButtonColors
import androidx.compose.material3.RadioButtonDefaults as M3RadioButtonDefaults
import androidx.compose.material3.SwitchColors as M3SwitchColors
import androidx.compose.material3.SwitchDefaults as M3SwitchDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.painter.Painter
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import top.yukonga.miuix.kmp.basic.Button as MiuButton
import top.yukonga.miuix.kmp.basic.ButtonColors as MiuButtonColors
import top.yukonga.miuix.kmp.basic.Card as MiuCard
import top.yukonga.miuix.kmp.basic.CardColors as MiuCardColors
import top.yukonga.miuix.kmp.basic.CardDefaults as MiuCardDefaults
import top.yukonga.miuix.kmp.basic.Checkbox as MiuCheckbox
import top.yukonga.miuix.kmp.basic.HorizontalDivider as MiuHorizontalDivider
import top.yukonga.miuix.kmp.basic.Icon as MiuIcon
import top.yukonga.miuix.kmp.basic.IconButton as MiuIconButton
import top.yukonga.miuix.kmp.basic.RadioButton as MiuRadioButton
import top.yukonga.miuix.kmp.basic.Surface as MiuSurface
import top.yukonga.miuix.kmp.basic.Switch as MiuSwitch
import top.yukonga.miuix.kmp.basic.Text as MiuText
import top.yukonga.miuix.kmp.basic.VerticalDivider as MiuVerticalDivider
import top.yukonga.miuix.kmp.theme.MiuixTheme
import androidx.compose.foundation.selection.ToggleableState

@Composable
fun Text(
    text: String,
    modifier: Modifier = Modifier,
    color: Color = Color.Unspecified,
    fontSize: TextUnit = TextUnit.Unspecified,
    fontStyle: FontStyle? = null,
    fontWeight: FontWeight? = null,
    fontFamily: FontFamily? = null,
    letterSpacing: TextUnit = TextUnit.Unspecified,
    textDecoration: TextDecoration? = null,
    textAlign: TextAlign? = null,
    lineHeight: TextUnit = TextUnit.Unspecified,
    overflow: TextOverflow = TextOverflow.Clip,
    softWrap: Boolean = true,
    maxLines: Int = Int.MAX_VALUE,
    minLines: Int = 1,
    onTextLayout: ((TextLayoutResult) -> Unit)? = null,
    style: TextStyle = MiuixTheme.textStyles.main,
) {
    MiuText(
        text = text, modifier = modifier, color = color, fontSize = fontSize, fontStyle = fontStyle,
        fontWeight = fontWeight, fontFamily = fontFamily, letterSpacing = letterSpacing,
        textDecoration = textDecoration, textAlign = textAlign, lineHeight = lineHeight,
        overflow = overflow, softWrap = softWrap, maxLines = maxLines, minLines = minLines,
        onTextLayout = onTextLayout, style = style,
    )
}

@Composable
fun Text(
    text: AnnotatedString,
    modifier: Modifier = Modifier,
    color: Color = Color.Unspecified,
    fontSize: TextUnit = TextUnit.Unspecified,
    fontStyle: FontStyle? = null,
    fontWeight: FontWeight? = null,
    fontFamily: FontFamily? = null,
    letterSpacing: TextUnit = TextUnit.Unspecified,
    textDecoration: TextDecoration? = null,
    textAlign: TextAlign? = null,
    lineHeight: TextUnit = TextUnit.Unspecified,
    overflow: TextOverflow = TextOverflow.Clip,
    softWrap: Boolean = true,
    maxLines: Int = Int.MAX_VALUE,
    minLines: Int = 1,
    onTextLayout: ((TextLayoutResult) -> Unit)? = null,
    style: TextStyle = MiuixTheme.textStyles.main,
) {
    MiuText(
        text = text, modifier = modifier, color = color, fontSize = fontSize, fontStyle = fontStyle,
        fontWeight = fontWeight, fontFamily = fontFamily, letterSpacing = letterSpacing,
        textDecoration = textDecoration, textAlign = textAlign, lineHeight = lineHeight,
        overflow = overflow, softWrap = softWrap, maxLines = maxLines, minLines = minLines,
        onTextLayout = onTextLayout, style = style,
    )
}

@Composable
fun Icon(
    imageVector: ImageVector,
    contentDescription: String?,
    modifier: Modifier = Modifier,
    tint: Color = LocalContentColor.current,
) = MiuIcon(imageVector, contentDescription, modifier, tint)

@Composable
fun Icon(
    painter: Painter,
    contentDescription: String?,
    modifier: Modifier = Modifier,
    tint: Color = LocalContentColor.current,
) = MiuIcon(painter, contentDescription, modifier, tint)

@Composable
fun Surface(
    modifier: Modifier = Modifier,
    shape: Shape = RoundedCornerShape(0.dp),
    color: Color = MaterialTheme.colorScheme.surface,
    contentColor: Color = MaterialTheme.colorScheme.onSurface,
    tonalElevation: Dp = 0.dp,
    shadowElevation: Dp = 0.dp,
    border: BorderStroke? = null,
    content: @Composable () -> Unit,
) {
    MiuSurface(
        modifier = modifier, shape = shape, color = color, contentColor = contentColor,
        border = border, shadowElevation = shadowElevation, content = content,
    )
}

@Composable
fun Surface(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    shape: Shape = RoundedCornerShape(0.dp),
    color: Color = MaterialTheme.colorScheme.surface,
    contentColor: Color = MaterialTheme.colorScheme.onSurface,
    tonalElevation: Dp = 0.dp,
    shadowElevation: Dp = 0.dp,
    border: BorderStroke? = null,
    interactionSource: androidx.compose.foundation.interaction.MutableInteractionSource? = null,
    content: @Composable () -> Unit,
) {
    MiuSurface(
        onClick = onClick, modifier = modifier, enabled = enabled, shape = shape, color = color,
        contentColor = contentColor, border = border, shadowElevation = shadowElevation,
        interactionSource = interactionSource, content = content,
    )
}

private fun buttonCorner(shape: Shape): Dp = if (shape is CircleShape) 28.dp else 16.dp

@Composable
fun Button(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    shape: Shape = M3ButtonDefaults.shape,
    colors: M3ButtonColors = M3ButtonDefaults.buttonColors(),
    elevation: ButtonElevation? = M3ButtonDefaults.buttonElevation(),
    border: BorderStroke? = null,
    contentPadding: PaddingValues = M3ButtonDefaults.ContentPadding,
    interactionSource: androidx.compose.foundation.interaction.MutableInteractionSource? = null,
    content: @Composable RowScope.() -> Unit,
) {
    val container = if (enabled) colors.containerColor else colors.disabledContainerColor
    val contentColor = if (enabled) colors.contentColor else colors.disabledContentColor
    MiuButton(
        onClick = onClick, modifier = modifier, enabled = enabled, cornerRadius = buttonCorner(shape),
        insideMargin = contentPadding,
        colors = MiuButtonColors(
            color = container, disabledColor = colors.disabledContainerColor,
            contentColor = contentColor, disabledContentColor = colors.disabledContentColor,
        ),
        content = content,
    )
}

@Composable
fun TextButton(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    shape: Shape = M3ButtonDefaults.textShape,
    colors: M3ButtonColors = M3ButtonDefaults.textButtonColors(),
    elevation: ButtonElevation? = null,
    border: BorderStroke? = null,
    contentPadding: PaddingValues = M3ButtonDefaults.TextButtonContentPadding,
    interactionSource: androidx.compose.foundation.interaction.MutableInteractionSource? = null,
    content: @Composable RowScope.() -> Unit,
) = Button(onClick, modifier, enabled, shape, colors, elevation, border, contentPadding, interactionSource, content)

@Composable
fun OutlinedButton(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    shape: Shape = M3ButtonDefaults.outlinedShape,
    colors: M3ButtonColors = M3ButtonDefaults.outlinedButtonColors(),
    elevation: ButtonElevation? = null,
    border: BorderStroke? = M3ButtonDefaults.outlinedButtonBorder(enabled),
    contentPadding: PaddingValues = M3ButtonDefaults.ContentPadding,
    interactionSource: androidx.compose.foundation.interaction.MutableInteractionSource? = null,
    content: @Composable RowScope.() -> Unit,
) = Button(onClick, modifier, enabled, shape, colors, elevation, border, contentPadding, interactionSource, content)

@Composable
fun FilledTonalButton(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    shape: Shape = M3ButtonDefaults.filledTonalShape,
    colors: M3ButtonColors = M3ButtonDefaults.filledTonalButtonColors(),
    elevation: ButtonElevation? = M3ButtonDefaults.filledTonalButtonElevation(),
    border: BorderStroke? = null,
    contentPadding: PaddingValues = M3ButtonDefaults.ContentPadding,
    interactionSource: androidx.compose.foundation.interaction.MutableInteractionSource? = null,
    content: @Composable RowScope.() -> Unit,
) = Button(onClick, modifier, enabled, shape, colors, elevation, border, contentPadding, interactionSource, content)

@Composable
fun IconButton(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    colors: M3IconButtonColors = M3IconButtonDefaults.iconButtonColors(),
    interactionSource: androidx.compose.foundation.interaction.MutableInteractionSource? = null,
    content: @Composable () -> Unit,
) {
    MiuIconButton(onClick = onClick, modifier = modifier, enabled = enabled, content = content)
}

@Composable
fun FilledIconButton(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    shape: Shape = M3IconButtonDefaults.filledShape,
    colors: M3IconButtonColors = M3IconButtonDefaults.filledIconButtonColors(),
    interactionSource: androidx.compose.foundation.interaction.MutableInteractionSource? = null,
    content: @Composable () -> Unit,
) {
    MiuIconButton(
        onClick = onClick, modifier = modifier, enabled = enabled,
        backgroundColor = colors.containerColor, content = content,
    )
}

@Composable
fun FilledTonalIconButton(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    shape: Shape = M3IconButtonDefaults.filledShape,
    colors: M3IconButtonColors = M3IconButtonDefaults.filledTonalIconButtonColors(),
    interactionSource: androidx.compose.foundation.interaction.MutableInteractionSource? = null,
    content: @Composable () -> Unit,
) = FilledIconButton(onClick, modifier, enabled, shape, colors, interactionSource, content)

@Composable
fun Switch(
    checked: Boolean,
    onCheckedChange: ((Boolean) -> Unit)?,
    modifier: Modifier = Modifier,
    thumbContent: (@Composable () -> Unit)? = null,
    enabled: Boolean = true,
    colors: M3SwitchColors = M3SwitchDefaults.colors(),
    interactionSource: androidx.compose.foundation.interaction.MutableInteractionSource? = null,
) {
    MiuSwitch(checked = checked, onCheckedChange = onCheckedChange, modifier = modifier, enabled = enabled)
}

@Composable
fun Checkbox(
    checked: Boolean,
    onCheckedChange: ((Boolean) -> Unit)?,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    colors: M3CheckboxColors = M3CheckboxDefaults.colors(),
    interactionSource: androidx.compose.foundation.interaction.MutableInteractionSource? = null,
) {
    MiuCheckbox(
        state = if (checked) ToggleableState.On else ToggleableState.Off,
        onClick = onCheckedChange?.let { cb -> { cb(!checked) } },
        modifier = modifier, enabled = enabled,
    )
}

@Composable
fun RadioButton(
    selected: Boolean,
    onClick: (() -> Unit)?,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    colors: M3RadioButtonColors = M3RadioButtonDefaults.colors(),
    interactionSource: androidx.compose.foundation.interaction.MutableInteractionSource? = null,
) {
    MiuRadioButton(selected = selected, onClick = onClick, modifier = modifier, enabled = enabled)
}

@Composable
fun HorizontalDivider(
    modifier: Modifier = Modifier,
    thickness: Dp = DividerDefaults.Thickness,
    color: Color = MaterialTheme.colorScheme.outlineVariant,
) = MiuHorizontalDivider(modifier = modifier, thickness = thickness, color = color)

@Composable
fun VerticalDivider(
    modifier: Modifier = Modifier,
    thickness: Dp = DividerDefaults.Thickness,
    color: Color = MaterialTheme.colorScheme.outlineVariant,
) = MiuVerticalDivider(modifier = modifier, thickness = thickness, color = color)

private fun cardCorner(shape: Shape): Dp = when (shape) {
    is CircleShape -> 28.dp
    is RoundedCornerShape -> 16.dp
    else -> 16.dp
}

@Composable
fun Card(
    modifier: Modifier = Modifier,
    shape: Shape = M3CardDefaults.shape,
    colors: M3CardColors = M3CardDefaults.cardColors(),
    elevation: CardElevation = M3CardDefaults.cardElevation(),
    border: BorderStroke? = null,
    content: @Composable ColumnScope.() -> Unit,
) {
    MiuCard(
        modifier = modifier, cornerRadius = cardCorner(shape), insideMargin = PaddingValues(0.dp),
        colors = MiuCardColors(colors.containerColor, colors.contentColor), content = content,
    )
}

@Composable
fun Card(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    shape: Shape = M3CardDefaults.shape,
    colors: M3CardColors = M3CardDefaults.cardColors(),
    elevation: CardElevation = M3CardDefaults.cardElevation(),
    border: BorderStroke? = null,
    interactionSource: androidx.compose.foundation.interaction.MutableInteractionSource? = null,
    content: @Composable ColumnScope.() -> Unit,
) {
    MiuCard(
        modifier = modifier, cornerRadius = cardCorner(shape), insideMargin = PaddingValues(0.dp),
        colors = MiuCardColors(colors.containerColor, colors.contentColor),
        onClick = if (enabled) onClick else null, content = content,
    )
}

@Composable
fun AlertDialog(
    onDismissRequest: () -> Unit,
    confirmButton: @Composable () -> Unit,
    modifier: Modifier = Modifier,
    dismissButton: @Composable (() -> Unit)? = null,
    icon: @Composable (() -> Unit)? = null,
    title: @Composable (() -> Unit)? = null,
    text: @Composable (() -> Unit)? = null,
    shape: Shape = AlertDialogDefaults.shape,
    containerColor: Color = AlertDialogDefaults.containerColor,
    iconContentColor: Color = AlertDialogDefaults.iconContentColor,
    titleContentColor: Color = AlertDialogDefaults.titleContentColor,
    textContentColor: Color = AlertDialogDefaults.textContentColor,
    tonalElevation: Dp = AlertDialogDefaults.TonalElevation,
    properties: DialogProperties = DialogProperties(),
) {
    Dialog(onDismissRequest = onDismissRequest, properties = properties) {
        MiuSurface(
            modifier = modifier.semantics { role = Role.Button },
            shape = shape,
            color = containerColor,
            contentColor = textContentColor,
        ) {
            Column(modifier = Modifier.padding(24.dp)) {
                if (icon != null) {
                    CompositionLocalProvider(LocalContentColor provides iconContentColor) {
                        Box(modifier = Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) { icon() }
                    }
                    Spacer(Modifier.height(12.dp))
                }
                if (title != null) {
                    CompositionLocalProvider(LocalContentColor provides titleContentColor) { title() }
                    Spacer(Modifier.height(10.dp))
                }
                if (text != null) {
                    CompositionLocalProvider(LocalContentColor provides textContentColor) { text() }
                    Spacer(Modifier.height(18.dp))
                }
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.End,
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    if (dismissButton != null) {
                        dismissButton()
                        Spacer(Modifier.width(8.dp))
                    }
                    confirmButton()
                }
            }
        }
    }
}
