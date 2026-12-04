import 'package:flutter/material.dart';

abstract final class AppTheme {
  // Identidade institucional. Em código novo, prefira `context.brand`.
  static const Color navy = Color(0xFF082B5C);
  static const Color royalBlue = Color(0xFF073E87);
  static const Color gold = Color(0xFFFFC900);
  static const Color lightText = Color(0xFF102B53);
  static const Color darkBackground = Color(0xFF071426);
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

@immutable
class AppBrandColors extends ThemeExtension<AppBrandColors> {
  const AppBrandColors({
    required this.navy,
    required this.royal,
    required this.navyLight,
    required this.gold,
    required this.bg,
    required this.textSecondary,
    required this.danger,
    required this.dangerBg,
  });

  final Color navy, royal, navyLight, gold, bg, textSecondary, danger, dangerBg;

  static const light = AppBrandColors(
    navy: Color(0xFF082B5C),
    royal: Color(0xFF073E87),
    navyLight: Color(0xFFE8EEF8),
    gold: Color(0xFFFFC900),
    bg: Color(0xFFF5F7FA),
    textSecondary: Color(0xFF5B6B80),
    danger: Color(0xFFD92332),
    dangerBg: Color(0xFFFDECEE),
  );

  static const dark = AppBrandColors(
    navy: Color(0xFF082B5C),
    royal: Color(0xFF8DBBFF),
    navyLight: Color(0xFF1A2D4A),
    gold: Color(0xFFFFC900),
    bg: Color(0xFF071426),
    textSecondary: Color(0xFFA9B6C8),
    danger: Color(0xFFFF6B73),
    dangerBg: Color(0xFF3A1418),
  );

  @override
  AppBrandColors copyWith({
    Color? navy,
    Color? royal,
    Color? navyLight,
    Color? gold,
    Color? bg,
    Color? textSecondary,
    Color? danger,
    Color? dangerBg,
  }) {
    return AppBrandColors(
      navy: navy ?? this.navy,
      royal: royal ?? this.royal,
      navyLight: navyLight ?? this.navyLight,
      gold: gold ?? this.gold,
      bg: bg ?? this.bg,
      textSecondary: textSecondary ?? this.textSecondary,
      danger: danger ?? this.danger,
      dangerBg: dangerBg ?? this.dangerBg,
    );
  }

  @override
  AppBrandColors lerp(ThemeExtension<AppBrandColors>? other, double t) {
    if (other is! AppBrandColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppBrandColors(
      navy: l(navy, other.navy),
      royal: l(royal, other.royal),
      navyLight: l(navyLight, other.navyLight),
      gold: l(gold, other.gold),
      bg: l(bg, other.bg),
      textSecondary: l(textSecondary, other.textSecondary),
      danger: l(danger, other.danger),
      dangerBg: l(dangerBg, other.dangerBg),
    );
  }
}

enum FichaStatus { rascunho, aguardando, correcao, aprovada, recusada }

@immutable
class StatusStyle {
  const StatusStyle(this.label, this.icon, this.fg, this.bg);
  final String label;
  final IconData icon;
  final Color fg, bg;
}

/// Cores das condições do odontograma, pelo código do catálogo.
@immutable
class AppConditionColors extends ThemeExtension<AppConditionColors> {
  const AppConditionColors(this.colors);

  final Map<String, Color> colors;

  /// Condição fora da lista: uma cor fixa, calculada pelo id.
  Color of(int id, String? codigo) =>
      colors[codigo?.toUpperCase()] ??
      HSVColor.fromAHSV(1, (id * 137.508) % 360, .78, .86).toColor();

  static const light = AppConditionColors({
    'HIGIDO': Color(0xFF607D8B),
    'CARIE': Color(0xFFD32F2F),
    'RESTAURACAO': Color(0xFF1565C0),
    'AUSENTE': Color(0xFF455A64),
    'EXTRACAO_INDICADA': Color(0xFFF57C00),
    'COROA': Color(0xFF7B1FA2),
    'IMPLANTE': Color(0xFF00897B),
    'ENDODONTIA': Color(0xFF3949AB),
    'FRATURA': Color(0xFFC2185B),
    'SELANTE': Color(0xFF2E7D32),
    'RAIZ_RESIDUAL': Color(0xFF6D4C41),
    'NAO_ERUPCIONADO': Color(0xFF00838F),
    'PROTESE': Color(0xFFF9A825),
    'MANCHA_BRANCA': Color(0xFFAFB42B),
  });

