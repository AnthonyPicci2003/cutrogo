import 'package:material_ui/material_ui.dart';

abstract final class AppPalette {
  static const brand = Color(0xFF1B4F72);
  static const brandLight = Color(0xFF5C8AA8);
  static const brandAccent = Color(0xFFEDF3F7);
  static const success = Color(0xFF32735E);
  static const warning = Color(0xFFE8A020);
  static const error = Color(0xFFC0392B);
  static const info = Color(0xFF5478AD);
  static const grey50 = Color(0xFFF7F6F2);
  static const grey100 = Color(0xFFF1F0EB);
  static const grey200 = Color(0xFFE2E0D8);
  static const grey400 = Color(0xFFBEBBB2);
  static const grey600 = Color(0xFF626B78);
  static const grey800 = Color(0xFF343948);
  static const grey900 = Color(0xFF1A1A2E);
}

abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const xxxl = 32.0;
  static const huge = 48.0;
  static const pagePadding = EdgeInsets.symmetric(horizontal: lg);
  static const cardPadding = EdgeInsets.all(lg);
  static const radiusInput = 4.0;
  static const radiusSm = 8.0;
  static const radiusMd = 12.0;
  static const radiusLg = 18.0;
  static const radiusFull = 100.0;
}

abstract final class AppTextStyles {
  static const displayLarge = TextStyle(
    fontFamily: 'serif',
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );
  static const displayMedium = TextStyle(
    fontFamily: 'serif',
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.25,
  );
  static const headlineLarge = TextStyle(
    fontFamily: 'serif',
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );
  static const headlineMedium = TextStyle(
    fontFamily: 'Inter',
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );
  static const headlineSmall = TextStyle(
    fontFamily: 'Inter',
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );
  static const bodyLarge = TextStyle(
    fontFamily: 'Inter',
    fontSize: 16,
    height: 1.5,
  );
  static const bodyMedium = TextStyle(
    fontFamily: 'Inter',
    fontSize: 14,
    height: 1.5,
  );
  static const bodySmall = TextStyle(
    fontFamily: 'Inter',
    fontSize: 13,
    height: 1.5,
  );
  static const labelLarge = TextStyle(
    fontFamily: 'Inter',
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.4,
  );
  static const labelMedium = TextStyle(
    fontFamily: 'Inter',
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.4,
    letterSpacing: 0.5,
  );
  static const labelSmall = TextStyle(
    fontFamily: 'Inter',
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.4,
    letterSpacing: 0.4,
  );
  static const caption = TextStyle(
    fontFamily: 'Inter',
    fontSize: 12,
    height: 1.4,
  );
}

abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final primary = isDark ? AppPalette.brandLight : AppPalette.brand;
    final surface = isDark ? const Color(0xFF1C2730) : Colors.white;
    final background = isDark ? const Color(0xFF121922) : AppPalette.grey50;
    final onSurface = isDark ? const Color(0xFFF3F4F5) : AppPalette.grey900;
    final onSurfaceVariant = isDark
        ? const Color(0xFFA9B2BC)
        : AppPalette.grey600;
    final outline = isDark ? const Color(0xFF36424D) : AppPalette.grey200;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppPalette.brand,
          brightness: brightness,
        ).copyWith(
          primary: primary,
          secondary: AppPalette.warning,
          surface: surface,
          onSurface: onSurface,
          onSurfaceVariant: onSurfaceVariant,
          onSecondary: AppPalette.grey900,
          outline: outline,
          outlineVariant: outline,
          secondaryContainer: isDark
              ? const Color(0xFF493713)
              : const Color(0xFFFFF4DC),
          onSecondaryContainer: isDark
              ? const Color(0xFFFFE6B0)
              : const Color(0xFF80530B),
          error: isDark ? const Color(0xFFEF9A9A) : AppPalette.error,
          primaryContainer: isDark
              ? const Color(0xFF263B4C)
              : AppPalette.brandAccent,
        );
    final baseText = ThemeData(
      brightness: brightness,
      fontFamily: 'Inter',
    ).textTheme.apply(bodyColor: onSurface, displayColor: onSurface);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      dividerColor: outline,
      textTheme: baseText.copyWith(
        displayLarge: AppTextStyles.displayLarge.copyWith(color: onSurface),
        displayMedium: AppTextStyles.displayMedium.copyWith(color: onSurface),
        displaySmall: AppTextStyles.displayMedium.copyWith(color: onSurface),
        headlineLarge: AppTextStyles.headlineLarge.copyWith(color: onSurface),
        headlineMedium: AppTextStyles.headlineMedium.copyWith(color: onSurface),
        headlineSmall: AppTextStyles.headlineSmall.copyWith(color: onSurface),
        titleLarge: AppTextStyles.headlineLarge.copyWith(color: onSurface),
        titleMedium: AppTextStyles.headlineSmall.copyWith(color: onSurface),
        titleSmall: AppTextStyles.labelLarge.copyWith(color: onSurface),
        bodyLarge: AppTextStyles.bodyLarge.copyWith(color: onSurface),
        bodyMedium: AppTextStyles.bodyMedium.copyWith(color: onSurface),
        bodySmall: AppTextStyles.bodySmall.copyWith(color: onSurfaceVariant),
        labelLarge: AppTextStyles.labelLarge.copyWith(color: onSurface),
        labelMedium: AppTextStyles.labelMedium.copyWith(
          color: onSurfaceVariant,
        ),
        labelSmall: AppTextStyles.labelSmall.copyWith(color: onSurfaceVariant),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: onSurface,
        centerTitle: false,
        elevation: 0,
        titleTextStyle: AppTextStyles.headlineLarge.copyWith(color: onSurface),
        iconTheme: IconThemeData(color: onSurface),
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          side: BorderSide(color: outline),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: onSurfaceVariant),
        labelStyle: TextStyle(color: onSurfaceVariant),
        prefixIconColor: onSurfaceVariant,
        suffixIconColor: onSurfaceVariant,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
          borderSide: BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
          borderSide: BorderSide(color: primary),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
          textStyle: AppTextStyles.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
          side: BorderSide(color: primary),
          textStyle: AppTextStyles.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: AppTextStyles.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
        height: 76,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => AppTextStyles.labelSmall.copyWith(
            color: states.contains(WidgetState.selected)
                ? primary
                : onSurfaceVariant,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? primary
                : onSurfaceVariant,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? surface : AppPalette.grey900,
        contentTextStyle: AppTextStyles.bodyMedium.copyWith(
          color: Colors.white,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: primary),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: outline),
        shape: const StadiumBorder(),
        labelStyle: AppTextStyles.labelSmall.copyWith(color: onSurface),
      ),
    );
  }
}

class AppThemeController extends InheritedWidget {
  const AppThemeController({
    required this.themeMode,
    required this.onPreviewChanged,
    required this.onSave,
    required super.child,
    super.key,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onPreviewChanged;
  final Future<void> Function(ThemeMode) onSave;

  static AppThemeController of(BuildContext context) {
    final controller = context
        .dependOnInheritedWidgetOfExactType<AppThemeController>();
    assert(controller != null, 'AppThemeController not found in widget tree');
    return controller!;
  }

  @override
  bool updateShouldNotify(AppThemeController oldWidget) =>
      themeMode != oldWidget.themeMode;
}

class AppPanel extends StatelessWidget {
  const AppPanel({
    required this.child,
    this.padding = EdgeInsets.zero,
    this.margin = EdgeInsets.zero,
    this.borderRadius = AppSpacing.radiusLg,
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
    final colors = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(borderRadius);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = tint == null
        ? colors.surface
        : Color.alphaBlend(tint!.withValues(alpha: .12), colors.surface);
    return Container(
      height: height,
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: background,
        borderRadius: radius,
        border: Border.all(color: colors.outline),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? .16 : .04),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}
