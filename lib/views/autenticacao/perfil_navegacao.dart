import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../view_models/autenticacao_view_model.dart';
import '../aluno/perfil_aluno_view.dart';
import 'entrar_view.dart';

/// Encerra a sessão e volta para o login.
void sairDaConta(BuildContext context) {
  context.read<AutenticacaoViewModel>().logout();
  Navigator.of(context).pushAndRemoveUntil<void>(
    MaterialPageRoute<void>(builder: (_) => const EntrarView()),
    (_) => false,
  );
}

/// Abre o perfil do usuário autenticado (aluno ou recepção).
void abrirPerfil(BuildContext context) {
  final usuario = context.read<AutenticacaoViewModel>().usuario;
  if (usuario == null) return;
  Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (perfilContext) => PerfilAlunoView(
        usuario: usuario,
        onLogout: () => sairDaConta(perfilContext),
      ),
    ),
  );
}
