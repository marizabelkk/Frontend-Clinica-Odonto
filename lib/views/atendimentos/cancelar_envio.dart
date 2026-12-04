import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/ficha_semiologia_model.dart';
import '../../ui/components/components.dart';
import '../../view_models/semiologia_view_model.dart';

/// Aviso antes de excluir um rascunho.
const avisoExclusaoRascunho =
    'A ficha e todo o seu histórico serão apagados para sempre, inclusive '
    'envios cancelados. Se for a única ficha, o atendimento, os sinais vitais '
    'e as marcações do odontograma dele também serão apagados.';

/// Pergunta e cancela o envio. Devolve `true` se a lista deve ser atualizada.
Future<bool> cancelarEnvio(BuildContext context, int fichaId) async {
  final confirmou = await showAppConfirm(
    context,
    title: 'Cancelar envio?',
    message:
        'A ficha sai da fila do professor e volta para você editar. '
        'O cancelamento fica no histórico.',
    confirmLabel: 'Cancelar envio',
    cancelLabel: 'Voltar',
    destructive: false,
  );
  if (!confirmou || !context.mounted) return false;
  final model = context.read<SemiologiaViewModel>();
  final status = await model.cancelarEnvio(fichaId);
  if (!context.mounted) return false;
  showAppSnackBar(
    context,
    status == null
        ? model.errorMessage ?? 'Não foi possível cancelar o envio.'
        : status == StatusFicha.rascunho
        ? 'Envio cancelado. A ficha voltou para Rascunho.'
        : 'Envio cancelado. A ficha voltou para Correção solicitada.',
  );
  // Se falhou, o professor pode ter decidido antes: a lista também mudou.
  return true;
}
