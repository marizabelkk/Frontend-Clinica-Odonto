import 'package:flutter/material.dart';

import '../../../core/utils/api_date.dart';
import '../../../models/decisao_ficha_model.dart';
import '../../../ui/components/components.dart';

/// Ficha anulada: o motivo e quem anulou. Sem os dados da API, avisa só que
/// a ficha foi anulada.
class AvisoAnulacao extends StatelessWidget {
  const AvisoAnulacao(this.anulacao, {super.key});

  final AnulacaoModel? anulacao;

  @override
  Widget build(BuildContext context) {
    final a = anulacao;
    final autor = autorEData(a?.anuladaPor, a?.anuladaEm);
    final anterior = a?.statusAnterior;
    return AppNotice(
      title: 'Ficha anulada',
      message: [
        'Motivo: ${a?.motivo ?? 'não informado'}',
        if (autor.isNotEmpty) 'Anulada por: $autor',
        if (anterior != null)
          'Status antes da anulação: ${statusFichaLabel(anterior)}',
        'A ficha não vale mais e não pode ser editada nem avaliada. '
            'Ela fica no prontuário só para consulta.',
      ].join('\n'),
    );
  }
}
