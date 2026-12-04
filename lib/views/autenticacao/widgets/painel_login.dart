import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../ui/shell/app_logo.dart';
import 'linha_dourada.dart';
import 'login_decoracao.dart';
import 'login_medidas.dart';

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
        painter: const DecoracaoPainel(),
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
                                Text(
                                  'Clínica Odonto',
                                  style: tituloMarca(24, 30),
                                ),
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
                              style: tituloMarca(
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
