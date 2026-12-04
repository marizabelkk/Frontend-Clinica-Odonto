import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../ui/components/app_notice.dart';
import '../../../ui/components/app_responsive.dart';
import '../../../ui/shell/app_headers.dart';
import '../../../ui/shell/app_shell_scope.dart';
import '../../../widgets/botao_alternar_tema.dart';
import 'login_marca.dart';

/// Telas de senha e ativação: fora do app, a mesma moldura do login.
///
/// "Alterar senha" abre estas telas dentro do `AppShell`: ali não há painel de
/// marca, porque o menu lateral já mostra a marca.
class EstruturaAutenticacao extends StatelessWidget {
  const EstruturaAutenticacao({
    required this.title,
    required this.child,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  static bool dentroDoApp(BuildContext context) =>
      AppTabScope.maybeOf(context) != null;

  @override
  Widget build(BuildContext context) {
    if (!dentroDoApp(context)) {
      return MolduraLogin(title: title, subtitle: subtitle, child: child);
    }
    final conteudo = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (subtitle != null) ...[
          Text(
            subtitle!,
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
              color: context.brand.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
        child,
      ],
    );
    if (!context.isExpanded) {
      return Scaffold(
        appBar: PageHeader(
          title: title,
          actions: [
            if (!context.isCompact)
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
                child: conteudo,
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppTopBar(
        title: title,
        parentTitle: 'Perfil',
        themeButton: const BotaoAlternarTema(),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: SizedBox(
            width: 440,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: conteudo,
              ),
            ),
          ),
        ),
      ),
    );
  }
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