  /// Iguais às do claro, menos as que somem sobre o fundo escuro.
  static const dark = AppConditionColors({
    'HIGIDO': Color(0xFF607D8B),
    'CARIE': Color(0xFFD32F2F),
    'RESTAURACAO': Color(0xFF42A5F5),
    'AUSENTE': Color(0xFF90A4AE),
    'EXTRACAO_INDICADA': Color(0xFFF57C00),
    'COROA': Color(0xFFBA68C8),
    'IMPLANTE': Color(0xFF00897B),
    'ENDODONTIA': Color(0xFF7986CB),
    'FRATURA': Color(0xFFF06292),
    'SELANTE': Color(0xFF2E7D32),
    'RAIZ_RESIDUAL': Color(0xFFA1887F),
    'NAO_ERUPCIONADO': Color(0xFF00838F),
    'PROTESE': Color(0xFFF9A825),
    'MANCHA_BRANCA': Color(0xFFAFB42B),
  });

  @override
  AppConditionColors copyWith({Map<String, Color>? colors}) =>
      AppConditionColors(colors ?? this.colors);

  @override
  AppConditionColors lerp(
    ThemeExtension<AppConditionColors>? other,
    double t,
  ) => other is! AppConditionColors || t < .5 ? this : other;
}

@immutable
class AppStatusColors extends ThemeExtension<AppStatusColors> {
  const AppStatusColors(this.styles);
  final Map<FichaStatus, StatusStyle> styles;

  StatusStyle of(FichaStatus s) => styles[s]!;

  static const light = AppStatusColors({
    FichaStatus.rascunho: StatusStyle(
      'Rascunho',
      Icons.edit_outlined,
      Color(0xFF4A5A70),
      Color(0xFFEEF1F5),
    ),
    FichaStatus.aguardando: StatusStyle(
      'Aguardando aprovação',
      Icons.schedule,
      Color(0xFF8A5300),
      Color(0xFFFFF4D6),
    ),
    FichaStatus.correcao: StatusStyle(
      'Correção solicitada',
      Icons.undo,
      Color(0xFFB23A0B),
      Color(0xFFFFEDE3),
    ),
    FichaStatus.aprovada: StatusStyle(
      'Aprovada',
      Icons.check_circle_outline,
      Color(0xFF19763A),
      Color(0xFFE3F4E8),
    ),
    FichaStatus.recusada: StatusStyle(
      'Recusada',
      Icons.error_outline,
      Color(0xFFC91F2E),
      Color(0xFFFDECEE),
    ),
  });

  static const dark = AppStatusColors({
    FichaStatus.rascunho: StatusStyle(
      'Rascunho',
      Icons.edit_outlined,
      Color(0xFFA9B6C8),
      Color(0xFF1F2D42),
    ),
    FichaStatus.aguardando: StatusStyle(
      'Aguardando aprovação',
      Icons.schedule,
      Color(0xFFFFC94D),
      Color(0xFF3A2E0A),
    ),
    FichaStatus.correcao: StatusStyle(
      'Correção solicitada',
      Icons.undo,
      Color(0xFFFF9A62),
      Color(0xFF3A1F12),
    ),
    FichaStatus.aprovada: StatusStyle(
      'Aprovada',
      Icons.check_circle_outline,
      Color(0xFF6FD08C),
      Color(0xFF12301D),
    ),
    FichaStatus.recusada: StatusStyle(
      'Recusada',
      Icons.error_outline,
      Color(0xFFFF6B73),
      Color(0xFF3A1418),
    ),
  });

  @override
  AppStatusColors copyWith({Map<FichaStatus, StatusStyle>? styles}) =>
      AppStatusColors(styles ?? this.styles);

  @override
  AppStatusColors lerp(ThemeExtension<AppStatusColors>? other, double t) =>
      t < 0.5 ? this : (other as AppStatusColors? ?? this);
}

extension AppThemeX on BuildContext {
  AppBrandColors get brand => Theme.of(this).extension<AppBrandColors>()!;
  AppStatusColors get status => Theme.of(this).extension<AppStatusColors>()!;
  AppConditionColors get condition =>
      Theme.of(this).extension<AppConditionColors>()!;
}
