// MiuiX-backed compatibility components.
// Drop-in counterparts for the Material3 components used across Shiyun screens so every
// control renders with MiuiX's HyperOS styling while call sites stay readable.
@file:Suppress("DEPRECATION")

package com.yunget.app.ui.miuix

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Indication
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsFocusedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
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
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.takeOrElse
import androidx.compose.ui.graphics.painter.Painter
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.input.pointer.PointerEventPass
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.DpOffset
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntRect
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.compose.ui.window.Popup
import androidx.compose.ui.window.PopupPositionProvider
import androidx.compose.ui.window.PopupProperties
import com.yunget.app.ui.navigation.LocalDialogMaxWidth
import top.yukonga.miuix.kmp.basic.Button as MiuButton
import top.yukonga.miuix.kmp.basic.ButtonColors as MiuButtonColors
import top.yukonga.miuix.kmp.basic.Card as MiuCard
import top.yukonga.miuix.kmp.basic.CardColors as MiuCardColors
import top.yukonga.miuix.kmp.basic.CardDefaults as MiuCardDefaults
import top.yukonga.miuix.kmp.basic.Checkbox as MiuCheckbox
import top.yukonga.miuix.kmp.basic.CircularProgressIndicator as MiuCircularProgressIndicator
import top.yukonga.miuix.kmp.basic.HorizontalDivider as MiuHorizontalDivider
import top.yukonga.miuix.kmp.basic.Icon as MiuIcon
import top.yukonga.miuix.kmp.basic.IconButton as MiuIconButton
import top.yukonga.miuix.kmp.basic.LinearProgressIndicator as MiuLinearProgressIndicator
import top.yukonga.miuix.kmp.basic.ProgressIndicatorDefaults
import top.yukonga.miuix.kmp.basic.RadioButton as MiuRadioButton
import top.yukonga.miuix.kmp.basic.Surface as MiuSurface
import top.yukonga.miuix.kmp.basic.Switch as MiuSwitch
import top.yukonga.miuix.kmp.basic.Text as MiuText
import top.yukonga.miuix.kmp.basic.TextField as MiuTextField
import top.yukonga.miuix.kmp.basic.TextFieldDefaults as MiuTextFieldDefaults
import top.yukonga.miuix.kmp.basic.VerticalDivider as MiuVerticalDivider
import top.yukonga.miuix.kmp.theme.LocalContentColor as MiuixLocalContentColor
import top.yukonga.miuix.kmp.theme.MiuixTheme
import top.yukonga.miuix.kmp.utils.MiuixIndication
import androidx.compose.ui.state.ToggleableState

