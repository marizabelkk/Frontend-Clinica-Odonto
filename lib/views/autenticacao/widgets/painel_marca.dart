import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../ui/components/app_icon_circle.dart';
import '../../../ui/shell/app_logo.dart';

/// Painel de marca das telas de acesso no desktop.
class PainelMarca extends StatelessWidget {
  const PainelMarca({super.key});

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
    return ColoredBox(
      color: brand.navy,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xxxl),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (box.maxHeight - AppSpacing.xxxl * 2).clamp(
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
                      const AppLogo(),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Clínica Odonto',
                              style: text.titleMedium!.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Prontuário Digital',
                              style: text.bodySmall!.copyWith(
                                color: onNavySecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xxl,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            TextSpan(
                              text: 'Ensino que transforma ',
                              children: [
                                TextSpan(
                                  text: 'sorrisos',
                                  style: TextStyle(color: brand.gold),
                                ),
                              ],
                            ),
                            style: text.displaySmall!.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            'Um sistema pensado para apoiar a formação acadêmica, integrando alunos, professores e pacientes em um só lugar.',
                            style: text.bodyLarge!.copyWith(
                              color: onNavySecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxl),
                          for (final (icon, label) in benefits)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.lg,
                              ),
                              child: Row(
                                children: [
                                  AppIconCircle(
                                    icon,
                                    backgroundColor: AppBrandColors
                                        .light
                                        .navyLight
                                        .withValues(alpha: .15),
                                    foregroundColor: brand.gold,
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Text(
                                      label,
                                      style: text.bodyMedium!.copyWith(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const LinhaDourada(),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Cuidando de hoje,\nformando o amanhã.',
                        style: text.bodyLarge!.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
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
