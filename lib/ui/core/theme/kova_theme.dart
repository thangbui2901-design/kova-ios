import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models/finance_models.dart';

@immutable
class KovaPalette {
  const KovaPalette({
    required this.isDark,
    required this.accentPreset,
    required this.bg,
    required this.bgGlowColor,
    required this.card,
    required this.cardSub,
    required this.text,
    required this.muted,
    required this.brand,
    required this.brandFg,
    required this.accent,
    required this.accentSoft,
    required this.pos,
    required this.posSoft,
    required this.neg,
    required this.negSoft,
    required this.dockBg,
    required this.dockSlider,
    required this.splashBg,
    required this.splashGlassBg,
  });

  final bool isDark;
  final AccentPreset accentPreset;
  final Color bg;
  final Color bgGlowColor;
  final Color card;
  final Color cardSub;
  final Color text;
  final Color muted;
  final Color brand;
  final Color brandFg;
  final Color accent;
  final Color accentSoft;
  final Color pos;
  final Color posSoft;
  final Color neg;
  final Color negSoft;
  final Color dockBg;
  final Color dockSlider;
  final Color splashBg;
  final Color splashGlassBg;

  static KovaPalette resolve({
    required bool isDark,
    required AccentPreset accent,
    ThemeModePreset? themePreset,
  }) {
    final resolvedPreset =
        themePreset ?? (isDark ? ThemeModePreset.dark : ThemeModePreset.light);
    final effectiveDark = resolvedPreset.isDark;
    final isOled = resolvedPreset == ThemeModePreset.oled;

    late final Color accentColor;
    late final Color accentSoftColor;
    late final Color glowColor;

    switch (accent) {
      case AccentPreset.emerald:
        accentColor = effectiveDark
            ? const Color(0xFF34D399)
            : const Color(0xFF059669);
        accentSoftColor = effectiveDark
            ? const Color(0x2934D399)
            : const Color(0x1C059669);
        glowColor = isOled
            ? const Color(0x2210B981)
            : (effectiveDark
                  ? const Color(0x3810B981)
                  : const Color(0x1E10B981));
      case AccentPreset.cobalt:
        accentColor = effectiveDark
            ? const Color(0xFF60A5FA)
            : const Color(0xFF2563EB);
        accentSoftColor = effectiveDark
            ? const Color(0x2660A5FA)
            : const Color(0x1A2563EB);
        glowColor = isOled
            ? const Color(0x203B82F6)
            : (effectiveDark
                  ? const Color(0x333B82F6)
                  : const Color(0x1C2563EB));
      case AccentPreset.champagne:
        accentColor = effectiveDark
            ? const Color(0xFFE5C07B)
            : const Color(0xFFB47B1D);
        accentSoftColor = effectiveDark
            ? const Color(0x29E5C07B)
            : const Color(0x1CB47B1D);
        glowColor = isOled
            ? const Color(0x22D4A853)
            : (effectiveDark
                  ? const Color(0x33D4A853)
                  : const Color(0x1CD4A853));
      case AccentPreset.indigo:
        accentColor = effectiveDark
            ? const Color(0xFFA5B4FC)
            : const Color(0xFF4F46E5);
        accentSoftColor = effectiveDark
            ? const Color(0x29A5B4FC)
            : const Color(0x1A4F46E5);
        glowColor = isOled
            ? const Color(0x226366F1)
            : (effectiveDark
                  ? const Color(0x336366F1)
                  : const Color(0x1C4F46E5));
      case AccentPreset.mono:
        accentColor = effectiveDark
            ? const Color(0xFFF8FAFC)
            : const Color(0xFF0F172A);
        accentSoftColor = effectiveDark
            ? const Color(0x21F8FAFC)
            : const Color(0x150F172A);
        glowColor = effectiveDark
            ? const Color(0x14FFFFFF)
            : const Color(0x100F172A);
    }

    if (isOled) {
      return KovaPalette(
        isDark: true,
        accentPreset: accent,
        bg: const Color(0xFF000000),
        bgGlowColor: glowColor,
        card: const Color(0xFF0D1017),
        cardSub: const Color(0xFF171C27),
        text: const Color(0xFFF8FAFC),
        muted: const Color(0xFF8B95A9),
        brand: const Color(0xFFF8FAFC),
        brandFg: const Color(0xFF000000),
        accent: accentColor,
        accentSoft: accentSoftColor,
        pos: const Color(0xFF34D399),
        posSoft: const Color(0x2634D399),
        neg: const Color(0xFFFB7185),
        negSoft: const Color(0x26FB7185),
        dockBg: const Color(0xB80E121B),
        dockSlider: const Color(0x24FFFFFF),
        splashBg: const Color(0xFF000000),
        splashGlassBg: const Color(0xB0000000),
      );
    }

    if (effectiveDark) {
      return KovaPalette(
        isDark: true,
        accentPreset: accent,
        bg: const Color(0xFF080A0F),
        bgGlowColor: glowColor,
        card: const Color(0xFF151923),
        cardSub: const Color(0xFF1F2534),
        text: const Color(0xFFF8FAFC),
        muted: const Color(0xFF8C97AB),
        brand: const Color(0xFFF8FAFC),
        brandFg: const Color(0xFF080A0F),
        accent: accentColor,
        accentSoft: accentSoftColor,
        pos: const Color(0xFF34D399),
        posSoft: const Color(0x2634D399),
        neg: const Color(0xFFFB7185),
        negSoft: const Color(0x26FB7185),
        dockBg: const Color(0x99181D2A),
        dockSlider: const Color(0x1FFFFFFF),
        splashBg: const Color(0xFF071F13),
        splashGlassBg: const Color(0x9E071A10),
      );
    }

    // Refined Apple-Wallet Light Mode with crisp text hierarchy & soft depth
    return KovaPalette(
      isDark: false,
      accentPreset: accent,
      bg: const Color(0xFFF3F5FA),
      bgGlowColor: glowColor,
      card: const Color(0xFFFFFFFF),
      cardSub: const Color(0xFFEEF2F8),
      text: const Color(0xFF0B1220),
      muted: const Color(0xFF5B677C),
      brand: const Color(0xFF0B1220),
      brandFg: const Color(0xFFFFFFFF),
      accent: accentColor,
      accentSoft: accentSoftColor,
      pos: const Color(0xFF059669),
      posSoft: const Color(0x1A059669),
      neg: const Color(0xFFE11D48),
      negSoft: const Color(0x1AE11D48),
      dockBg: const Color(0xCCFFFFFF),
      dockSlider: const Color(0x140B1220),
      splashBg: const Color(0xFFFCF9F0),
      splashGlassBg: const Color(0x96FCF9F0),
    );
  }

