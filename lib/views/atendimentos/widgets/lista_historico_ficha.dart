import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/aluno_inativo.dart';
import '../../../core/utils/api_date.dart';
import '../../../core/utils/historico_ficha.dart';
import '../../../ui/components/components.dart';

/// Passos da ficha, numerados do mais antigo ao mais novo.
class ListaHistoricoFicha extends StatelessWidget {
  const ListaHistoricoFicha(this.itens, {this.completo = true, super.key});

  final List<ItemHistorico> itens;

  /// Falso quando só há as decisões: o último passo pode não ser o atual.
  final bool completo;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.lg,
    children: [
      Text(
        'Do mais antigo ao mais recente',
        style: Theme.of(
          context,
        ).textTheme.bodySmall!.copyWith(color: context.brand.textSecondary),
      ),
      for (final (i, item) in itens.indexed)
        AppHistoryItem(
          title: '${i + 1}. ${item.titulo}',
          tag: completo && i == itens.length - 1 ? 'Situação atual' : null,
          meta: autorEData(item.autor, item.data),
          comment: item.observacao,
          badge: item.autorInativo ? rotuloAlunoInativo : null,
        ),
    ],
  );
}
