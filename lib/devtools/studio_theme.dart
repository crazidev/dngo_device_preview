import 'package:dartnative/dartnative.dart';

/// iOS-first studio design tokens for Device Preview Studio.
///
/// Designed around clean Apple Human Interface Guidelines surfaces, hairline
/// borders, and high-contrast legibility — avoiding visual clutter and
/// keeping the simulated device viewport as the unmistakable hero.
class StudioPalette {
  const StudioPalette({
    required this.brightness,
    required this.canvasBg,
    required this.panelBg,
    required this.cardBg,
    required this.controlBg,
    required this.hairline,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.accentTint,
    required this.success,
    required this.warning,
    required this.danger,
  });

  final Brightness brightness;
  final Color canvasBg;
  final Color panelBg;
  final Color cardBg;
  final Color controlBg;
  final Color hairline;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color accent;
  final Color accentTint;
  final Color success;
  final Color warning;
  final Color danger;

  bool get isDark => brightness == Brightness.dark;

  static const light = StudioPalette(
    brightness: Brightness.light,
    canvasBg: Color(0xFFECEEF2),
    panelBg: Color(0xFFF9F9FB),
    cardBg: Color(0xFFFFFFFF),
    controlBg: Color(0xFFEBEBF0),
    hairline: Color(0xFFD6D6DC),
    textPrimary: Color(0xFF111114),
    textSecondary: Color(0xFF5A5A62),
    textTertiary: Color(0xFF8E8E93),
    accent: Color(0xFF007AFF),
    accentTint: Color(0x1A007AFF),
    success: Color(0xFF28A745),
    warning: Color(0xFFD97706),
    danger: Color(0xFFFF3B30),
  );

  static const dark = StudioPalette(
    brightness: Brightness.dark,
    canvasBg: Color(0xFF0E0F12),
    panelBg: Color(0xFF17181C),
    cardBg: Color(0xFF22242A),
    controlBg: Color(0xFF2C2E36),
    hairline: Color(0xFF33363F),
    textPrimary: Color(0xFFF5F5F7),
    textSecondary: Color(0xFFA1A1AA),
    textTertiary: Color(0xFF71717A),
    accent: Color(0xFF0A84FF),
    accentTint: Color(0x260A84FF),
    success: Color(0xFF30D158),
    warning: Color(0xFFFF9F0A),
    danger: Color(0xFFFF453A),
  );
}

/// Renders a real iOS 26 [GlassEffectContainer] when running on iOS 26, or a
/// crisp translucent capsule fallback on earlier iOS / Android.
Widget studioGlassPill({
  required StudioPalette palette,
  required Widget child,
  double radius = 20,
  bool interactive = true,
  EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
}) {
  final inner = Padding(padding: padding, child: child);
  if (isIOS26) {
    return GlassEffectContainer(
      borderRadius: BorderRadius.circular(radius),
      interactive: interactive,
      brightness: palette.brightness,
      tint: palette.isDark ? const Color(0x24FFFFFF) : const Color(0xB8FFFFFF),
      child: inner,
    );
  }
  return Container(
    decoration: BoxDecoration(
      color: palette.cardBg.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: palette.hairline, width: 0.8),
      boxShadow: const [
        BoxShadow(
          color: Color(0x14000000),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: inner,
  );
}
