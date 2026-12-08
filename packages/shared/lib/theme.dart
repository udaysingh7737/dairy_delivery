import 'package:flutter/material.dart';

/// Shared look for all three apps (target: design/ui_mockups.html).
/// Customer + admin use [AppTheme.light]; the rider app uses [AppTheme.riderDark]:
/// dark (riders work 5–7 AM), 10% bigger text, 64 dp primary buttons for one-handed use on a bike.
class AppTheme {
  AppTheme._();

  // ---- Colour tokens -------------------------------------------------------
  static const Color brand = Color(0xFF1565C0); // milk-bottle blue
  static const Color brandDeep = Color(0xFF0D47A1);
  static const Color brandTint = Color(0xFFE3F0FF);
  static const Color butter = Color(0xFFFFC21A); // highlights: ribbons, streak bar, countdown
  static const Color surfaceLow = Color(0xFFF6F8FC); // screen background
  static const Color accent = Color(0xFF2E7D32);
  static const Color cardBorder = Color(0xFFE4E9F1);
  static const Color mutedText = Color(0xFF5B6575);

  // Rider "night" palette.
  static const Color riderBg = Color(0xFF0E1116);
  static const Color riderCard = Color(0xFF171C24);
  static const Color riderRaised = Color(0xFF222A36);
  static const Color riderBorder = Color(0xFF262F3D);
  static const Color riderDelivered = Color(0xFF22C55E);
  static const Color riderNotDelivered = Color(0xFFF87171);
  static const Color riderMuted = Color(0xFF9AA4B2);

  // ---- Shape tokens --------------------------------------------------------
  static const double radiusCard = 20;
  static const double radiusSmall = 12; // icon tiles, pills
  static const double radiusButton = 14; // buttons, inputs, option cards (16 in the mockup, 14 here keeps one token)
  static const double radiusSheet = 28;
  static const double buttonHeight = 52; // customer + admin
  static const double riderButtonHeight = 64;

  /// Minimum touch target for rider actions (CLAUDE.md: min 56 dp).
  static const double riderTouchTarget = 56;

  /// Manrope ships inside this package (fonts/), so apps need no font download.
  static const String _font = 'Manrope';
  static const String _fontPackage = 'shared';

  /// Type scale. Weights follow the brand typography: headings + product names SemiBold (600),
  /// labels + prices Medium (500), body Regular (400), buttons Bold (700, see [_buttonText]).
  /// [k] scales every size (rider = 1.1); line heights keep the same ratio.
  static TextTheme _textTheme(double k) {
    TextStyle s(double size, double line, FontWeight w) => TextStyle(
      fontFamily: _font,
      package: _fontPackage,
      fontSize: size * k,
      height: line / size,
      fontWeight: w,
    );
    const semi = FontWeight.w600;
    const medium = FontWeight.w500;
    const body = FontWeight.w400;
    return TextTheme(
      headlineSmall: s(24, 32, semi),
      titleLarge: s(22, 28, semi),
      titleMedium: s(16, 24, semi),
      titleSmall: s(14, 20, semi),
      bodyLarge: s(16, 24, body),
      bodyMedium: s(14, 20, body),
      bodySmall: s(12, 16, body),
      labelLarge: s(14, 20, medium),
      labelMedium: s(12, 16, medium),
      labelSmall: s(11, 16, medium),
    );
  }

  /// Button labels are Bold (700) everywhere.
  static TextStyle? _buttonText(TextTheme t) => t.titleMedium?.copyWith(fontWeight: FontWeight.w700);

  /// Prices are Medium (500): use this next to formatPaise() output.
  static TextStyle price(TextStyle? base) => (base ?? const TextStyle()).copyWith(fontWeight: FontWeight.w500);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(seedColor: brand).copyWith(
      primary: brand,
      onPrimary: Colors.white,
      primaryContainer: brandTint,
      onPrimaryContainer: brandDeep,
      secondary: butter,
      surface: surfaceLow,
      onSurface: const Color(0xFF101828),
    );
    final text = _textTheme(1).apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusButton));
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      fontFamily: _font,
      package: _fontPackage,
      textTheme: text,
      scaffoldBackgroundColor: surfaceLow,
      appBarTheme: AppBarTheme(
        backgroundColor: surfaceLow,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusCard)),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: const BorderSide(color: cardBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF3F7FE),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(radiusButton), borderSide: const BorderSide(color: cardBorder)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(radiusButton), borderSide: const BorderSide(color: cardBorder)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(radiusButton), borderSide: const BorderSide(color: brand, width: 1.5)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, buttonHeight),
          shape: buttonShape,
          textStyle: _buttonText(text),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(textStyle: _buttonText(text))),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, buttonHeight),
          shape: buttonShape,
          side: const BorderSide(color: Color(0xFFC9DBF5), width: 1.5),
          textStyle: _buttonText(text),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: brandTint,
        labelTextStyle: WidgetStatePropertyAll(text.labelMedium),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(color: states.contains(WidgetState.selected) ? brandDeep : mutedText),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(radiusSheet))),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1F2937),
        contentTextStyle: text.bodyMedium?.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSmall)),
      ),
    );
  }

  static ThemeData riderDark() {
    final scheme = ColorScheme.fromSeed(seedColor: brand, brightness: Brightness.dark).copyWith(
      primary: brand,
      onPrimary: Colors.white,
      surface: riderBg,
      onSurface: const Color(0xFFF2F5F9),
      surfaceContainerLow: riderCard,
      surfaceContainer: riderCard,
      surfaceContainerHigh: riderRaised,
      surfaceContainerHighest: riderRaised,
      outlineVariant: riderBorder,
      error: riderNotDelivered,
    );
    // Same scale as the customer app, 10% bigger for outdoor reading.
    final text = _textTheme(1.1).apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
    const target = Size(riderTouchTarget, riderButtonHeight);
    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusButton));
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      fontFamily: _font,
      package: _fontPackage,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      textTheme: text,
      scaffoldBackgroundColor: riderBg,
      appBarTheme: AppBarTheme(
        backgroundColor: riderBg,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: riderCard,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: const BorderSide(color: riderBorder),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: riderCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusCard)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: riderCard,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(radiusSheet))),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: target, shape: buttonShape, textStyle: _buttonText(text)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(minimumSize: target, shape: buttonShape, textStyle: _buttonText(text)),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(textStyle: _buttonText(text))),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: target,
          shape: buttonShape,
          side: const BorderSide(color: Color(0xFF333D4D), width: 1.5),
          textStyle: _buttonText(text),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(minimumSize: const Size.square(riderTouchTarget))),
      listTileTheme: const ListTileThemeData(minVerticalPadding: 12),
    );
  }

  /// One colour per order status, used by the calendar, route list and admin.
  static Color statusColor(String status) {
    switch (status) {
      case 'delivered':
        return const Color(0xFF2E7D32);
      case 'scheduled':
        return const Color(0xFF1565C0);
      case 'skipped':
        return const Color(0xFF757575);
      case 'paused':
        return const Color(0xFF00838F); // teal: distinct from skipped on the calendar
      case 'skipped_low_balance':
        return const Color(0xFFEF6C00);
      case 'not_delivered':
        return const Color(0xFFC62828);
      case 'needs_review':
        return const Color(0xFF6A1B9A);
      default:
        return const Color(0xFF9E9E9E);
    }
  }
}
