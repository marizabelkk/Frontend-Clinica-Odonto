import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/professor_ficha_model.dart';
import '../../ui/components/components.dart';
import '../../view_models/professor_view_model.dart';
import 'revisar_fichas_view.dart';

/// Abre a ficha e, na volta, atualiza as listas. Se falhar, avisa.
Future<void> abrirFicha(
  BuildContext context,
  ProfessorFichaModel ficha, {
  Future<void> Function()? aoVoltar,
}) async {
  final model = context.read<ProfessorViewModel>();
  final carregada = await model.loadFicha(ficha.id);
  if (!context.mounted) return;
  if (!carregada) {
    showAppSnackBar(
      context,
      model.errorMessage ?? 'Não foi possível abrir a ficha.',
    );
    // O erro é da ficha, não da lista.
    model.clearError();
    return;
  }
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => const RevisarFichasView()),
  );
  if (context.mounted) await (aoVoltar ?? model.loadDashboard)();
}