val LocalMiuixTextStyle = staticCompositionLocalOf<TextStyle?> { null }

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
    style: TextStyle = LocalMiuixTextStyle.current ?: MiuixTheme.textStyles.main,
) {
    MiuText(
        text = text, modifier = modifier, color = color, fontSize = fontSize, fontStyle = fontStyle,
        fontWeight = fontWeight, fontFamily = fontFamily, letterSpacing = letterSpacing,
        textDecoration = textDecoration, textAlign = textAlign, lineHeight = lineHeight,
        overflow = overflow, softWrap = softWrap, maxLines = maxLines, minLines = minLines,
        onTextLayout = onTextLayout ?: {}, style = style,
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
    style: TextStyle = LocalMiuixTextStyle.current ?: MiuixTheme.textStyles.main,
) {
    MiuText(
        text = text, modifier = modifier, color = color, fontSize = fontSize, fontStyle = fontStyle,
        fontWeight = fontWeight, fontFamily = fontFamily, letterSpacing = letterSpacing,
        textDecoration = textDecoration, textAlign = textAlign, lineHeight = lineHeight,
        overflow = overflow, softWrap = softWrap, maxLines = maxLines, minLines = minLines,
        onTextLayout = onTextLayout ?: {}, style = style,
    )
}

@Composable
fun Icon(
    imageVector: ImageVector,
    contentDescription: String?,
    modifier: Modifier = Modifier,
    tint: Color = MiuixLocalContentColor.current,
) = MiuIcon(imageVector, contentDescription, modifier, tint)

@Composable
fun Icon(
    painter: Painter,
    contentDescription: String?,
    modifier: Modifier = Modifier,
    tint: Color = MiuixLocalContentColor.current,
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

private fun buttonCorner(shape: Shape): Dp = 16.dp

private enum class DialogActionSlot { None, Confirm, Dismiss }

/** Marks which AlertDialog action slot is being rendered so both buttons share one MiuiX pill layout. */
private val LocalDialogActionSlot = staticCompositionLocalOf { DialogActionSlot.None }

@Composable
fun Button(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    shape: Shape = M3ButtonDefaults.shape,
    colors: M3ButtonColors = M3ButtonDefaults.buttonColors(),
    elevation: ButtonElevation? = M3ButtonDefaults.buttonElevation(),
    border: BorderStroke? = null,
    contentPadding: PaddingValues = PaddingValues(horizontal = 12.dp, vertical = 8.dp),
    interactionSource: androidx.compose.foundation.interaction.MutableInteractionSource? = null,
    content: @Composable RowScope.() -> Unit,
) {
    val slot = LocalDialogActionSlot.current
    val inDialog = slot != DialogActionSlot.None
    val dialogSecondaryContainer = MiuixTheme.colorScheme.secondaryContainer
    val dialogSecondaryContent = MiuixTheme.colorScheme.onSecondaryContainer
    val rawContainer = if (slot == DialogActionSlot.Dismiss) dialogSecondaryContainer else colors.containerColor
    val rawContent = if (slot == DialogActionSlot.Dismiss) dialogSecondaryContent else colors.contentColor
    val container = if (enabled) rawContainer else colors.disabledContainerColor
    val contentColor = if (enabled) rawContent else colors.disabledContentColor
    val corner = RoundedCornerShape(if (inDialog) 23.dp else buttonCorner(shape))
    val borderModifier = border?.let { Modifier.border(it, corner) } ?: Modifier
    MiuButton(
        onClick = onClick,
        modifier = (if (inDialog) modifier.fillMaxWidth().heightIn(min = 46.dp) else modifier).then(borderModifier),
        enabled = enabled,
        cornerRadius = if (inDialog) 23.dp else buttonCorner(shape),
        insideMargin = if (inDialog) PaddingValues(horizontal = 8.dp, vertical = 10.dp) else contentPadding,
        colors = MiuButtonColors(
            color = container, disabledColor = colors.disabledContainerColor,
            contentColor = contentColor, disabledContentColor = colors.disabledContentColor,
        ),
        content = {
            CompositionLocalProvider(
                MiuixLocalContentColor provides contentColor,
                LocalContentColor provides contentColor,
            ) {
                content()
            }
        },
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
    contentPadding: PaddingValues = PaddingValues(horizontal = 10.dp, vertical = 6.dp),
    interactionSource: androidx.compose.foundation.interaction.MutableInteractionSource? = null,
    content: @Composable RowScope.() -> Unit,
) {
    val slot = LocalDialogActionSlot.current
    val effectiveColors = when (slot) {
        DialogActionSlot.Confirm -> M3ButtonDefaults.buttonColors(
            containerColor = MaterialTheme.colorScheme.primary,
            contentColor = MaterialTheme.colorScheme.onPrimary,
        )
        DialogActionSlot.Dismiss -> M3ButtonDefaults.buttonColors(
            containerColor = MiuixTheme.colorScheme.secondaryContainer,
            contentColor = MiuixTheme.colorScheme.onSecondaryContainer,
        )
        DialogActionSlot.None -> colors
    }
    Button(onClick, modifier, enabled, shape, effectiveColors, elevation, border, contentPadding, interactionSource, content)
}

@Composable
fun OutlinedButton(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    shape: Shape = M3ButtonDefaults.outlinedShape,
    colors: M3ButtonColors = M3ButtonDefaults.outlinedButtonColors(
        containerColor = MaterialTheme.colorScheme.primary.copy(alpha = 0.06f),
        contentColor = MaterialTheme.colorScheme.primary,
    ),
    elevation: ButtonElevation? = null,
    border: BorderStroke? = BorderStroke(1.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.45f)),
    contentPadding: PaddingValues = PaddingValues(horizontal = 12.dp, vertical = 8.dp),
    interactionSource: androidx.compose.foundation.interaction.MutableInteractionSource? = null,
    content: @Composable RowScope.() -> Unit,
) = Button(onClick, modifier, enabled, shape, colors, elevation, border, contentPadding, interactionSource, content)

@Composable
fun FilledTonalButton(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    shape: Shape = M3ButtonDefaults.filledTonalShape,
    colors: M3ButtonColors = M3ButtonDefaults.filledTonalButtonColors(
        containerColor = MaterialTheme.colorScheme.primaryContainer,
        contentColor = MaterialTheme.colorScheme.onPrimaryContainer,
    ),
    elevation: ButtonElevation? = M3ButtonDefaults.filledTonalButtonElevation(),
    border: BorderStroke? = null,
    contentPadding: PaddingValues = PaddingValues(horizontal = 12.dp, vertical = 8.dp),
    interactionSource: androidx.compose.foundation.interaction.MutableInteractionSource? = null,
    content: @Composable RowScope.() -> Unit,
) = Button(onClick, modifier, enabled, shape, colors, elevation, border, contentPadding, interactionSource, content)

@Composable
fun IconButton(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    colors: M3IconButtonColors = M3IconButtonDefaults.iconButtonColors(
        contentColor = MaterialTheme.colorScheme.primary,
    ),
    interactionSource: androidx.compose.foundation.interaction.MutableInteractionSource? = null,
    content: @Composable () -> Unit,
) {
    val contentColor = if (enabled) colors.contentColor else colors.disabledContentColor
    MiuIconButton(
        onClick = onClick, modifier = modifier, enabled = enabled,
        content = {
            CompositionLocalProvider(
                MiuixLocalContentColor provides contentColor,
                LocalContentColor provides contentColor,
            ) {
                content()
            }
        },
    )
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
    val container = if (enabled) colors.containerColor else colors.disabledContainerColor
    val contentColor = if (enabled) colors.contentColor else colors.disabledContentColor
    MiuIconButton(
        onClick = onClick, modifier = modifier, enabled = enabled,
        backgroundColor = container,
        content = {
            CompositionLocalProvider(
                MiuixLocalContentColor provides contentColor,
                LocalContentColor provides contentColor,
            ) {
                content()
            }
        },
    )
}

@Composable
fun FilledTonalIconButton(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    shape: Shape = M3IconButtonDefaults.filledShape,
    colors: M3IconButtonColors = M3IconButtonDefaults.filledTonalIconButtonColors(
        containerColor = MaterialTheme.colorScheme.primaryContainer,
        contentColor = MaterialTheme.colorScheme.onPrimaryContainer,
        disabledContainerColor = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.12f),
        disabledContentColor = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.38f),
    ),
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

private fun cardCorner(shape: Shape): Dp = 16.dp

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
    containerColor: Color = MiuixTheme.colorScheme.surfaceContainer,
    iconContentColor: Color = MiuixTheme.colorScheme.primary,
    titleContentColor: Color = MiuixTheme.colorScheme.onSurfaceContainer,
    textContentColor: Color = MiuixTheme.colorScheme.onSurfaceContainerVariant,
    tonalElevation: Dp = AlertDialogDefaults.TonalElevation,
    properties: DialogProperties = DialogProperties(),
) {
    Dialog(onDismissRequest = onDismissRequest, properties = properties) {
        MiuSurface(
            modifier = Modifier.widthIn(max = LocalDialogMaxWidth).then(modifier).semantics { role = Role.Button },
            shape = shape,
            color = containerColor,
            contentColor = textContentColor,
        ) {
            Column(modifier = Modifier.padding(24.dp)) {
                if (icon != null) {
                    CompositionLocalProvider(
                        LocalContentColor provides iconContentColor,
                        MiuixLocalContentColor provides iconContentColor,
                    ) {
                        Box(modifier = Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) { icon() }
                    }
                    Spacer(Modifier.height(12.dp))
                }
                if (title != null) {
                    CompositionLocalProvider(
                        LocalContentColor provides titleContentColor,
                        MiuixLocalContentColor provides titleContentColor,
                    ) { title() }
                    Spacer(Modifier.height(10.dp))
                }
                if (text != null) {
                    CompositionLocalProvider(
                        LocalContentColor provides textContentColor,
                        MiuixLocalContentColor provides textContentColor,
                    ) { text() }
                    Spacer(Modifier.height(18.dp))
                }
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    if (dismissButton != null) {
                        Box(modifier = Modifier.weight(1f)) {
                            CompositionLocalProvider(
                                LocalDialogActionSlot provides DialogActionSlot.Dismiss,
                                LocalMiuixTextStyle provides MiuixTheme.textStyles.footnote1,
                            ) {
                                dismissButton()
                            }
                        }
                    }
                    Box(modifier = Modifier.weight(1f)) {
                        CompositionLocalProvider(
                            LocalDialogActionSlot provides DialogActionSlot.Confirm,
                            LocalMiuixTextStyle provides MiuixTheme.textStyles.footnote1,
                        ) {
                            confirmButton()
                        }
                    }
                }
            }
        }
    }
}

