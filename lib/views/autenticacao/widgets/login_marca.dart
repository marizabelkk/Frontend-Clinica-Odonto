import 'package:flutter/material.dart';

import '../../../core/constants/app_info.dart';
import '../../../core/theme/app_theme.dart';
import '../../../ui/components/app_responsive.dart';
import '../../../ui/shell/botao_alternar_tema.dart';
import '../../../ui/shell/botao_voltar.dart';
import 'header_login.dart';
import 'login_medidas.dart';
import 'painel_login.dart';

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
                      child: BotaoVoltar(),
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
