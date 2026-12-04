import 'package:flutter/material.dart';

import '../../../core/utils/api_date.dart';
import '../../../models/decisao_ficha_model.dart';
import '../../../ui/components/components.dart';

/// Quem aprovou primeiro, quem reabriu e quem reenviou.
class AvisoReabertura extends StatelessWidget {
  const AvisoReabertura(this.reabertura, {super.key});

  final ReaberturaModel reabertura;

  @override
  Widget build(BuildContext context) {
    String linha(String acao, String? autor, DateTime? data) =>
        '$acao: ${autorEData(autor, data)}';
    final r = reabertura;
    return AppNotice(
      title: 'Ficha reaberta depois de aprovada',
      message: [
        linha('Aprovada originalmente por', r.aprovadaPor, r.aprovadaEm),
        linha('Reaberta por', r.reabertaPor, r.reabertaEm),
        if (r.reenviadaEm != null)
          linha('Reenviada por', r.reenviadaPor, r.reenviadaEm),
      ].join('\n'),
    );
  }
}