// ---------------------------------------------------------------------------
// Text fields
// ---------------------------------------------------------------------------

@Composable
fun OutlinedTextField(
    value: String,
    onValueChange: (String) -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    readOnly: Boolean = false,
    textStyle: TextStyle = LocalTextStyle.current,
    label: @Composable (() -> Unit)? = null,
    placeholder: @Composable (() -> Unit)? = null,
    leadingIcon: @Composable (() -> Unit)? = null,
    trailingIcon: @Composable (() -> Unit)? = null,
    prefix: @Composable (() -> Unit)? = null,
    suffix: @Composable (() -> Unit)? = null,
    supportingText: @Composable (() -> Unit)? = null,
    isError: Boolean = false,
    visualTransformation: VisualTransformation = VisualTransformation.None,
    keyboardOptions: KeyboardOptions = KeyboardOptions.Default,
    keyboardActions: KeyboardActions = KeyboardActions.Default,
    singleLine: Boolean = false,
    maxLines: Int = if (singleLine) 1 else Int.MAX_VALUE,
    minLines: Int = 1,
    interactionSource: MutableInteractionSource? = null,
    shape: Shape = RoundedCornerShape(16.dp),
) {
    val source = interactionSource ?: remember { MutableInteractionSource() }
    val scheme = MiuixTheme.colorScheme
    val fieldColors = MiuTextFieldDefaults.textFieldColors(
        backgroundColor = if (isError) scheme.errorContainer else scheme.secondaryContainer,
        labelColor = if (isError) scheme.error else scheme.onBackgroundVariant,
        borderColor = if (isError) scheme.error else scheme.primary,
    )
    val hintColor = if (isError) scheme.error else scheme.onBackgroundVariant
    val inputColor = if (enabled) scheme.onSurfaceContainer else scheme.disabledOnSurface
    val hint = placeholder ?: label
    val fieldBody: @Composable () -> Unit = {
        Box(modifier = Modifier.fillMaxWidth()) {
            CompositionLocalProvider(
                LocalContentColor provides inputColor,
                MiuixLocalContentColor provides inputColor,
            ) {
                MiuTextField(
                    value = value,
                    onValueChange = onValueChange,
                    modifier = Modifier.fillMaxWidth(),
                    colors = fieldColors,
                    label = "",
                    enabled = enabled,
                    readOnly = readOnly,
                    textStyle = textStyle,
                    keyboardOptions = keyboardOptions,
                    keyboardActions = keyboardActions,
                    leadingIcon = leadingIcon,
                    trailingIcon = trailingIcon,
                    singleLine = singleLine,
                    maxLines = maxLines,
                    minLines = minLines,
                    visualTransformation = visualTransformation,
                    interactionSource = source,
                )
            }
            if (value.isEmpty() && hint != null) {
                val startPad = 16.dp + if (leadingIcon != null) 48.dp else 0.dp
                val endPad = 16.dp + if (trailingIcon != null) 48.dp else 0.dp
                val topPad = if (singleLine || minLines <= 1) 0.dp else 15.dp
                Box(modifier = Modifier.matchParentSize()) {
                    Box(
                        modifier = Modifier
                            .align(if (singleLine || minLines <= 1) Alignment.CenterStart else Alignment.TopStart)
                            .padding(start = startPad, end = endPad, top = topPad),
                    ) {
                        CompositionLocalProvider(
                            LocalContentColor provides hintColor,
                            MiuixLocalContentColor provides hintColor,
                        ) { hint() }
                    }
                }
            }
        }
    }
    if (supportingText == null) {
        Box(modifier = modifier) { fieldBody() }
    } else {
        Column(modifier = modifier) {
            fieldBody()
            Box(modifier = Modifier.padding(start = 16.dp, top = 4.dp)) {
                CompositionLocalProvider(
                    LocalContentColor provides hintColor,
                    MiuixLocalContentColor provides hintColor,
                ) { supportingText() }
            }
        }
    }
}

