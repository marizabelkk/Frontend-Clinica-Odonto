part of '../odontograma_view.dart';

enum _Filtro {
  destacar('Destacar esta ficha'),
  soFicha('Só esta ficha'),
  soAprovado('Só aprovado');

  const _Filtro(this.label);

  final String label;
}

/// Odontograma dentro da revisão: o que esta ficha marcou e o mapa do paciente.
class OdontogramaDaFicha extends StatelessWidget {
  const OdontogramaDaFicha({
    required this.prontuarioId,
    required this.atendimentoId,
    this.ultimaCorrecao,
    this.decisoesFalharam = false,
    super.key,
  });

  final int prontuarioId, atendimentoId;

  /// Quando um professor pediu correção ou reabriu a ficha pela última vez.
  final DateTime? ultimaCorrecao;
  final bool decisoesFalharam;

  @override
  Widget build(BuildContext context) =>
      // Modelo próprio: o prontuário aberto por cima não troca estes dados.
      ChangeNotifierProvider(
        key: ValueKey((prontuarioId, atendimentoId)),
        create: (context) => OdontogramaViewModel(
          repository: context.read<OdontogramaViewModel>().repository,
        )..load(prontuarioId: prontuarioId, atendimentoId: atendimentoId),
        child: _ConteudoDaFicha(this),
      );
}

class _ConteudoDaFicha extends StatefulWidget {
  const _ConteudoDaFicha(this.dados);

  final OdontogramaDaFicha dados;

  @override
  State<_ConteudoDaFicha> createState() => _ConteudoDaFichaState();
}

class _ConteudoDaFichaState extends State<_ConteudoDaFicha> {
  var _filtro = _Filtro.destacar;

  OdontogramaDaFicha get _dados => widget.dados;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<OdontogramaViewModel>();
    if (!model.mostra(_dados.prontuarioId)) {
      return model.errorMessage != null && !model.isLoading
          ? AppErrorState(
              title: 'Não foi possível carregar o odontograma',
              message: model.errorMessage,
              onRetry: () => model.load(
                prontuarioId: _dados.prontuarioId,
                atendimentoId: _dados.atendimentoId,
              ),
            )
          : const AppCard(child: AppListSkeleton(itemCount: 2));
    }
    final daFicha = model.doAtendimento(_dados.atendimentoId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [_lista(model, daFicha), _mapa(model, daFicha)],
    );
  }

  Widget _apoio(String texto) => Text(
    texto,
    style: Theme.of(
      context,
    ).textTheme.bodyMedium!.copyWith(color: context.brand.textSecondary),
  );

  Widget _lista(
    OdontogramaViewModel model,
    List<OdontogramaRegistroModel> daFicha,
  ) {
    final ordem = [...daFicha]
      ..sort((a, b) {
        final dente = a.numeroDente.compareTo(b.numeroDente);
        return dente != 0 ? dente : a.id.compareTo(b.id);
      });
    final novas = [
      for (final r in ordem)
        if (!r.mudaAprovada) r,
    ];
    final mudancas = [
      for (final r in ordem)
        if (r.mudaAprovada) r,
    ];
    final apagadas = [
      for (final e in model.eventosDoAtendimento(_dados.atendimentoId))
        if (e.acao == AcaoOdontograma.excluida) e,
    ];
    bool aposCorrecao(OdontogramaRegistroModel registro) =>
        switch ((registro.registradoEm, _dados.ultimaCorrecao)) {
          (final marcada?, final corte?) => marcada.isAfter(corte),
          _ => false,
        };
    final titulo = Theme.of(context).textTheme.titleSmall;
    return AppCard(
      title: 'Nesta ficha',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ordem.isEmpty && apagadas.isEmpty)
            _apoio('Esta ficha não tem marcas no odontograma.'),
          for (final (i, registro) in novas.indexed) ...[
            if (i > 0) const Divider(height: AppSpacing.xl),
            _MarcaDaFicha(
              registro: registro,
              model: model,
              aposCorrecao: aposCorrecao(registro),
            ),
          ],
          if (mudancas.isNotEmpty) ...[
            if (novas.isNotEmpty) const Divider(height: AppSpacing.xl),
            Text('Mudanças em condições aprovadas', style: titulo),
            const SizedBox(height: AppSpacing.md),
            for (final (i, registro) in mudancas.indexed) ...[
              if (i > 0) const Divider(height: AppSpacing.xl),
              _MarcaDaFicha(
                registro: registro,
                model: model,
                aposCorrecao: aposCorrecao(registro),
              ),
            ],
          ],
          if (apagadas.isNotEmpty) ...[
            if (ordem.isNotEmpty) const Divider(height: AppSpacing.xl),
            Text('Apagadas nesta ficha', style: titulo),
            const SizedBox(height: AppSpacing.md),
            for (final (i, evento) in apagadas.indexed) ...[
              if (i > 0) const SizedBox(height: AppSpacing.md),
              _EventoLinha(evento: evento, model: model),
            ],
          ],
          const SizedBox(height: AppSpacing.lg),
          if (_dados.decisoesFalharam)
            _apoio('Não foi possível saber o que é novo após a correção.'),
          if (model.historicoDisponivel == false)
            _apoio(
              'O histórico de versões ainda não está disponível no servidor: '
              'marcas editadas ou apagadas pelo aluno não aparecem como '
              'mudança.',
            ),
        ],
      ),
    );
  }

  Widget _mapa(
    OdontogramaViewModel model,
    List<OdontogramaRegistroModel> daFicha,
  ) {
    final visiveis = switch (_filtro) {
      _Filtro.destacar => model.vigentes,
      _Filtro.soFicha => [
        for (final r in model.vigentes)
          if (r.atendimentoId == _dados.atendimentoId) r,
      ],
      _Filtro.soAprovado => [
        for (final r in model.vigentes)
          if (r.situacao == SituacaoMarca.aprovada) r,
      ],
    };
    final realcados = {
      if (_filtro == _Filtro.destacar)
        for (final r in daFicha)
          if (r.tipo == TipoRegistro.marca) r.numeroDente,
    };
    final dente = model.selectedTooth;
    final doDente = [
      for (final r in model.selectedToothRegistros)
        if (visiveis.contains(r)) r,
    ];
    return AppCard(
      title: 'Mapa dos dentes',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final filtro in _Filtro.values)
                ChoiceChip(
                  label: Text(filtro.label),
                  selected: filtro == _filtro,
                  onSelected: (_) => setState(() => _filtro = filtro),
                ),
            ],
          ),
          GraficoOdontograma(
            registrosPorDente: OdontogramaViewModel.agrupar(visiveis),
            selectedTooth: dente,
            onToothTap: model.selectTooth,
            realcados: realcados,
            textoRealce: 'com marca desta ficha',
            corDe: (registro) => context.condition.of(
              registro.condicaoId,
              model.condicaoCodigo(registro.condicaoId),
            ),
          ),
          if (visiveis.isEmpty)
            _apoio('Nenhuma marca para mostrar neste filtro.')
          else
            _Legenda(
              model: model,
              registros: visiveis,
              realce: realcados.isEmpty ? null : 'marcas desta ficha',
            ),
          if (dente == null)
            _apoio('Toque em um dente para ver as condições dele.')
          else ...[
            Text(
              MapaDentes.describe(dente),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (doDente.isEmpty) _apoio('Nenhuma marca neste dente.'),
            for (final registro in doDente)
              _Registro(
                registro: registro,
                model: model,
                podeAlterar: false,
                travado: true,
                daFicha: registro.atendimentoId == _dados.atendimentoId,
              ),
          ],
        ],
      ),
    );
  }
}

