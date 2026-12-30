package com.sanad.study.ui.theme

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

val SanadIndigo = Color(0xFF1B2A4A)
val SanadTeal = Color(0xFF00A896)
val SanadAmber = Color(0xFFF5A623)
val SanadBg = Color(0xFFF4F6FB)
val SanadSurface = Color(0xFFFFFFFF)
val SanadTextMuted = Color(0xFF64748B)

private val LightColors = lightColorScheme(
    primary = SanadIndigo,
    onPrimary = Color.White,
    secondary = SanadTeal,
    onSecondary = Color.White,
    tertiary = SanadAmber,
    background = SanadBg,
    surface = SanadSurface,
    onSurface = Color(0xFF0F172A)
)

@Composable
fun SanadTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = LightColors,
        content = content
    )
}
