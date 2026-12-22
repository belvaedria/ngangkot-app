import 'package:flutter/material.dart';

/// The light theme uses Ngangkot's existing blue and navy. Dark surfaces
/// use the foreground/background pairs from the active Material scheme.
extension RouteColors on ColorScheme {
  bool get isDark => brightness == Brightness.dark;

  Color get routePanel => isDark ? surface : Colors.white;
  Color get mapControl => isDark ? surfaceContainerHigh : Colors.white;
  Color get routeText => isDark ? onSurface : const Color(0xFF102A43);
  Color get routeHint => isDark ? onSurfaceVariant : const Color(0xFF596F86);
  Color get routeAccent => isDark ? primary : const Color(0xFF1769E0);
  Color get onRouteAccent => isDark ? onPrimary : Colors.white;
  Color get routeIconBackground =>
      isDark ? primaryContainer : const Color(0xFFEFF6FF);
  Color get routeBorder => isDark ? outlineVariant : const Color(0xFFDCE7F4);
  Color get destinationPin => isDark ? error : const Color(0xFFDC4759);
  Color routeLine(Color color) => isDark
      ? legibleTrayekColor(color, const Color(0xFF404857), ratio: 3)
      : color;

  Color get sheetHandle => isDark ? outline : const Color(0xFFCBD5E1);
}

Color trayekColor(String? value) {
  final hex = value?.trim().replaceFirst(RegExp(r'^(#|0[xX])'), '');
  final rgb = hex == null ? null : int.tryParse(hex, radix: 16);
  return Color(0xFF000000 | (rgb ?? 0x2563EB));
}

/// Black and white give equal contrast near a relative luminance of 0.179.
Color textOnTrayek(Color background) =>
    background.computeLuminance() > 0.179 ? Colors.black : Colors.white;

/// Keep the route hue whenever possible, including for custom API colors.
/// Small labels need 4.5:1 contrast against their actual tinted background.
Color legibleTrayekColor(Color color, Color background, {double ratio = 4.5}) {
  final base = background.computeLuminance() + 0.05;
  final target = textOnTrayek(background);
  for (var step = 0; step < 10; step++) {
    final candidate = Color.lerp(color, target, step / 10)!;
    final ink = candidate.computeLuminance() + 0.05;
    if (ink / base >= ratio || base / ink >= ratio) return candidate;
  }
  return target;
}
