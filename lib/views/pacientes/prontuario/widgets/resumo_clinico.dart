part of '../prontuario_view.dart';

class _ResumoClinico extends StatefulWidget {
  const _ResumoClinico({required this.prontuario, required this.onAtualizar});

  final ProntuarioModel prontuario;
  final VoidCallback onAtualizar;

  @override
  State<_ResumoClinico> createState() => _ResumoClinicoState();
}

class _ResumoClinicoState extends State<_ResumoClinico> {
  static const _porBloco = 2;
  bool _tudo = false;

  /// Nome do item; a condição médica vem dentro de `condicao`.
  static String _nome(Map<String, dynamic> item) {
    final condicao = item['condicao'];
    final nome =
        item['nome'] ??
        item['agente'] ??
        (condicao is Map ? condicao['nome'] : null);
    return nome?.toString() ?? 'Informação registrada';
  }

  static List<String> _ativos(List<Map<String, dynamic>> itens) => [
    for (final item in itens)
      if (item['ativo'] != false && item['ativa'] != false) _nome(item),
  ];

  @override
  Widget build(BuildContext context) {
    final condicoes = _ativos(widget.prontuario.condicoesMedicas);
    final alergias = _ativos(widget.prontuario.alergias);
    final medicamentos = _ativos(widget.prontuario.medicamentos);
    final temMais =
        condicoes.length > _porBloco || medicamentos.length > _porBloco;
    final blocos = [
      _bloco('Condições médicas', Icons.monitor_heart_outlined, condicoes),
      // Alergia nunca fica escondida.
      _bloco(
        'Alergias',
        Icons.warning_amber_outlined,
        alergias,
        alerta: alergias.isNotEmpty,
      ),
      _bloco('Medicamentos em uso', Icons.medication_outlined, medicamentos),
    ];
    return AppCard(
      title: 'Resumo clínico',
      trailing: FilledButton.tonal(
        onPressed: widget.onAtualizar,
        child: const Text('Atualizar'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (context.isCompact)
            for (final (i, bloco) in blocos.indexed) ...[
              if (i > 0) const SizedBox(height: AppSpacing.sm),
              bloco,
            ]
          else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, bloco) in blocos.indexed) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.md),
                    Expanded(child: bloco),
                  ],
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          AppNotice(
            title: 'Registros clínicos ativos do paciente',
            message:
                'Os detalhes de cada avaliação estão nas fichas de Semiologia.',
            action: temMais
                ? TextButton(
                    onPressed: () => setState(() => _tudo = !_tudo),
                    child: Text(_tudo ? 'Ver menos' : 'Ver tudo'),
                  )
                : null,
          ),
        ],
      ),
    );
  }

  Widget _bloco(
    String titulo,
    IconData icone,
    List<String> itens, {
    bool alerta = false,
  }) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final brand = context.brand;
    final visiveis = _tudo || alerta ? itens : itens.take(_porBloco).toList();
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
                alerta ? Icons.warning_amber : icone,
                size: 20,
                color: alerta ? brand.danger : brand.textSecondary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(titulo, style: text.labelLarge)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (itens.isEmpty)
            Text('Nenhuma informação cadastrada', style: secundario),
          for (final item in visiveis)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text(item, style: text.bodyMedium),
            ),
          if (visiveis.length < itens.length)
            Text('+${itens.length - visiveis.length}', style: secundario),
        ],
      ),
    );
  }
}
