import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../ui/shell/app_logo.dart';
import '../../../widgets/botao_alternar_tema.dart';
import 'painel_marca.dart';

/// Medidas só do login: exceção da seção 5.4 do design system.
abstract final class LoginMedidas {
  /// Abaixo desta altura, o desktop usa medidas menores.
  static const double alturaBaixa = 860;
  static const double larguraCard = 520;
  static const double raioCard = 20;
  static const double raioIcone = 12;
  static const double curvaHeader = 44;
}

TextStyle _titulo(double size, double line) => TextStyle(
  color: Colors.white,
  fontSize: size,
  height: line / size,
  fontWeight: FontWeight.w700,
);

/// Painel de marca do login no desktop.
class PainelLogin extends StatelessWidget {
  const PainelLogin({super.key});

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
                            for (final (i, (icon, label))
                                in PainelMarca.benefits.indexed)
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

/// Topo do login no celular e no tablet.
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

/// Rodapé do login no desktop.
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