// ---------------------------------------------------------------------------
// Progress indicators
// ---------------------------------------------------------------------------

@Composable
fun LinearProgressIndicator(
    progress: () -> Float,
    modifier: Modifier = Modifier,
    color: Color = MiuixTheme.colorScheme.primary,
    trackColor: Color = MiuixTheme.colorScheme.secondaryContainer,
    strokeCap: Any? = null,
    gapSize: Dp = 0.dp,
    drawStopIndicator: () -> Unit = {},
) {
    MiuLinearProgressIndicator(
        progress = progress,
        modifier = modifier,
        colors = ProgressIndicatorDefaults.progressIndicatorColors(
            foregroundColor = color,
            backgroundColor = trackColor,
        ),
        height = 6.dp,
    )
}

@Composable
fun LinearProgressIndicator(
    modifier: Modifier = Modifier,
    color: Color = MiuixTheme.colorScheme.primary,
    trackColor: Color = MiuixTheme.colorScheme.secondaryContainer,
    strokeCap: Any? = null,
    gapSize: Dp = 0.dp,
    drawStopIndicator: () -> Unit = {},
) {
    MiuLinearProgressIndicator(
        modifier = modifier,
        progress = null,
        colors = ProgressIndicatorDefaults.progressIndicatorColors(
            foregroundColor = color,
            backgroundColor = trackColor,
        ),
        height = 6.dp,
    )
}

