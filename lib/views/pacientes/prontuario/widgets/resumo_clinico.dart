part of '../prontuario_view.dart';

class _ResumoClinico extends StatefulWidget {
  const _ResumoClinico({
    required this.prontuario,
    required this.podeEditar,
    required this.onAtualizar,
    required this.onMudar,
  });

  final ProntuarioModel prontuario;

  /// Só o aluno cadastra.
  final bool podeEditar;
  final VoidCallback onAtualizar;
  final Future<void> Function() onMudar;

  @override
  State<_ResumoClinico> createState() => _ResumoClinicoState();
}

class _ResumoClinicoState extends State<_ResumoClinico> {
  bool _tudo = false;
  bool _relatosAntigos = false;

  @override
  Widget build(BuildContext context) {
    final temMais = [TipoClinico.condicao, TipoClinico.medicamento].any(
      (tipo) =>
          BlocosClinicos.ativos(widget.prontuario, tipo).length >
          BlocosClinicos.porBloco,
    );
    return AppCard(
      title: 'Resumo clínico',
      trailing: FilledButton.tonal(
        onPressed: widget.onAtualizar,
        child: const Text('Atualizar'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          BlocosClinicos(
            prontuario: widget.prontuario,
            podeEditar: widget.podeEditar,
            tudo: _tudo,
            aoMudar: widget.onMudar,
          ),
          if (temMais)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() => _tudo = !_tudo),
                child: Text(_tudo ? 'Ver menos' : 'Ver tudo'),
              ),
            ),
          if (widget.prontuario.relatos.isNotEmpty) ..._relatos(),
          const AppNotice(
            title: 'Registros clínicos ativos do paciente',
            message:
                'Os detalhes de cada avaliação estão nas fichas de Semiologia.',
          ),
        ],
      ),
    );
  }

  /// Aprovado mais novo e tudo o que ainda não foi aprovado; o resto, recolhido.
  List<Widget> _relatos() {
    final todos = widget.prontuario.relatos;
    RelatoClinicoModel? aprovado;
    for (final relato in todos) {
      if (relato.aprovado) {
        aprovado = relato;
        break;
      }
    }
    final antigos = [
      for (final r in todos)
        if (r.aprovado && r != aprovado) r,
    ];
    return [
      Text(
        'Medicamentos e alergias escritos nas fichas',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      for (final r in todos)
        if (!r.aprovado || r == aprovado || _relatosAntigos) _Relato(r),
      if (antigos.isNotEmpty)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => setState(() => _relatosAntigos = !_relatosAntigos),
            child: Text(
              _relatosAntigos
                  ? 'Esconder fichas anteriores'
                  : 'Ver fichas anteriores (${antigos.length})',
            ),
          ),
        ),
    ];
  }
}

class _Relato extends StatelessWidget {
  const _Relato(this.relato);

  final RelatoClinicoModel relato;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final data = relato.data;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Text(
          [
            data == null ? 'Na ficha' : 'Na ficha de ${formatarData(data)}',
            ?relato.alunoNome,
            statusFichaLabel(relato.status),
          ].join(' · '),
          style: text.bodySmall!.copyWith(color: context.brand.textSecondary),
        ),
        Text(relato.texto, style: text.bodyMedium),
        if (!relato.aprovado) const AppIdChip('Ainda não aprovado'),
      ],
    );
  }
}
