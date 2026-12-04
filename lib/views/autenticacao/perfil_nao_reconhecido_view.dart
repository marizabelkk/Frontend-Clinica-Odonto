import 'package:flutter/material.dart';

import '../../models/usuario_model.dart';
import 'widgets/login_marca.dart';

class PerfilNaoReconhecidoView extends StatelessWidget {
  const PerfilNaoReconhecidoView({
    required this.usuario,
    required this.onLogout,
    super.key,
  });

  final UsuarioModel usuario;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) => MolduraLogin(
    title: 'Perfil não reconhecido',
    subtitle: '${usuario.nome}, o tipo da sua conta não foi reconhecido.',
    child: OutlinedButton.icon(
      onPressed: onLogout,
      icon: const Icon(Icons.logout, size: 20),
      label: const Text('Sair'),
    ),
  );
}
