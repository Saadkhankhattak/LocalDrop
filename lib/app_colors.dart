import 'package:flutter/material.dart';

/// One complete color scheme for the app.
class AppPalette {
  final String id;
  final String name;
  final bool isDark;
  final Color bg;
  final Color card;
  final Color border;
  final Color accent;
  final Color ringOuter;
  final Color ringMid;
  final Color ringInner;
  final Color textPrimary;
  final Color textSecondary;
  final Color pill; // accent-tinted pill background (Sent / Saved)
  final Color pillMuted; // neutral pill background (Open / Cancelled)

  const AppPalette({
    required this.id,
    required this.name,
    required this.isDark,
    required this.bg,
    required this.card,
    required this.border,
    required this.accent,
    required this.ringOuter,
    required this.ringMid,
    required this.ringInner,
    required this.textPrimary,
    required this.textSecondary,
    required this.pill,
    required this.pillMuted,
  });
}

class AppPalettes {
  static const mint = AppPalette(
    id: 'mint',
    name: 'Mint',
    isDark: true,
    bg: Color(0xFF0F1715),
    card: Color(0xFF1A2321),
    border: Color(0xFF2C3836),
    accent: Color(0xFF5CC8AE),
    ringOuter: Color(0xFF16201E),
    ringMid: Color(0xFF1E2D2A),
    ringInner: Color(0xFF243531),
    textPrimary: Color(0xFFF2F5F4),
    textSecondary: Color(0xFF9AA6A3),
    pill: Color(0xFF1F3B35),
    pillMuted: Color(0xFF263230),
  );

  static const midnight = AppPalette(
    id: 'midnight',
    name: 'Midnight',
    isDark: true,
    bg: Color(0xFF0B1220),
    card: Color(0xFF141C2E),
    border: Color(0xFF25314A),
    accent: Color(0xFF6EA8FF),
    ringOuter: Color(0xFF101828),
    ringMid: Color(0xFF16233B),
    ringInner: Color(0xFF1D2D4A),
    textPrimary: Color(0xFFEEF3FB),
    textSecondary: Color(0xFF93A1BA),
    pill: Color(0xFF1B2D4D),
    pillMuted: Color(0xFF222C40),
  );

  static const sunset = AppPalette(
    id: 'sunset',
    name: 'Sunset',
    isDark: true,
    bg: Color(0xFF17110E),
    card: Color(0xFF241A15),
    border: Color(0xFF3B2B22),
    accent: Color(0xFFFF9A5C),
    ringOuter: Color(0xFF1E1511),
    ringMid: Color(0xFF2D1F18),
    ringInner: Color(0xFF3A281E),
    textPrimary: Color(0xFFF7F0EB),
    textSecondary: Color(0xFFB3A196),
    pill: Color(0xFF40291C),
    pillMuted: Color(0xFF30241D),
  );

  static const violet = AppPalette(
    id: 'violet',
    name: 'Violet',
    isDark: true,
    bg: Color(0xFF120F1C),
    card: Color(0xFF1C1829),
    border: Color(0xFF322B48),
    accent: Color(0xFFB69CFF),
    ringOuter: Color(0xFF171324),
    ringMid: Color(0xFF221C35),
    ringInner: Color(0xFF2C2445),
    textPrimary: Color(0xFFF3F0FA),
    textSecondary: Color(0xFFA29BB8),
    pill: Color(0xFF2D2548),
    pillMuted: Color(0xFF27223A),
  );

  static const rose = AppPalette(
    id: 'rose',
    name: 'Rose',
    isDark: true,
    bg: Color(0xFF180F13),
    card: Color(0xFF251A1F),
    border: Color(0xFF3D2A32),
    accent: Color(0xFFFF7A9C),
    ringOuter: Color(0xFF1F1419),
    ringMid: Color(0xFF2E1D25),
    ringInner: Color(0xFF3B2530),
    textPrimary: Color(0xFFF8F0F3),
    textSecondary: Color(0xFFB59FA8),
    pill: Color(0xFF40222D),
    pillMuted: Color(0xFF30232A),
  );

  static const daylight = AppPalette(
    id: 'daylight',
    name: 'Daylight',
    isDark: false,
    bg: Color(0xFFF4F7F6),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFDCE4E1),
    accent: Color(0xFF178A75),
    ringOuter: Color(0xFFE3EEEB),
    ringMid: Color(0xFFD3E6E1),
    ringInner: Color(0xFFC2DED7),
    textPrimary: Color(0xFF14201D),
    textSecondary: Color(0xFF5F6F6B),
    pill: Color(0xFFD6EEE8),
    pillMuted: Color(0xFFE8EEEC),
  );

  static const all = <AppPalette>[
    mint,
    midnight,
    sunset,
    violet,
    rose,
    daylight,
  ];

  static AppPalette byId(String id) =>
      all.firstWhere((p) => p.id == id, orElse: () => mint);
}

/// The colors the screens use. They always read from the active palette,
/// which AppState swaps when the theme changes.
class AppColors {
  static AppPalette current = AppPalettes.mint;

  static Color get bg => current.bg;
  static Color get card => current.card;
  static Color get border => current.border;
  static Color get accent => current.accent;
  static Color get ringOuter => current.ringOuter;
  static Color get ringMid => current.ringMid;
  static Color get ringInner => current.ringInner;
  static Color get textPrimary => current.textPrimary;
  static Color get textSecondary => current.textSecondary;
  static Color get pill => current.pill;
  static Color get pillMuted => current.pillMuted;
}