import 'package:flutter/material.dart';

/// Semantic color tokens for the TABRIZ METRO design system.
/// Widgets read colors only through `context.tokens`.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.fg,
    required this.fgMuted,
    required this.border,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.line1,
    required this.line1Soft,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.error,
    required this.errorSoft,
    required this.hero,
    required this.heroB,
    required this.onHero,
  });

  /// Premium light theme: cool porcelain surfaces with turquoise ink.
  static const light = AppTokens(
    bg: Color(0xFFF1F6F7),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFE3EFF0),
    fg: Color(0xFF07131F),
    fgMuted: Color(0xFF4F6270),
    border: Color(0xFFD1E1E3),
    primary: Color(0xFF0E8F8C),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFD4F2F0),
    line1: Color(0xFF0B7F86),
    line1Soft: Color(0xFFD4EEF0),
    success: Color(0xFF0E8A63),
    successSoft: Color(0xFFD6F3E6),
    warning: Color(0xFF9A5B00),
    warningSoft: Color(0xFFFCEBCD),
    error: Color(0xFFC2323F),
    errorSoft: Color(0xFFFBE0E3),
    hero: Color(0xFF0B5F66),
    heroB: Color(0xFF0D3540),
    onHero: Color(0xFFF4F7FA),
  );

  /// Signature dark theme from the approved palette.
  static const dark = AppTokens(
    bg: Color(0xFF07131F),
    surface: Color(0xFF0D1D2B),
    surface2: Color(0xFF14283A),
    fg: Color(0xFFF4F7FA),
    fgMuted: Color(0xFFA8B5C2),
    border: Color(0xFF1F3548),
    primary: Color(0xFF36D6D0),
    onPrimary: Color(0xFF07131F),
    primarySoft: Color(0xFF0F313A),
    line1: Color(0xFFFFB648),
    line1Soft: Color(0xFF33281A),
    success: Color(0xFF49C99A),
    successSoft: Color(0xFF103026),
    warning: Color(0xFFFFB648),
    warningSoft: Color(0xFF33281A),
    error: Color(0xFFEF6A73),
    errorSoft: Color(0xFF351D22),
    hero: Color(0xFF0D3340),
    heroB: Color(0xFF07131F),
    onHero: Color(0xFFF4F7FA),
  );

  final Color bg;
  final Color surface;
  final Color surface2;
  final Color fg;
  final Color fgMuted;
  final Color border;
  final Color primary;
  final Color onPrimary;
  final Color primarySoft;
  final Color line1;
  final Color line1Soft;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color error;
  final Color errorSoft;
  final Color hero;
  final Color heroB;
  final Color onHero;

  @override
  AppTokens copyWith({
    Color? bg,
    Color? surface,
    Color? surface2,
    Color? fg,
    Color? fgMuted,
    Color? border,
    Color? primary,
    Color? onPrimary,
    Color? primarySoft,
    Color? line1,
    Color? line1Soft,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? error,
    Color? errorSoft,
    Color? hero,
    Color? heroB,
    Color? onHero,
  }) => AppTokens(
    bg: bg ?? this.bg,
    surface: surface ?? this.surface,
    surface2: surface2 ?? this.surface2,
    fg: fg ?? this.fg,
    fgMuted: fgMuted ?? this.fgMuted,
    border: border ?? this.border,
    primary: primary ?? this.primary,
    onPrimary: onPrimary ?? this.onPrimary,
    primarySoft: primarySoft ?? this.primarySoft,
    line1: line1 ?? this.line1,
    line1Soft: line1Soft ?? this.line1Soft,
    success: success ?? this.success,
    successSoft: successSoft ?? this.successSoft,
    warning: warning ?? this.warning,
    warningSoft: warningSoft ?? this.warningSoft,
    error: error ?? this.error,
    errorSoft: errorSoft ?? this.errorSoft,
    hero: hero ?? this.hero,
    heroB: heroB ?? this.heroB,
    onHero: onHero ?? this.onHero,
  );

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppTokens(
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      surface2: l(surface2, other.surface2),
      fg: l(fg, other.fg),
      fgMuted: l(fgMuted, other.fgMuted),
      border: l(border, other.border),
      primary: l(primary, other.primary),
      onPrimary: l(onPrimary, other.onPrimary),
      primarySoft: l(primarySoft, other.primarySoft),
      line1: l(line1, other.line1),
      line1Soft: l(line1Soft, other.line1Soft),
      success: l(success, other.success),
      successSoft: l(successSoft, other.successSoft),
      warning: l(warning, other.warning),
      warningSoft: l(warningSoft, other.warningSoft),
      error: l(error, other.error),
      errorSoft: l(errorSoft, other.errorSoft),
      hero: l(hero, other.hero),
      heroB: l(heroB, other.heroB),
      onHero: l(onHero, other.onHero),
    );
  }
}

/// Corner radii and sizes from the design system.
abstract final class AppRadii {
  static const double card = 20;
  static const double cardSmall = 18;
  static const double button = 14;
  static const double chip = 999;
}

abstract final class AppSizes {
  static const double minTouch = 44;
  static const double gutter = 16;
}

extension TokensX on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
}
