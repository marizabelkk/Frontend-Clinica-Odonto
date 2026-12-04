import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/api_date.dart';
import '../../../core/utils/historico_ficha.dart';
import '../../../ui/components/components.dart';
import '../../../view_models/semiologia_view_model.dart';

/// Envios e decisões da ficha, carregados quando a pessoa pede.
class CartaoHistoricoFicha extends StatefulWidget {
  const CartaoHistoricoFicha({required this.fichaId, super.key});

  final int fichaId;

  @override
  State<CartaoHistoricoFicha> createState() => _CartaoHistoricoFichaState();
}

class _CartaoHistoricoFichaState extends State<CartaoHistoricoFicha> {
  Future<List<ItemHistorico>?>? _carga;

  void _carregar() => setState(() {
    _carga = context.read<SemiologiaViewModel>().loadHistorico(widget.fichaId);
  });

  @override
  Widget build(BuildContext context) => AppCard(
    title: 'Histórico da ficha',
    child: _carga == null
        ? Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonal(
              onPressed: _carregar,
              child: const Text('Ver histórico'),
            ),
          )
        : FutureBuilder(
            future: _carga,
            builder: (context, carga) {
              if (carga.connectionState != ConnectionState.done) {
                return const AppListSkeleton(itemCount: 2);
              }
              final itens = carga.data;
              if (itens == null) {
                return AppErrorState(
                  title: 'Não foi possível carregar o histórico',
                  onRetry: _carregar,
                );
              }
              if (itens.isEmpty) {
                return const Text('Nenhuma movimentação registrada.');
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.lg,
                children: [
                  for (final item in itens)
                    AppHistoryItem(
                      title: item.titulo,
                      meta: autorEData(item.autor, item.data),
                      comment: item.observacao,
                    ),
                ],
              );
            },
          ),
  );
}
