import 'package:flutter/material.dart';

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

enum FichaStatus {
  rascunho,
  aguardando,
  correcao,
  aprovada,
  recusada,

  /// Ficha invalidada pela Coordenação.
  anulada,

  /// Status que o app ainda não conhece.
  desconhecido,
}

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
    FichaStatus.anulada: StatusStyle(
      'Anulada',
      Icons.block,
      Color(0xFF57534E),
      Color(0xFFF1EFEC),
    ),
    FichaStatus.desconhecido: StatusStyle(
      'Status não reconhecido',
      Icons.help_outline,
      Color(0xFF4A5A70),
      Color(0xFFEEF1F5),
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
    FichaStatus.anulada: StatusStyle(
      'Anulada',
      Icons.block,
      Color(0xFFC9C3BB),
      Color(0xFF2A2724),
    ),
    FichaStatus.desconhecido: StatusStyle(
      'Status não reconhecido',
      Icons.help_outline,
      Color(0xFFA9B6C8),
      Color(0xFF1F2D42),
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
