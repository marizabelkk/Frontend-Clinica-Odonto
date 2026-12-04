import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/prontuario_model.dart';
import '../../../ui/components/components.dart';
import '../../../view_models/paciente_view_model.dart';

part 'registro_clinico_dialog.dart';

String _nome(Map<String, dynamic> item) {
  final condicao = item['condicao'];
  final nome =
      item['nome'] ??
      item['agente'] ??
      (condicao is Map ? condicao['nome'] : null);
  return nome?.toString() ?? 'Informação registrada';
}

/// Condições, alergias e medicamentos do paciente, com as ações do aluno.
class BlocosClinicos extends StatelessWidget {
  const BlocosClinicos({
    required this.prontuario,
    required this.podeEditar,
    required this.aoMudar,
    this.tudo = true,
    super.key,
  });

  /// Sem "ver tudo", quantos itens aparecem. Alergia nunca fica escondida.
  static const porBloco = 2;

  final ProntuarioModel prontuario;
  final bool podeEditar, tudo;

  /// Já gravou no servidor: hora de buscar a lista nova.
  final Future<void> Function() aoMudar;

  static List<Map<String, dynamic>> ativos(
    ProntuarioModel prontuario,
    TipoClinico tipo,
  ) => [
    for (final item in prontuario.lista(tipo))
      if (item['ativo'] != false && item['ativa'] != false) item,
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final blocos = [for (final t in TipoClinico.values) _bloco(context, t)];
      if (box.maxWidth < MediaQuery.textScalerOf(context).scale(720)) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: blocos,
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [for (final bloco in blocos) Expanded(child: bloco)],
      );
    },
  );

  Widget _bloco(BuildContext context, TipoClinico tipo) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final brand = context.brand;
    final itens = ativos(prontuario, tipo);
    final alerta = tipo == TipoClinico.alergia && itens.isNotEmpty;
    final visiveis = tudo || alerta ? itens : itens.take(porBloco).toList();
    final secundario = text.bodyMedium!.copyWith(color: brand.textSecondary);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        border: Border.all(
          color: alerta ? brand.danger : theme.colorScheme.outlineVariant,
        ),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                switch (tipo) {
                  TipoClinico.condicao => Icons.monitor_heart_outlined,
                  TipoClinico.alergia =>
                    alerta ? Icons.warning_amber : Icons.warning_amber_outlined,
                  TipoClinico.medicamento => Icons.medication_outlined,
                },
                size: 20,
                color: alerta ? brand.danger : brand.textSecondary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(tipo.titulo, style: text.labelLarge)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (itens.isEmpty)
            Text(
              'Nada cadastrado aqui. Confira também as fichas.',
              style: secundario,
            ),
          for (final item in visiveis) _item(context, tipo, item),
          if (visiveis.length < itens.length)
            Text('+${itens.length - visiveis.length}', style: secundario),
          if (podeEditar)
            TextButton.icon(
              key: Key('adicionar-${tipo.name}'),
              onPressed: () => _editar(context, tipo),
              icon: const Icon(Icons.add, size: 20),
              label: Text('Adicionar ${tipo.singular}'),
            ),
        ],
      ),
    );
  }

  Widget _item(
    BuildContext context,
    TipoClinico tipo,
    Map<String, dynamic> item,
  ) {
    final text = Theme.of(context).textTheme;
    final detalhes = [
      for (final chave in ['dosagem', 'frequencia', 'reacao', 'observacao'])
        if (item[chave] case final String valor? when valor.trim().isNotEmpty)
          chave == 'reacao' ? 'Reação: $valor' : valor,
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_nome(item), style: text.bodyMedium),
                if (detalhes.isNotEmpty)
                  Text(
                    detalhes,
                    style: text.bodySmall!.copyWith(
                      color: context.brand.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (podeEditar && item['id'] is int)
            AppMoreMenu([
              AppMenuAction('Editar', () => _editar(context, tipo, item)),
              AppMenuAction(
                'Retirar',
                () => _retirar(context, tipo, item),
                destructive: true,
              ),
            ]),
        ],
      ),
    );
  }

  Future<void> _editar(
    BuildContext context,
    TipoClinico tipo, [
    Map<String, dynamic>? item,
  ]) async {
    final model = context.read<PacienteViewModel>();
    var catalogo = const <({int id, String nome})>[];
    if (tipo == TipoClinico.condicao && item == null) {
      try {
        catalogo = await model.repository.listCondicoesMedicas();
      } catch (_) {
        if (context.mounted) {
          showAppSnackBar(
            context,
            'Não foi possível carregar a lista de condições. Tente de novo.',
          );
        }
        return;
      }
      if (!context.mounted) return;
    }
    final outros = [
      for (final outro in ativos(prontuario, tipo))
        if (outro['id'] != item?['id']) _nome(outro).trim().toLowerCase(),
    ];
    final salvou = await showDialog<bool>(
      context: context,
      builder: (_) => _RegistroClinicoDialog(
        tipo: tipo,
        item: item,
        outros: outros,
        catalogo: [
          for (final c in catalogo)
            if (!outros.contains(c.nome.trim().toLowerCase())) c,
        ],
        onSalvar: (dados) => model.salvarClinico(
          prontuario.pacienteId,
          tipo,
          dados,
          id: item?['id'] as int?,
        ),
      ),
    );
    if (salvou != true) return;
    if (context.mounted) showAppSnackBar(context, 'Salvo no prontuário.');
    await aoMudar();
  }

  Future<void> _retirar(
    BuildContext context,
    TipoClinico tipo,
    Map<String, dynamic> item,
  ) async {
    final model = context.read<PacienteViewModel>();
    final confirmou = await showAppConfirm(
      context,
      title: 'Retirar ${tipo.singular}?',
      message:
          '"${_nome(item)}" sai do resumo do paciente. O registro antigo '
          'continua guardado no sistema.',
      confirmLabel: 'Retirar',
    );
    if (!confirmou) return;
    final erro = await model.retirarClinico(
      prontuario.pacienteId,
      tipo,
      item['id'] as int,
    );
    if (context.mounted) {
      showAppSnackBar(context, erro ?? 'Retirado do resumo do paciente.');
    }
    if (erro == null) await aoMudar();
  }
}
