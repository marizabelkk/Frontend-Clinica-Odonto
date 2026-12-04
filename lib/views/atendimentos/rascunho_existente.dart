import 'package:flutter/material.dart';

import '../../core/utils/api_date.dart';
import '../../ui/components/components.dart';
import '../../view_models/atendimento_view_model.dart';

/// Cada aluno tem no máximo um rascunho de cada tipo de ficha por paciente.
/// Pergunta se o aluno quer continuar o que já começou.
Future<bool> perguntarContinuarRascunho(
  BuildContext context,
  RascunhoSemiologia rascunho,
) {
  final inicio = rascunho.atendimento.iniciadoEm;
  final quando = inicio == null ? '' : ', iniciado em ${formatarData(inicio)}';
  return showAppConfirm(
    context,
    title: 'Você já tem um rascunho',
    message:
        'Já existe um rascunho de Semiologia deste paciente$quando. '
        'Só é possível ter um rascunho de cada ficha por paciente: continue '
        'de onde parou ou, para começar do zero, exclua o rascunho em '
        'Atendimentos.',
    confirmLabel: 'Continuar rascunho',
    destructive: false,
  );
}
