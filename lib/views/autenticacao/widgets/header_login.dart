import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../ui/shell/app_logo.dart';
import '../../../ui/shell/botao_alternar_tema.dart';
import '../../../ui/shell/botao_voltar.dart';
import 'linha_dourada.dart';
import 'login_decoracao.dart';
import 'login_medidas.dart';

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
          painter: const DecoracaoHeader(),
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
                        style: tituloMarca(30, 36),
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
                    child: BotaoVoltar(color: Colors.white),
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
