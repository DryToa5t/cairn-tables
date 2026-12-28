import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

abstract final class AppColors {
  static const ink = Color(0xFF1D2622);
  static const page = Color(0xFFE9EDE8);
  static const card = Color(0xFFFAFBF8);
  static const map = Color(0xFFF4F6F1);
  static const side = Color(0xFF20302A);
  static const accent = Color(0xFFB3421F);
  static const muted = Color(0xFF56645D);
  static const rule = Color(0xFFCBD4CC);
  static const faint = Color(0xFF9AA59D);
  static const leaf = Color(0xFFE0E9DE);
  static const tree = Color(0xFF8DA392);
  static const stone = Color(0xFF7D8A84);
  static const grid = Color(0xFFE3E8E4);
}

/// How the screen is arranged, chosen from the size of the window.
enum AppLayout {
  /// Sidebar on the left: computers and tablets.
  wide,

  /// Buttons along the bottom: phones held upright and narrow windows.
  phone,

  /// Slim buttons on the left: phones on their side and short windows.
  phoneSideways;

  static AppLayout of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    if (size.width >= 600 && size.height < 480) return phoneSideways;
    return size.width < 700 ? phone : wide;
  }
}

/// Trail colors on the forest map and in its key.
Color trailColor(int i) => const [
  Color(0xFF2E6E54), Color(0xFFB9822A), Color(0xFF3F6A9A), //
  Color(0xFF8A4A7D), Color(0xFF6E7F2D), Color(0xFFA85A4A),
  Color(0xFF3C8C92),
][i % 7];

/// Windows has its own fonts for this. Browsers get the bundled ones.
abstract final class AppFonts {
  static const book = kIsWeb ? 'Noto Serif' : 'Palatino Linotype';
  static const ui = kIsWeb ? 'Roboto' : 'Segoe UI';
}

abstract final class AppText {
  static const title = TextStyle(
    fontFamily: AppFonts.book,
    fontSize: 32,
    height: 1.1,
    fontWeight: FontWeight.w700,
  );
  static const name = TextStyle(
    fontFamily: AppFonts.book,
    fontSize: 21,
    height: 1.15,
    fontWeight: FontWeight.w700,
  );
  static const section = TextStyle(
    fontFamily: AppFonts.book,
    fontSize: 19,
    height: 1.2,
    fontWeight: FontWeight.w700,
  );
  static const body = TextStyle(fontSize: 14, height: 1.4);
  static const lead = TextStyle(
    fontFamily: AppFonts.book,
    fontSize: 17,
    height: 1.45,
  );
  static const label = TextStyle(
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w600,
  );
  static const small = TextStyle(
    fontSize: 13,
    height: 1.4,
    color: AppColors.muted,
  );
}

ThemeData appTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF2E6E54))
      .copyWith(
        primary: const Color(0xFF285C47),
        onPrimary: Colors.white,
        surface: AppColors.card,
        onSurface: AppColors.ink,
        outline: AppColors.faint,
      );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(4));
  return ThemeData(
    colorScheme: scheme,
    fontFamily: AppFonts.ui,
    scaffoldBackgroundColor: AppColors.page,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: shape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(shape: shape),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(shape: shape),
    ),
    tooltipTheme: const TooltipThemeData(
      waitDuration: Duration(milliseconds: 500),
    ),
  );
}
