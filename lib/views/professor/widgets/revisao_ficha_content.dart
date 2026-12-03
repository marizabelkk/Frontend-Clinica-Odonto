part of '../revisar_fichas_view.dart';

class _CartaoPaciente extends StatelessWidget {
  const _CartaoPaciente({
    required this.info,
    required this.status,
    required this.onProntuario,
  });

  final _Info info;
  final String status;
  final VoidCallback onProntuario;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final secundario = text.bodySmall!.copyWith(
      color: context.brand.textSecondary,
    );
    Widget dado(String rotulo, String valor, [String extra = '']) =>
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 130),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(rotulo, style: secundario),
              const SizedBox(height: AppSpacing.xs),
              Text(valor, style: text.labelLarge),
              if (extra.isNotEmpty) Text(extra, style: secundario),
            ],
          ),
        );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppAvatar(
                info.nome,
                size: context.isCompact
                    ? AppAvatarSize.medium
                    : AppAvatarSize.large,
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(info.nome, style: text.titleLarge),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      [
                        info.cpf,
                        info.nascimentoEIdade,
                        info.sexo,
                      ].where((e) => e.isNotEmpty).join(' · '),
                      style: secundario,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _StatusFicha(status),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.xxl,
            runSpacing: AppSpacing.lg,
            children: [
              dado('Tipo de ficha', info.tipo, info.subtipo),
              dado(
                'Aluno responsável',
                info.alunoNome,
                info.alunoMatricula.isEmpty
                    ? ''
                    : 'Matrícula: ${info.alunoMatricula}',
              ),
              dado('Enviada em', info.enviadaEm),
              dado('Código do atendimento', info.atendimento),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonal(
              onPressed: onProntuario,
              child: const Text('Ver prontuário completo'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusFicha extends StatelessWidget {
  const _StatusFicha(this.status);

  final String status;

  @override
  Widget build(BuildContext context) => switch (status) {
    'AGUARDANDO_APROVACAO' => const AppStatusChip(FichaStatus.aguardando),
    'CORRECAO_SOLICITADA' => const AppStatusChip(FichaStatus.correcao),
    'APROVADA' => const AppStatusChip(FichaStatus.aprovada),
    _ => AppIdChip(statusFichaLabel(status)),
  };
}

class _SecoesFicha extends StatelessWidget {
  const _SecoesFicha({
    required this.secoes,
    required this.keys,
    required this.fechadas,
    required this.onAlternar,
    required this.onIrPara,
  });

  final List<_Secao> secoes;
  final List<GlobalKey> keys;
  final Set<int> fechadas;
  final ValueChanged<int> onAlternar, onIrPara;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Align(
        alignment: Alignment.centerRight,
        child: _MenuSecoes(secoes: secoes, onEscolher: onIrPara),
      ),
      const SizedBox(height: AppSpacing.sm),
      for (final (i, secao) in secoes.indexed)
        Padding(
          key: keys[i],
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: _SecaoCard(
            numero: i + 1,
            secao: secao,
            aberta: !fechadas.contains(i),
            onAlternar: () => onAlternar(i),
          ),
        ),
    ],
  );
}

class _MenuSecoes extends StatelessWidget {
  const _MenuSecoes({required this.secoes, required this.onEscolher});

  final List<_Secao> secoes;
  final ValueChanged<int> onEscolher;

  @override
  Widget build(BuildContext context) {
    final cor = context.brand.royal;
    return PopupMenuButton<int>(
      tooltip: 'Ir para seção',
      onSelected: onEscolher,
      itemBuilder: (context) => [
        for (final (i, secao) in secoes.indexed)
          PopupMenuItem(
            value: i,
            child: Row(
              children: [
                Icon(
                  secao.filled
                      ? Icons.check_circle_outline
                      : Icons.radio_button_unchecked,
                  size: 20,
                  color: context.brand.textSecondary,
                  semanticLabel: secao.filled ? 'Preenchida' : 'Vazia',
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: Text('${i + 1}. ${secao.title}')),
              ],
            ),
          ),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                'Ir para seção',
                style: Theme.of(
                  context,
                ).textTheme.labelLarge!.copyWith(color: cor),
              ),
            ),
            Icon(Icons.expand_more, size: 20, color: cor),
          ],
        ),
      ),
    );
  }
}

class _SecaoCard extends StatelessWidget {
  const _SecaoCard({
    required this.numero,
    required this.secao,
    required this.aberta,
    required this.onAlternar,
  });

  final int numero;
  final _Secao secao;
  final bool aberta;
  final VoidCallback onAlternar;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final inset = context.isExpanded ? 20.0 : AppSpacing.lg;
    final campos = secao.preenchidos;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: aberta,
            child: InkWell(
              onTap: onAlternar,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: inset,
                  vertical: AppSpacing.lg,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$numero. ${secao.title}',
                        style: text.titleLarge,
                      ),
                    ),
                    Icon(
                      aberta ? Icons.expand_less : Icons.expand_more,
                      color: context.brand.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (aberta) ...[
            const Divider(),
            Padding(
              padding: EdgeInsets.all(inset),
              child: campos.isEmpty
                  ? Text(
                      'Nenhuma informação cadastrada',
                      style: text.bodyMedium!.copyWith(
                        color: context.brand.textSecondary,
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.lg,
                      children: [
                        for (final campo in campos)
                          _Campo(rotulo: campo.key, valor: campo.value),
                      ],
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Campo extends StatelessWidget {
  const _Campo({required this.rotulo, required this.valor});

  final String rotulo;
  final Object? valor;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final v = valor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rotulo,
          style: text.labelMedium!.copyWith(color: context.brand.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (v is Map)
          for (final e in v.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text(
                '${_humanize(e.key.toString())}: ${_resposta(e.value)}',
                style: text.bodyLarge,
              ),
            )
        else
          SelectableText(_resposta(v), style: text.bodyLarge),
      ],
    );
  }

  static String _resposta(Object? valor) => switch (valor) {
    null => 'Não informado',
    true => 'Sim',
    false => 'Não',
    final List<Object?> itens => itens.join(', '),
    _ => valor.toString().trim(),
  };
}
