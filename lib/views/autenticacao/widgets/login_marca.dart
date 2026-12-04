import 'package:flutter/material.dart';

import '../../../core/constants/app_info.dart';
import '../../../core/theme/app_theme.dart';
import '../../../ui/components/app_responsive.dart';
import '../../../ui/shell/app_logo.dart';
import '../../../widgets/botao_alternar_tema.dart';

/// Medidas só das telas de acesso: exceção da seção 5.4 do design system.
abstract final class LoginMedidas {
  /// Abaixo desta altura, o desktop usa medidas menores.
  static const double alturaBaixa = 860;
  static const double larguraCard = 520;
  static const double raioCard = 20;
  static const double raioIcone = 12;
  static const double curvaHeader = 44;

  /// Entre os blocos do formulário.
  static double espaco({required bool desktop}) => desktop ? 22 : 14;
}

TextStyle _titulo(double size, double line) => TextStyle(
  color: Colors.white,
  fontSize: size,
  height: line / size,
  fontWeight: FontWeight.w700,
);

/// Moldura do login e das telas de senha e ativação: painel de marca, card,
/// título e rodapé.
class MolduraLogin extends StatelessWidget {
  const MolduraLogin({
    required this.title,
    required this.child,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: context.isExpanded ? _desktop(context) : _mobile(context));

  Widget _desktop(BuildContext context) => Row(
    children: [
      const Expanded(flex: 46, child: PainelLogin()),
      Expanded(
        flex: 54,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final baixo = box.maxHeight < LoginMedidas.alturaBaixa;
              return Stack(
                children: [
                  SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xxl,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: box.maxHeight,
                        minWidth: double.infinity,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SizedBox(height: baixo ? 72 : 80),
                          Container(
                            constraints: const BoxConstraints(
                              maxWidth: LoginMedidas.larguraCard,
                            ),
                            padding: EdgeInsets.all(
                              baixo ? AppSpacing.xxl : AppSpacing.xxxl,
                            ),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface,
                              border: Border.all(
                                color: Theme.of(
                                  context,
                                ).colorScheme.outlineVariant,
                              ),
                              borderRadius: BorderRadius.circular(
                                LoginMedidas.raioCard,
                              ),
                            ),
                            child: _conteudo(context, desktop: true),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: AppSpacing.xl,
                            ),
                            child: RodapeLogin(versao: appVersion),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (ModalRoute.canPopOf(context) ?? false)
                    const Positioned(
                      top: AppSpacing.lg,
                      left: AppSpacing.xxl,
                      child: _BotaoVoltar(),
                    ),
                  const Positioned(
                    top: AppSpacing.lg,
                    right: AppSpacing.xxl,
                    child: BotaoAlternarTema(),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ],
  );

  Widget _mobile(BuildContext context) => SingleChildScrollView(
    child: Column(
      children: [
        const HeaderLogin(),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.lg,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              children: [_conteudo(context, desktop: false), _footer(context)],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _footer(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.lg),
    child: Text(
      appVersion,
      style: Theme.of(
        context,
      ).textTheme.bodySmall!.copyWith(color: context.brand.textSecondary),
    ),
  );

  /// Campos e botão um pouco maiores que no resto do app.
  ThemeData _tema(ThemeData theme, {required bool desktop}) {
    final altura = desktop ? 54.0 : 52.0;
    return theme.copyWith(
      // No computador o padrão é compacto e deixaria os campos mais baixos.
      visualDensity: VisualDensity.standard,
      textTheme: theme.textTheme.copyWith(
        labelMedium: theme.textTheme.labelMedium!.copyWith(
          fontSize: desktop ? 14 : 13,
        ),
      ),
      inputDecorationTheme: theme.inputDecorationTheme.copyWith(
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: (altura - 24) / 2,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: Size(64, altura),
          textStyle: theme.textTheme.titleMedium,
        ).merge(theme.filledButtonTheme.style),
      ),
    );
  }

  Widget _conteudo(BuildContext context, {required bool desktop}) {
    final theme = _tema(Theme.of(context), desktop: desktop);
    final text = theme.textTheme;
    return Theme(
      data: theme,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: text.headlineSmall!.copyWith(
              fontSize: desktop ? 32 : 26,
              height: desktop ? 40 / 32 : 32 / 26,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              subtitle!,
              style: text.bodyLarge!.copyWith(
                color: context.brand.textSecondary,
              ),
            ),
          ],
          SizedBox(height: LoginMedidas.espaco(desktop: desktop)),
          child,
        ],
      ),
    );
  }
}

class _BotaoVoltar extends StatelessWidget {
  const _BotaoVoltar({this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Voltar',
    color: color,
    onPressed: () => Navigator.maybePop(context),
    icon: const Icon(Icons.arrow_back),
  );
}

/// Painel de marca no desktop.
class PainelLogin extends StatelessWidget {
  const PainelLogin({super.key});

  static const benefits = [
    (Icons.assignment_outlined, 'Acompanhamento dos atendimentos'),
    (Icons.fact_check_outlined, 'Revisão e aprovação das fichas'),
    (Icons.description_outlined, 'Histórico completo dos pacientes'),
    (Icons.bar_chart_outlined, 'Mais organização para a clínica-escola'),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final brand = context.brand;
    final suave = Colors.white.withValues(alpha: .85);
    return ColoredBox(
      color: brand.navy,
      child: CustomPaint(
        painter: const _DecoracaoPainel(),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final baixo = box.maxHeight < LoginMedidas.alturaBaixa;
              final lateral = box.maxWidth < 600 ? 48.0 : 72.0;
              final vertical = baixo ? 40.0 : 56.0;
              final hero = (box.maxWidth / 11).clamp(40.0, baixo ? 48.0 : 60.0);
              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: lateral,
                  vertical: vertical,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (box.maxHeight - vertical * 2).clamp(
                      0,
                      double.infinity,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const AppLogo(size: 60),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Clínica Odonto', style: _titulo(24, 30)),
                                Text(
                                  'Prontuário Digital',
                                  style: text.bodyMedium!.copyWith(
                                    color: onNavySecondary,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: baixo ? AppSpacing.xl : AppSpacing.xxl,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                              TextSpan(
                                text: 'Ensino que\ntransforma\n',
                                children: [
                                  TextSpan(
                                    text: 'sorrisos',
                                    style: TextStyle(color: brand.gold),
                                  ),
                                ],
                              ),
                              style: _titulo(
                                hero,
                                hero * 1.05,
                              ).copyWith(letterSpacing: -1),
                            ),
                            SizedBox(height: baixo ? AppSpacing.lg : 28),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 460),
                              child: Text(
                                'Um sistema pensado para apoiar a formação acadêmica, integrando alunos, professores e pacientes em um só lugar.',
                                style: text.bodyLarge!.copyWith(
                                  color: suave,
                                  fontSize: baixo ? 16 : 18,
                                  height: 1.55,
                                ),
                              ),
                            ),
                            SizedBox(height: baixo ? AppSpacing.lg : 36),
                            for (final (i, (icon, label)) in benefits.indexed)
                              Padding(
                                padding: EdgeInsets.only(
                                  top: i == 0
                                      ? 0
                                      : baixo
                                      ? AppSpacing.sm
                                      : AppSpacing.lg,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: .10,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          LoginMedidas.raioIcone,
                                        ),
                                      ),
                                      child: Icon(
                                        icon,
                                        size: 22,
                                        color: brand.gold,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.lg),
                                    Expanded(
                                      child: Text(
                                        label,
                                        style: text.bodyLarge!.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const LinhaDourada(width: 48),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            'Cuidando de hoje,\nformando o amanhã.',
                            style: text.bodyLarge!.copyWith(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Topo no celular e no tablet.
class HeaderLogin extends StatelessWidget {
  const HeaderLogin({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: BorderRadius.vertical(
        bottom: Radius.elliptical(
          MediaQuery.sizeOf(context).width / 2,
          LoginMedidas.curvaHeader,
        ),
      ),
      child: ColoredBox(
        color: context.brand.navy,
        child: CustomPaint(
          painter: const _DecoracaoHeader(),
          child: SafeArea(
            bottom: false,
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xxl,
                    AppSpacing.lg,
                    40,
                  ),
                  child: Column(
                    children: [
                      const AppLogo(size: 84),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Clínica Odonto',
                        textAlign: TextAlign.center,
                        style: _titulo(30, 36),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Prontuário Digital',
                        style: text.bodyMedium!.copyWith(
                          color: onNavySecondary,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const LinhaDourada(width: 40),
                    ],
                  ),
                ),
                if (ModalRoute.canPopOf(context) ?? false)
                  const Positioned(
                    top: AppSpacing.sm,
                    left: AppSpacing.sm,
                    child: _BotaoVoltar(color: Colors.white),
                  ),
                const Positioned(
                  top: AppSpacing.sm,
                  right: AppSpacing.sm,
                  child: BotaoAlternarTema(color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rodapé no desktop.
class RodapeLogin extends StatelessWidget {
  const RodapeLogin({required this.versao, super.key});

  final String versao;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.school_outlined, size: 26, color: theme.colorScheme.primary),
        const SizedBox(width: AppSpacing.md),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Clínica Odontológica Universitária',
                style: theme.textTheme.labelLarge,
              ),
              Text(
                'Ensino, saúde e sociedade · $versao',
                style: theme.textTheme.bodySmall!.copyWith(
                  color: context.brand.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class LinhaDourada extends StatelessWidget {
  const LinhaDourada({this.width = 32, super.key});

  final double width;

  @override
  Widget build(BuildContext context) =>
      Container(width: width, height: 3, color: context.brand.gold);
}

abstract class _Decoracao extends CustomPainter {
  const _Decoracao();

  void disco(Canvas canvas, Offset centro, double raio) => canvas.drawCircle(
    centro,
    raio,
    Paint()..color = Colors.white.withValues(alpha: .05),
  );

  void aro(
    Canvas canvas,
    Offset centro,
    double raio,
    double alpha,
    double espessura,
  ) => canvas.drawCircle(
    centro,
    raio,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = espessura
      ..color = Colors.white.withValues(alpha: alpha),
  );

  void pontos(Canvas canvas, Rect area, double passo, double raio) {
    final paint = Paint()..color = Colors.white.withValues(alpha: .10);
    for (var x = area.left + 2; x < area.right; x += passo) {
      for (var y = area.top + 2; y < area.bottom; y += passo) {
        canvas.drawCircle(Offset(x, y), raio, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Decoracao oldDelegate) => false;
}

class _DecoracaoPainel extends _Decoracao {
  const _DecoracaoPainel();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final topo = Offset(size.width - 60, 110);
    disco(canvas, topo, 250);
    aro(canvas, topo, 310, .10, 1.5);
    aro(canvas, topo, 370, .07, 1.5);
    aro(canvas, topo, 430, .04, 1.5);
    disco(canvas, Offset(40, size.height - 20), 210);
    pontos(
      canvas,
      Rect.fromLTWH(size.width - 220, size.height - 290, 200, 200),
      22,
      1.6,
    );
  }
}

class _DecoracaoHeader extends _Decoracao {
  const _DecoracaoHeader();

  @override
  void paint(Canvas canvas, Size size) {
    final topo = Offset(size.width - 30, 40);
    disco(canvas, topo, 96);
    aro(canvas, topo, 128, .10, 1.2);
    aro(canvas, topo, 160, .06, 1.2);
    disco(canvas, const Offset(14, 150), 58);
    pontos(canvas, const Rect.fromLTWH(20, 16, 90, 72), 18, 1.4);
  }
}
