import 'dart:ui';

import 'package:material_ui/material_ui.dart';

abstract final class AppPalette {
  static const base = Color(0xFFF5F6FA);
  static const surface = Color(0xFFFFFFFF);
  static const primary = Color(0xFF5B5CE2);
  static const accent = Color(0xFFFFB454);
  static const text = Color(0xFF191B2A);
  static const muted = Color(0xFF777B8C);
  static const border = Color(0xFFE5E6EE);
  static const success = Color(0xFF32866A);
  static const alert = Color(0xFFC74852);
}

abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final background = isDark ? const Color(0xFF111218) : AppPalette.base;
    final surface = isDark ? const Color(0xFF1B1C25) : AppPalette.surface;
    final surfaceAlt = isDark
        ? const Color(0xFF252631)
        : const Color(0xFFEBECF4);
    final primary = isDark ? const Color(0xFFAAA9FF) : AppPalette.primary;
    final accent = isDark ? const Color(0xFFFFC16C) : AppPalette.accent;
    final text = isDark ? const Color(0xFFF2F2F7) : AppPalette.text;
    final muted = isDark ? const Color(0xFFA3A4B3) : AppPalette.muted;
    final border = isDark ? const Color(0xFF343540) : AppPalette.border;
    final success = isDark ? const Color(0xFF7DCBAA) : AppPalette.success;
    final alert = isDark ? const Color(0xFFFF858D) : AppPalette.alert;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: brightness,
          surface: surface,
          primary: primary,
          secondary: accent,
          tertiary: success,
          error: alert,
        ).copyWith(
          onSurface: text,
          onSurfaceVariant: muted,
          outline: border,
          outlineVariant: border,
        );
    final baseText = ThemeData(
      brightness: brightness,
    ).textTheme.apply(bodyColor: text, displayColor: text);
    final display = TextStyle(
      color: text,
      fontWeight: FontWeight.w700,
      height: 1.15,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      dividerColor: border,
      textTheme: baseText.copyWith(
        displayLarge: display.copyWith(fontSize: 36),
        displayMedium: display.copyWith(fontSize: 32),
        displaySmall: display.copyWith(fontSize: 28),
        headlineLarge: display.copyWith(fontSize: 28),
        headlineMedium: display.copyWith(fontSize: 24),
        headlineSmall: display.copyWith(fontSize: 22),
        titleLarge: display.copyWith(fontSize: 22),
        titleMedium: TextStyle(
          color: text,
          fontSize: 16,
          height: 1.4,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: text, fontSize: 16, height: 1.55),
        bodyMedium: TextStyle(color: text, fontSize: 14, height: 1.5),
        bodySmall: TextStyle(color: muted, fontSize: 13, height: 1.45),
        labelLarge: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        labelSmall: TextStyle(
          color: muted,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface.withValues(alpha: .82),
        surfaceTintColor: Colors.transparent,
        foregroundColor: text,
        centerTitle: false,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: text,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: IconThemeData(color: primary),
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: muted, fontSize: 16),
        labelStyle: TextStyle(color: muted, fontSize: 14),
        prefixIconColor: muted,
        suffixIconColor: primary,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: BorderSide(color: border),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(48, 46),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(48, 46),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return isDark ? const Color(0xFFB4BAC0) : const Color(0xFF747B83);
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return isDark ? surfaceAlt : const Color(0xFFE2E0D8);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: 8,
        iconColor: primary,
        textColor: text,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface.withValues(alpha: .82),
        indicatorColor: primary.withValues(alpha: isDark ? .24 : .12),
        elevation: 0,
        height: 76,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            color: selected ? primary : muted,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? primary : muted,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? surfaceAlt : text,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: primary),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: primary.withValues(alpha: .12),
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9999),
        ),
        labelStyle: TextStyle(color: text, fontSize: 13),
      ),
    );
  }
}

class AppThemeController extends InheritedWidget {
  const AppThemeController({
    required this.isDark,
    required this.onChanged,
    required super.child,
    super.key,
  });

  final bool isDark;
  final ValueChanged<bool> onChanged;

  static AppThemeController of(BuildContext context) {
    final controller = context
        .dependOnInheritedWidgetOfExactType<AppThemeController>();
    assert(controller != null, 'AppThemeController not found in widget tree');
    return controller!;
  }

  @override
  bool updateShouldNotify(AppThemeController oldWidget) =>
      isDark != oldWidget.isDark;
}

class AppPanel extends StatelessWidget {
  const AppPanel({
    required this.child,
    this.padding = EdgeInsets.zero,
    this.margin = EdgeInsets.zero,
    this.borderRadius = 18,
    this.tint,
    this.height,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double borderRadius;
  final Color? tint;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final panelColor = tint == null
        ? colors.surface.withValues(alpha: isDark ? .78 : .72)
        : Color.alphaBlend(
            tint!.withValues(alpha: .18),
            colors.surface.withValues(alpha: isDark ? .78 : .72),
          );
    final radius = BorderRadius.circular(borderRadius);

    return Container(
      margin: margin,
      height: height,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? .12 : .035),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: panelColor,
              borderRadius: radius,
              border: Border.all(
                color: colors.outlineVariant.withValues(alpha: .72),
              ),
            ),
            child: Material(type: MaterialType.transparency, child: child),
          ),
        ),
      ),
    );
  }
}
