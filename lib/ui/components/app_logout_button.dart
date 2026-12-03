import 'package:flutter/material.dart';

import 'app_danger_button.dart';

enum _LogoutStyle { menu, rail, profile }

class AppLogoutButton extends StatelessWidget {
  /// Rodapé do menu lateral.
  const AppLogoutButton.menu({required this.onLogout, super.key})
    : _style = _LogoutStyle.menu;

  /// Rodapé da barra lateral ou do menu recolhido: só o ícone.
  const AppLogoutButton.rail({required this.onLogout, super.key})
    : _style = _LogoutStyle.rail;

  /// Fim da tela Perfil.
  const AppLogoutButton.profile({required this.onLogout, super.key})
    : _style = _LogoutStyle.profile;

  /// Chamado somente depois da confirmação.
  final VoidCallback onLogout;
  final _LogoutStyle _style;

  Future<void> _confirm(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sair da conta?'),
        content: const Text(
          'Você precisará entrar novamente para acessar o sistema.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          AppDangerButton.filled(
            label: 'Sair',
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (confirmed == true) onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final style = TextButton.styleFrom(
      foregroundColor: Theme.of(context).colorScheme.error,
    );
    return switch (_style) {
      _LogoutStyle.menu => TextButton.icon(
        onPressed: () => _confirm(context),
        style: style,
        icon: const Icon(Icons.logout, size: 20),
        label: const Text('Sair'),
      ),
      _LogoutStyle.rail => Tooltip(
        message: 'Sair',
        child: TextButton(
          onPressed: () => _confirm(context),
          style: style,
          child: const Icon(Icons.logout),
        ),
      ),
      _LogoutStyle.profile => SizedBox(
        width: double.infinity,
        child: AppDangerButton(
          label: 'Sair da conta',
          icon: Icons.logout,
          onPressed: () => _confirm(context),
        ),
      ),
    };
  }
}