@Composable
fun CircularProgressIndicator(
    progress: () -> Float,
    modifier: Modifier = Modifier,
    color: Color = MiuixTheme.colorScheme.primary,
    trackColor: Color = MiuixTheme.colorScheme.secondaryContainer,
    strokeWidth: Dp = ProgressIndicatorDefaults.DefaultCircularProgressIndicatorStrokeWidth,
    strokeCap: Any? = null,
) {
    MiuCircularProgressIndicator(
        progress = progress,
        modifier = modifier,
        colors = ProgressIndicatorDefaults.progressIndicatorColors(
            foregroundColor = color,
            backgroundColor = trackColor,
        ),
        strokeWidth = strokeWidth,
    )
}

@Composable
fun CircularProgressIndicator(
    modifier: Modifier = Modifier,
    color: Color = MiuixTheme.colorScheme.primary,
    trackColor: Color = MiuixTheme.colorScheme.secondaryContainer,
    strokeWidth: Dp = ProgressIndicatorDefaults.DefaultCircularProgressIndicatorStrokeWidth,
    strokeCap: Any? = null,
) {
    MiuCircularProgressIndicator(
        modifier = modifier,
        progress = null,
        colors = ProgressIndicatorDefaults.progressIndicatorColors(
            foregroundColor = color,
            backgroundColor = trackColor,
        ),
        strokeWidth = strokeWidth,
    )
}

