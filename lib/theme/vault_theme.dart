import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

@immutable
class VaultPalette extends ThemeExtension<VaultPalette> {
  final Color base, ink, accent, onAccent, flare, mist, panel, line, muted;
  const VaultPalette(
    this.base,
    this.ink,
    this.accent,
    this.onAccent,
    this.flare,
    this.mist,
    this.panel,
    this.line,
    this.muted,
  );
  static const night = VaultPalette(
    Color(0xff090c19),
    Color(0xfff7f8ff),
    Color(0xffb8ff68),
    Color(0xff12220b),
    Color(0xff5830de),
    Color(0xff007f88),
    Color(0x98212740),
    Color(0x38ffffff),
    Color(0xffc8cce6),
  );
  static const day = VaultPalette(
    Color(0xffeff2ff),
    Color(0xff161631),
    Color(0xff4e2ecf),
    Color(0xffffffff),
    Color(0xffb7a1ff),
    Color(0xff8decd8),
    Color(0xbaffffff),
    Color(0x50ffffff),
    Color(0xff484867),
  );
  @override
  VaultPalette copyWith({
    Color? base,
    Color? ink,
    Color? accent,
    Color? onAccent,
    Color? flare,
    Color? mist,
    Color? panel,
    Color? line,
    Color? muted,
  }) => VaultPalette(
    base ?? this.base,
    ink ?? this.ink,
    accent ?? this.accent,
    onAccent ?? this.onAccent,
    flare ?? this.flare,
    mist ?? this.mist,
    panel ?? this.panel,
    line ?? this.line,
    muted ?? this.muted,
  );
  @override
  VaultPalette lerp(covariant VaultPalette? other, double t) {
    if (other == null) return this;
    Color blend(Color a, Color b) => Color.lerp(a, b, t)!;
    return VaultPalette(
      blend(base, other.base),
      blend(ink, other.ink),
      blend(accent, other.accent),
      blend(onAccent, other.onAccent),
      blend(flare, other.flare),
      blend(mist, other.mist),
      blend(panel, other.panel),
      blend(line, other.line),
      blend(muted, other.muted),
    );
  }
}

extension VaultContext on BuildContext {
  VaultPalette get palette => Theme.of(this).extension<VaultPalette>()!;
  TextTheme get type => Theme.of(this).textTheme;
}

abstract final class VaultTheme {
  static const radius = 28.0;
  static const motion = Duration(milliseconds: 320);
  static ThemeData build(Brightness mode) {
    final p = mode == Brightness.dark ? VaultPalette.night : VaultPalette.day;
    final scheme = ColorScheme.fromSeed(seedColor: p.flare, brightness: mode)
        .copyWith(
          primary: p.accent,
          onPrimary: p.onAccent,
          surface: p.base,
          onSurface: p.ink,
          onSurfaceVariant: p.muted,
          outlineVariant: p.line,
        );
    final defaultText = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
    ).textTheme;
    final fonts = GoogleFonts.manropeTextTheme(defaultText);
    TextStyle face(double size, FontWeight weight, double tracking) =>
        GoogleFonts.manrope(
          fontSize: size,
          fontWeight: weight,
          letterSpacing: tracking,
          height: 1.16,
          color: p.ink,
        );
    final text = fonts
        .copyWith(
          displaySmall: face(38, FontWeight.w800, -1.7),
          headlineMedium: face(30, FontWeight.w800, -1.05),
          titleLarge: face(22, FontWeight.w800, -.6),
          titleMedium: face(17, FontWeight.w700, -.35),
          labelLarge: face(15, FontWeight.w800, .05),
          labelSmall: face(11, FontWeight.w800, 1.6),
          bodyMedium: face(14, FontWeight.w500, 0).copyWith(height: 1.5),
        )
        .apply(fontFamilyFallback: const ["VaultFallback"]);
    return ThemeData(
      useMaterial3: true,
      brightness: mode,
      colorScheme: scheme,
      textTheme: text,
      extensions: [p],
      scaffoldBackgroundColor: Colors.transparent,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        foregroundColor: p.ink,
        titleTextStyle: text.titleLarge,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.panel,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: p.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: p.accent, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(52, 54),
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: Color.alphaBlend(p.panel, p.base),
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.ink,
        contentTextStyle: text.bodyMedium!.copyWith(color: p.base),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }
}
