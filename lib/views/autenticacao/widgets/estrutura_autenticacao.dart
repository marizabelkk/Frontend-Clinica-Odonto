import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../ui/components/app_notice.dart';
import '../../../ui/components/app_responsive.dart';
import '../../../ui/shell/app_headers.dart';
import '../../../ui/shell/app_shell_scope.dart';
import '../../../widgets/botao_alternar_tema.dart';
import 'painel_marca.dart';

/// Moldura das telas de senha e ativação.
///
/// "Alterar senha" abre estas telas dentro do `AppShell`: ali não há painel de
/// marca, porque o menu lateral já mostra a marca.
class EstruturaAutenticacao extends StatelessWidget {
  const EstruturaAutenticacao({
    required this.title,
    required this.child,
    super.key,
  });

  final String title;
  final Widget child;

  static bool dentroDoApp(BuildContext context) =>
      AppTabScope.maybeOf(context) != null;

  @override
  Widget build(BuildContext context) {
    final dentro = dentroDoApp(context);
    if (!context.isExpanded) {
      return Scaffold(
        appBar: PageHeader(
          title: title,
          actions: [
            if (!dentro || !context.isCompact)
              const BotaoAlternarTema(color: Colors.white),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xl,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: child,
              ),
            ),
          ),
        ),
      );
    }
    if (dentro) {
      return Scaffold(
        appBar: AppTopBar(
          title: title,
          parentTitle: 'Perfil',
          themeButton: const BotaoAlternarTema(),
        ),
        body: _card(child),
      );
    }
    return Scaffold(
      body: Row(
        children: [
          const Expanded(flex: 45, child: PainelMarca()),
          Expanded(
            flex: 55,
            child: SafeArea(
              child: Stack(
                children: [
                  _card(
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        child,
                      ],
                    ),
                  ),
                  if (ModalRoute.canPopOf(context) ?? false)
                    Positioned(
                      top: AppSpacing.lg,
                      left: AppSpacing.lg,
                      child: IconButton(
                        tooltip: 'Voltar',
                        onPressed: () => Navigator.maybePop(context),
                        icon: const Icon(Icons.arrow_back),
                      ),
                    ),
                  const Positioned(
                    top: AppSpacing.lg,
                    right: AppSpacing.lg,
                    child: BotaoAlternarTema(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(Widget content) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: SizedBox(
        width: 440,
        child: Card(
          child: Padding(padding: const EdgeInsets.all(40), child: content),
        ),
      ),
    ),
  );
}

/// Texto de apoio no topo do formulário.
class ApoioAutenticacao extends StatelessWidget {
  const ApoioAutenticacao(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(
      context,
    ).textTheme.bodyMedium!.copyWith(color: context.brand.textSecondary),
  );
}

class ErroAutenticacao extends StatelessWidget {
  const ErroAutenticacao(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.lg),
    child: Semantics(liveRegion: true, child: AppNotice.error(title: message)),
  );
}

class BotaoMostrarSenha extends StatelessWidget {
  const BotaoMostrarSenha({
    required this.obscure,
    required this.onPressed,
    super.key,
  });

  final bool obscure;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: obscure ? 'Mostrar senha' : 'Ocultar senha',
    onPressed: onPressed,
    icon: Icon(
      obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      size: 20,
    ),
  );
}

/// Botão principal, com indicador enquanto envia.
class BotaoEnviar extends StatelessWidget {
  const BotaoEnviar({
    required this.label,
    required this.loading,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: loading ? null : onPressed,
    child: loading
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              semanticsLabel: 'Enviando',
            ),
          )
        : Text(label),
  );
}