// ---------------------------------------------------------------------------
// Menus & ripple
// ---------------------------------------------------------------------------

@Composable
fun ripple(
    bounded: Boolean = true,
    radius: Dp = Dp.Unspecified,
    color: Color = Color.Unspecified,
): Indication = MiuixIndication(
    color = color.takeOrElse { MiuixTheme.colorScheme.onSurface },
)

@Composable
fun DropdownMenu(
    expanded: Boolean,
    onDismissRequest: () -> Unit,
    modifier: Modifier = Modifier,
    offset: DpOffset = DpOffset(0.dp, 0.dp),
    scrollState: androidx.compose.foundation.ScrollState = rememberScrollState(),
    properties: PopupProperties = PopupProperties(focusable = true),
    shape: Shape = RoundedCornerShape(16.dp),
    containerColor: Color = MiuixTheme.colorScheme.surfaceContainer,
    tonalElevation: Dp = 0.dp,
    shadowElevation: Dp = 8.dp,
    border: BorderStroke? = null,
    content: @Composable ColumnScope.() -> Unit,
) {
    if (!expanded) return
    val density = LocalDensity.current
    val positionProvider = remember(density, offset) {
        object : PopupPositionProvider {
            override fun calculatePosition(
                anchorBounds: IntRect,
                windowSize: IntSize,
                layoutDirection: LayoutDirection,
                popupContentSize: IntSize,
            ): IntOffset {
                val offX = with(density) { offset.x.roundToPx() }
                val offY = with(density) { offset.y.roundToPx() }
                val maxX = (windowSize.width - popupContentSize.width).coerceAtLeast(0)
                val maxY = (windowSize.height - popupContentSize.height).coerceAtLeast(0)
                return IntOffset(
                    (anchorBounds.right - popupContentSize.width + offX).coerceIn(0, maxX),
                    (anchorBounds.bottom + offY).coerceIn(0, maxY),
                )
            }
        }
    }
    Popup(
        popupPositionProvider = positionProvider,
        onDismissRequest = onDismissRequest,
        properties = properties,
    ) {
        MiuSurface(
            modifier = modifier.widthIn(min = 200.dp, max = 300.dp),
            shape = shape,
            color = containerColor,
            shadowElevation = shadowElevation,
            border = border,
        ) {
            Column(
                modifier = Modifier.verticalScroll(scrollState).padding(vertical = 6.dp),
                content = content,
            )
        }
    }
}

@Composable
fun DropdownMenuItem(
    text: @Composable () -> Unit,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    leadingIcon: @Composable (() -> Unit)? = null,
    trailingIcon: @Composable (() -> Unit)? = null,
    enabled: Boolean = true,
    contentPadding: PaddingValues = PaddingValues(horizontal = 16.dp, vertical = 12.dp),
    interactionSource: MutableInteractionSource? = null,
) {
    val source = interactionSource ?: remember { MutableInteractionSource() }
    Row(
        modifier = modifier
            .fillMaxWidth()
            .heightIn(min = 48.dp)
            .clickable(
                interactionSource = source,
                indication = MiuixIndication(color = MiuixTheme.colorScheme.onSurface),
                enabled = enabled,
                role = Role.Button,
                onClick = onClick,
            )
            .padding(contentPadding),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (leadingIcon != null) {
            leadingIcon()
            Spacer(Modifier.width(12.dp))
        }
        Box(modifier = Modifier.weight(1f)) { text() }
        if (trailingIcon != null) {
            Spacer(Modifier.width(12.dp))
            trailingIcon()
        }
    }
}

// ---------------------------------------------------------------------------
// Bottom sheets
// ---------------------------------------------------------------------------

enum class SheetValue { Hidden, PartiallyExpanded, Expanded }

@Stable
class SheetState internal constructor(
    internal val skipPartiallyExpanded: Boolean,
) {
    internal var confirmValueChange: (SheetValue) -> Boolean = { true }

    val currentValue: SheetValue get() = SheetValue.Expanded
    val targetValue: SheetValue get() = SheetValue.Expanded
    val isVisible: Boolean get() = true
    val hasExpandedState: Boolean get() = true
    val hasPartiallyExpandedState: Boolean get() = !skipPartiallyExpanded
    internal fun canDismiss(): Boolean = confirmValueChange(SheetValue.Hidden)
    suspend fun hide() {}
    suspend fun show() {}
    suspend fun expand() {}
    suspend fun partialExpand() {}
}

