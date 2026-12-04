import 'package:flutter/material.dart';

import 'app_colors.dart';

export 'app_colors.dart';

abstract final class AppTheme {
  // Identidade institucional. Em código novo, prefira `context.brand`.
  static const Color navy = Color(0xFF082B5C);
  static const Color royalBlue = Color(0xFF073E87);
  static const Color gold = Color(0xFFFFC900);
  static const Color lightText = Color(0xFF102B53);
  static const Color darkSurface = Color(0xFF101E32);
  static const Color darkText = Color(0xFFF4F7FC);

  static final ThemeData lightTheme = _buildTheme(
    brightness: Brightness.light,
    brand: AppBrandColors.light,
    status: AppStatusColors.light,
    condition: AppConditionColors.light,
    primary: navy,
    onPrimary: Colors.white,
    surface: Colors.white,
    foreground: lightText,
    border: const Color(0xFFDCE3ED),
  );

  // Sobre os tons claros do modo escuro, o texto é escuro: branco não atinge
  // o contraste mínimo de 4.5:1 (seção 9 do design system).
  static final ThemeData darkTheme = _buildTheme(
    brightness: Brightness.dark,
    brand: AppBrandColors.dark,
    status: AppStatusColors.dark,
    condition: AppConditionColors.dark,
    primary: const Color(0xFF8DBBFF),
    onPrimary: navy,
    surface: darkSurface,
    foreground: darkText,
    border: const Color(0xFF34445C),
  );

  static TextTheme _textTheme(Color color) {
    TextStyle style(double size, double line, FontWeight weight) => TextStyle(
      color: color,
      fontSize: size,
      height: line / size,
      fontWeight: weight,
      letterSpacing: 0,
    );
    return TextTheme(
      displaySmall: style(28, 36, FontWeight.w700),
      headlineSmall: style(22, 28, FontWeight.w600),
      titleLarge: style(18, 24, FontWeight.w600),
      titleMedium: style(16, 22, FontWeight.w600),
      bodyLarge: style(16, 24, FontWeight.w400),
      bodyMedium: style(14, 20, FontWeight.w400),
      bodySmall: style(12, 16, FontWeight.w400),
      labelLarge: style(14, 20, FontWeight.w600),
      labelMedium: style(12, 16, FontWeight.w500),
      labelSmall: style(12, 16, FontWeight.w500),
    );
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required AppBrandColors brand,
    required AppStatusColors status,
    required AppConditionColors condition,
    required Color primary,
    required Color onPrimary,
    required Color surface,
    required Color foreground,
    required Color border,
  }) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: royalBlue,
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      secondaryContainer: brand.navyLight,
      onSecondaryContainer: primary,
      surface: surface,
      onSurface: foreground,
      onSurfaceVariant: brand.textSecondary,
      outlineVariant: border,
      error: brand.danger,
      onError: isDark ? brand.bg : Colors.white,
    );
    final text = _textTheme(foreground);
    // Botões herdam a cor do próprio botão, não a do texto.
    const buttonText = TextStyle(
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
    );
    const buttonSize = Size(64, 48);
    final mdShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    );
    OutlineInputBorder fieldBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: brand.bg,
      textTheme: text,
      extensions: [brand, status, condition],
      appBarTheme: AppBarTheme(
        backgroundColor: brand.navy,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white, size: 24),
        actionsIconTheme: const IconThemeData(color: Colors.white, size: 24),
        titleTextStyle: text.headlineSmall!.copyWith(color: Colors.white),
        toolbarHeight: 64,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: isDark ? 0 : 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: border),
        ),
        titleTextStyle: TextStyle(
          color: foreground,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: TextStyle(color: foreground, fontSize: 14),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        modalBackgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: isDark ? 0 : 8,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
          side: BorderSide(color: border),
        ),
        showDragHandle: true,
        dragHandleColor: border,
      ),
      // `floatingLabelBehavior: never` entra com o AppTextField (etapa 2): antes
      // disso, ele esconderia o rótulo dos campos que usam `labelText`.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: brand.textSecondary),
        prefixIconColor: brand.textSecondary,
        helperStyle: text.bodySmall!.copyWith(color: brand.textSecondary),
        errorStyle: text.bodySmall!.copyWith(color: brand.danger),
        border: fieldBorder(border),
        enabledBorder: fieldBorder(border),
        disabledBorder: fieldBorder(border),
        focusedBorder: fieldBorder(primary, 1.5),
        errorBorder: fieldBorder(brand.danger),
        focusedErrorBorder: fieldBorder(brand.danger, 1.5),
      ),
      // Sem backgroundColor aqui: o padrão já é `primary`, e fixá-lo no tema
      // também pintaria `FilledButton.tonal`, que deve usar `navyLight`.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          shape: mdShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: BorderSide(color: primary),
          minimumSize: buttonSize,
          shape: mdShape,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: brand.royal,
          minimumSize: buttonSize,
          shape: mdShape,
          textStyle: buttonText,
        ),
      ),
      // Mantido até as telas antigas migrarem para FilledButton.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          minimumSize: buttonSize,
          shape: mdShape,
          textStyle: buttonText,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        elevation: 0,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final active = states.contains(WidgetState.selected);
          return text.labelSmall!.copyWith(
            color: active ? primary : brand.textSecondary,
            fontWeight: active ? FontWeight.w600 : null,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? primary
                : brand.textSecondary,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surface,
        elevation: 0,
        indicatorColor: brand.navyLight,
        selectedIconTheme: IconThemeData(color: primary, size: 24),
        unselectedIconTheme: IconThemeData(color: foreground, size: 24),
        selectedLabelTextStyle: text.labelSmall!.copyWith(color: primary),
        unselectedLabelTextStyle: text.labelSmall,
      ),
      tabBarTheme: TabBarThemeData(
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(color: brand.gold, width: 3),
        ),
        indicatorColor: brand.gold,
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: primary,
        unselectedLabelColor: brand.textSecondary,
        labelStyle: text.labelMedium!.copyWith(fontWeight: FontWeight.w600),
        unselectedLabelStyle: text.labelMedium,
        dividerColor: border,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: brand.navyLight,
        surfaceTintColor: Colors.transparent,
        showCheckmark: true,
        checkmarkColor: primary,
        labelStyle: text.labelMedium,
        secondaryLabelStyle: text.labelMedium!.copyWith(color: primary),
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: 12,
        titleTextStyle: text.titleMedium,
        subtitleTextStyle: text.bodySmall!.copyWith(color: brand.textSecondary),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? Colors.white : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) &&
                  !states.contains(WidgetState.disabled)
              ? primary
              : null,
        ),
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: brand.royal,
        textColor: onPrimary,
        textStyle: text.labelSmall,
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: brand.navy,
        contentTextStyle: text.bodyMedium!.copyWith(color: Colors.white),
        actionTextColor: Colors.white,
        closeIconColor: Colors.white,
        shape: mdShape,
      ),
    );
  }
}

abstract final class AppSpacing {
  static const double xs = 4,
      sm = 8,
      md = 12,
      lg = 16,
      xl = 24,
      xxl = 32,
      xxxl = 48;
  static const double pageCompact = 16, pageExpanded = 32;
  static const double maxContentWidth = 1280;
}

abstract final class AppRadius {
  static const double sm = 8, md = 12, lg = 16, xl = 20, sheet = 24, pill = 999;
}

abstract final class AppBreakpoints {
  static const double medium = 600, expanded = 1024;
}
