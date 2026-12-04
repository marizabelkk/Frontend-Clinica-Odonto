import 'package:flutter/material.dart';

import '../../models/paciente_model.dart';
import '../../ui/components/components.dart';
import '../../view_models/paciente_view_model.dart';

/// Pede confirmação e exclui o cadastro. A API recusa (409) quando o paciente
/// já tem atendimentos: a mensagem dela aparece para quem tentou.
Future<void> excluirPaciente(
  BuildContext context,
  PacienteViewModel model,
  PacienteModel paciente,
) async {
  final id = paciente.pacienteId;
  if (id == null || model.isDeleting) return;
  final confirmado = await showAppConfirm(
    context,
    title: 'Excluir paciente',
    message:
        'Tem certeza que deseja excluir ${paciente.nomeCompleto ?? 'este paciente'}? '
        'Esta ação não pode ser desfeita. Só é possível excluir cadastros '
        'sem atendimentos.',
    confirmLabel: 'Excluir',
  );
  if (!confirmado || !context.mounted) return;
  final excluido = await model.deletePatient(id);
  if (!context.mounted) return;
  showAppSnackBar(
    context,
    excluido
        ? 'Paciente excluído.'
        : model.errorMessage ?? 'Não foi possível excluir o paciente.',
  );
  // A exclusão recusada não é erro da lista.
  if (!excluido) model.clearError();
}
