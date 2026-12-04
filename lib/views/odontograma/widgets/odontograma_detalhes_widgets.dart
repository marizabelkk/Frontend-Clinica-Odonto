part of '../odontograma_view.dart';

class _Legenda extends StatelessWidget {
  const _Legenda({required this.model, required this.registros, this.realce});

  final OdontogramaViewModel model;
  final List<OdontogramaRegistroModel> registros;

  /// O que quer dizer um dente realçado; null se não há nenhum.
  final String? realce;

  @override
  Widget build(BuildContext context) {
    final ids = {for (final r in registros) r.condicaoId}.toList()..sort();
    return Wrap(
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.sm,
      children: [
        for (final id in ids)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.sm,
            children: [
              _Cor(context.condition.of(id, model.condicaoCodigo(id))),
              Flexible(child: Text(model.condicaoNome(id))),
            ],
          ),
        if (realce case final texto?)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.sm,
            children: [
              const Icon(Icons.star, size: 16),
              Flexible(child: Text('Estrela e contorno tracejado: $texto')),
            ],
          ),
      ],
    );
  }
}

class _Cor extends StatelessWidget {
  const _Cor(this.cor);

  final Color cor;

  @override
  Widget build(BuildContext context) => Container(
    width: 12,
    height: 12,
    decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
  );
}

/// Dente escolhido: lista de condições e ações.
class _PainelDente extends StatelessWidget {
  const _PainelDente({
    required this.model,
    required this.atendimentoId,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final OdontogramaViewModel model;

  /// Nulo: só consulta.
  final int? atendimentoId;
  final VoidCallback onAdd;
  final ValueChanged<OdontogramaRegistroModel> onEdit, onDelete;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final secundario = text.bodyMedium!.copyWith(
      color: context.brand.textSecondary,
    );
    final dente = model.selectedTooth;
    final registros = model.selectedToothRegistros;
    final porDente = model.registrosPorDente;
    final comCondicao = porDente.keys.toList()..sort();
    final travado = model.isSaving || model.isLoading;

    return AppCard(
      title: dente == null ? 'Condições do dente' : MapaDentes.describe(dente),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Dente (numeração FDI)', style: text.labelMedium),
          const SizedBox(height: 6),
          DropdownButtonFormField<int>(
            key: ValueKey(dente),
            initialValue: dente,
            isExpanded: true,
            hint: const Text('Escolha um dente'),
            items: [
              for (final numero in MapaDentes.dentes)
                DropdownMenuItem(
                  value: numero,
                  child: Text(MapaDentes.describe(numero)),
                ),
            ],
            onChanged: model.selectTooth,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (dente == null)
            Text(
              'Toque em um dente do mapa ou escolha na lista acima.',
              style: secundario,
            )
          else if (registros.isEmpty)
            Text('Nenhuma condição registrada neste dente.', style: secundario)
          else
            for (final (g, grupo) in [
              // Só o que foi marcado neste atendimento pode mudar.
              (
                titulo: 'Suas marcas, pode editar',
                minhas: true,
                itens: [
                  for (final r in registros)
                    if (r.atendimentoId == atendimentoId) r,
                ],
              ),
              (
                titulo: 'De outros atendimentos, só leitura',
                minhas: false,
                itens: [
                  for (final r in registros)
                    if (r.atendimentoId != atendimentoId) r,
                ],
              ),
            ].where((grupo) => grupo.itens.isNotEmpty).indexed) ...[
              if (g > 0) const Divider(height: AppSpacing.xl),
              if (atendimentoId != null) ...[
                Text(grupo.titulo, style: text.labelMedium),
                const SizedBox(height: AppSpacing.sm),
              ],
              for (final (i, registro) in grupo.itens.indexed) ...[
                if (i > 0) const Divider(height: AppSpacing.xl),
                _Registro(
                  registro: registro,
                  model: model,
                  podeAlterar: grupo.minhas,
                  travado: travado || model.listaDesatualizada,
                  onEdit: () => onEdit(registro),
                  onDelete: () => onDelete(registro),
                ),
              ],
            ],
          if (dente != null && atendimentoId != null) ...[
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              key: const Key('odontograma-add'),
              onPressed: travado ? null : onAdd,
              icon: const Icon(Icons.add, size: 20),
              label: const Text('Adicionar condição'),
            ),
          ],
          if (comCondicao.isNotEmpty) ...[
            const Divider(height: AppSpacing.xxl),
            Text('Dentes com condições registradas', style: text.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (final numero in comCondicao)
                  ActionChip(
                    label: Text('$numero (${porDente[numero]!.length})'),
                    onPressed: () => model.selectTooth(numero),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Registro extends StatelessWidget {
  const _Registro({
    required this.registro,
    required this.model,
    required this.podeAlterar,
    required this.travado,
    this.onEdit,
    this.onDelete,
    this.daFicha = false,
  });

  final OdontogramaRegistroModel registro;
  final OdontogramaViewModel model;
  final bool podeAlterar, travado;
  final VoidCallback? onEdit, onDelete;

  /// Marca da ficha que está sendo revisada.
  final bool daFicha;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final secundario = text.bodySmall!.copyWith(
      color: context.brand.textSecondary,
    );
    final id = registro.condicaoId;
    final observacao = registro.observacao?.trim() ?? '';
    final data = registro.registradoEm;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xs),
          child: _Cor(context.condition.of(id, model.condicaoCodigo(id))),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              Text(model.condicaoNome(id), style: text.titleMedium),
              Text('Face: ${registro.face.label}', style: text.bodyMedium),
              if (observacao.isNotEmpty)
                Text(observacao, style: text.bodyMedium),
              if (data != null) Text(formatarDataHora(data), style: secundario),
              Text(
                [
                  'Atendimento ${registro.atendimentoId}',
                  if (daFicha) 'Desta ficha' else ?registro.situacao?.label,
                ].join(' · '),
                style: secundario,
              ),
            ],
          ),
        ),
        if (podeAlterar) ...[
          IconButton(
            tooltip: 'Editar condição',
            onPressed: travado ? null : onEdit,
            icon: const Icon(Icons.edit_outlined, size: 20),
          ),
          IconButton(
            tooltip: 'Excluir condição',
            color: Theme.of(context).colorScheme.error,
            onPressed: travado ? null : onDelete,
            icon: const Icon(Icons.delete_outline, size: 20),
          ),
        ],
      ],
    );
  }
}