  List<BoxShadow> get elev1 => isDark
      ? const [
          BoxShadow(
            color: Color(0xA6000000),
            blurRadius: 30,
            spreadRadius: -8,
            offset: Offset(0, 14),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x170F172A),
            blurRadius: 28,
            spreadRadius: -8,
            offset: Offset(0, 12),
          ),
          BoxShadow(
            color: Color(0x0C0F172A),
            blurRadius: 10,
            spreadRadius: -3,
            offset: Offset(0, 3),
          ),
        ];

  List<BoxShadow> get elev2 => isDark
      ? const [
          BoxShadow(
            color: Color(0xD1000000),
            blurRadius: 46,
            spreadRadius: -10,
            offset: Offset(0, 22),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x240F172A),
            blurRadius: 44,
            spreadRadius: -12,
            offset: Offset(0, 20),
          ),
          BoxShadow(
            color: Color(0x0F0F172A),
            blurRadius: 14,
            spreadRadius: -4,
            offset: Offset(0, 6),
          ),
        ];

  List<BoxShadow> get elevBtn => isDark
      ? const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 22,
            spreadRadius: -6,
            offset: Offset(0, 10),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x210F172A),
            blurRadius: 20,
            spreadRadius: -6,
            offset: Offset(0, 9),
          ),
          BoxShadow(
            color: Color(0x0D0F172A),
            blurRadius: 6,
            spreadRadius: -2,
            offset: Offset(0, 2),
          ),
        ];

  List<BoxShadow> get elevDock => isDark
      ? const [
          BoxShadow(
            color: Color(0xD9000000),
            blurRadius: 42,
            spreadRadius: -8,
            offset: Offset(0, 20),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x300F172A),
            blurRadius: 40,
            spreadRadius: -10,
            offset: Offset(0, 18),
          ),
          BoxShadow(
            color: Color(0x140F172A),
            blurRadius: 12,
            spreadRadius: -4,
            offset: Offset(0, 4),
          ),
        ];

  static String? get platformFontFamily {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return null; // Native Apple SF Pro on iOS
    }
    return 'BeVietnamPro';
  }

  TextStyle textStyle({
    double size = 14,
    FontWeight weight = FontWeight.w500,
    Color? color,
    double? letterSpacing,
    double? height,
    bool tabular = false,
  }) {
    return TextStyle(
      fontFamily: platformFontFamily,
      fontSize: size,
      fontWeight: weight,
      color: color ?? text,
      letterSpacing: letterSpacing ?? (tabular ? -0.35 : -0.15),
      height: height,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
  }
}

class KovaThemeScope extends InheritedWidget {
  const KovaThemeScope({
    super.key,
    required this.palette,
    required super.child,
  });

  final KovaPalette palette;

  static KovaPalette of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<KovaThemeScope>();
    assert(scope != null, 'KovaThemeScope not found in widget tree');
    return scope!.palette;
  }

  @override
  bool updateShouldNotify(KovaThemeScope oldWidget) =>
      palette.isDark != oldWidget.palette.isDark ||
      palette.accentPreset != oldWidget.palette.accentPreset;
}
