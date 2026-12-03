import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../view_models/autenticacao_view_model.dart';
import 'entrar_view.dart';

/// Encerra a sessão e volta para o login.
void sairDaConta(BuildContext context) {
  context.read<AutenticacaoViewModel>().logout();
  // Cada destino do menu tem seu Navigator: o login fica no principal.
  Navigator.of(context, rootNavigator: true).pushAndRemoveUntil<void>(
    MaterialPageRoute<void>(builder: (_) => const EntrarView()),
    (_) => false,
  );
}