class _MarcaDaFicha extends StatelessWidget {
  const _MarcaDaFicha({
    required this.registro,
    required this.model,
    required this.aposCorrecao,
  });

  final OdontogramaRegistroModel registro;
  final OdontogramaViewModel model;
  final bool aposCorrecao;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final condicao = model.condicaoNome(registro.condicaoId);
    final observacao = registro.observacao?.trim() ?? '';
    final dente =
        'Dente ${registro.numeroDente}, ${registro.face.label.toLowerCase()}';
    final original = model.estadoOriginal(registro);
    final aprovada = switch (registro.substituiId) {
      final id? => model.registro(id),
      null => null,
    };
    final remocao = registro.tipo == TipoRegistro.remocao;
    final List<Widget> detalhes;
    if (registro.mudaAprovada) {
      detalhes = [
        Text(
          remocao ? 'Remover: $dente: $condicao' : '$dente: $condicao',
          style: text.titleMedium,
        ),
        if (!remocao)
          Text(
            aprovada == null
                ? 'Altera uma condição aprovada que não está mais na lista.'
                : 'Aprovado antes: ${_descreverEstado(model, aprovada.estado)}. '
                      'Agora: '
                      '${_descreverMudanca(model, aprovada.estado, registro.estado)}.',
          ),
        Text('Motivo: ${registro.motivo ?? 'não informado'}'),
        AppIdChip(
          remocao ? 'Remove condição aprovada' : 'Altera condição aprovada',
        ),
      ];
    } else {
      final antes = {
        for (final r in model.aprovadasAntes(registro))
          model.condicaoNome(r.condicaoId).toLowerCase(),
      }.join(', ');
      detalhes = [
        Text('$dente: $condicao', style: text.titleMedium),
        if (antes.isNotEmpty)
          Text('$dente. Antes: $antes. Agora: ${condicao.toLowerCase()}.'),
        AppIdChip(aposCorrecao ? 'Nova após a correção' : 'Nova nesta ficha'),
      ];
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        ...detalhes.take(detalhes.length - 1),
        if (observacao.isNotEmpty && !remocao) Text('Observação: $observacao'),
        if (original != null)
          Text(
            'Editada nesta ficha: '
            '${_descreverMudanca(model, original, registro.estado)}',
          ),
        if (original != null && model.eventosDe(registro.id).length > 1)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _mostrarVersoes(context, model, registro),
              icon: const Icon(Icons.history, size: 18),
              label: const Text('Ver versões'),
            ),
          ),
        detalhes.last,
      ],
    );
  }
}