@Composable
fun rememberModalBottomSheetState(
    skipPartiallyExpanded: Boolean = false,
    confirmValueChange: (SheetValue) -> Boolean = { true },
): SheetState {
    val state = remember(skipPartiallyExpanded) { SheetState(skipPartiallyExpanded) }
    val latest by rememberUpdatedState(confirmValueChange)
    state.confirmValueChange = { latest(it) }
    return state
}

@Immutable
data class ModalBottomSheetProperties(
    val shouldDismissOnBackPress: Boolean = true,
    val shouldDismissOnClickOutside: Boolean = true,
)

object BottomSheetDefaults {
    @Composable
    fun DragHandle(
        modifier: Modifier = Modifier,
        width: Dp = 36.dp,
        height: Dp = 4.dp,
        shape: Shape = RoundedCornerShape(50),
        color: Color = MiuixTheme.colorScheme.onSurfaceContainer.copy(alpha = 0.35f),
    ) {
        Box(
            modifier = Modifier.fillMaxWidth().padding(top = 12.dp, bottom = 10.dp),
            contentAlignment = Alignment.Center,
        ) {
            Box(
                modifier = modifier
                    .width(width)
                    .height(height)
                    .clip(shape)
                    .background(color),
            )
        }
    }
}

@Composable
fun ModalBottomSheet(
    onDismissRequest: () -> Unit,
    modifier: Modifier = Modifier,
    sheetState: SheetState = rememberModalBottomSheetState(),
    sheetMaxWidth: Dp = Dp.Unspecified,
    shape: Shape = RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp),
    containerColor: Color = MiuixTheme.colorScheme.surfaceContainer,
    contentColor: Color = MiuixTheme.colorScheme.onSurfaceContainer,
    tonalElevation: Dp = 0.dp,
    scrimColor: Color = Color.Black.copy(alpha = 0.32f),
    dragHandle: @Composable (() -> Unit)? = { BottomSheetDefaults.DragHandle() },
    contentWindowInsets: @Composable () -> Unit = {},
    properties: ModalBottomSheetProperties = ModalBottomSheetProperties(),
    sheetGesturesEnabled: Boolean = true,
    content: @Composable ColumnScope.() -> Unit,
) {
    val canDismiss = sheetState.canDismiss()
    val allowBack = properties.shouldDismissOnBackPress && canDismiss
    val allowOutside = properties.shouldDismissOnClickOutside && canDismiss
    Dialog(
        onDismissRequest = { if (canDismiss) onDismissRequest() },
        properties = DialogProperties(
            dismissOnBackPress = allowBack,
            dismissOnClickOutside = allowOutside,
            usePlatformDefaultWidth = false,
        ),
    ) {
        Box(
            modifier = Modifier.fillMaxSize(),
            contentAlignment = Alignment.BottomCenter,
        ) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .background(scrimColor)
                    .clickable(
                        interactionSource = remember { MutableInteractionSource() },
                        indication = null,
                        enabled = allowOutside,
                        onClick = { if (canDismiss) onDismissRequest() },
                    ),
            )
            MiuSurface(
                modifier = Modifier
                    .widthIn(max = LocalDialogMaxWidth)
                    .then(modifier)
                    .fillMaxWidth()
                    .padding(top = 48.dp)
                    .imePadding()
                    .pointerInput(Unit) { detectTapGestures { } },
                shape = shape,
                color = containerColor,
                contentColor = contentColor,
                shadowElevation = 12.dp,
            ) {
                Column(modifier = Modifier.fillMaxWidth()) {
                    dragHandle?.invoke()
                    Column(
                        modifier = Modifier.fillMaxWidth(),
                        content = content,
                    )
                }
            }
        }
    }
}
