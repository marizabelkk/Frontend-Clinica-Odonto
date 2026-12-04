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
                        info.rg,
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
                nomeAlunoComSituacao(info.alunoNome, info.alunoAtivo),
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
        child: AppSectionMenu(
          sections: () => [
            for (final secao in secoes)
              (title: secao.title, filled: secao.filled),
          ],
          onSelected: onIrPara,
        ),
      ),
      const SizedBox(height: AppSpacing.sm),
      for (final (i, secao) in secoes.indexed)
        Padding(
          key: keys[i],
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: AppSectionCard(
            number: i + 1,
            title: secao.title,
            open: !fechadas.contains(i),
            onToggle: () => onAlternar(i),
            child: _CamposSecao(secao),
          ),
        ),
    ],
  );
}

class _CamposSecao extends StatelessWidget {
  const _CamposSecao(this.secao);

  final _Secao secao;

  @override
  Widget build(BuildContext context) {
    final campos = secao.preenchidos;
    if (campos.isEmpty) {
      return Text(
        'Nenhuma informação cadastrada',
        style: Theme.of(
          context,
        ).textTheme.bodyMedium!.copyWith(color: context.brand.textSecondary),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        for (final campo in campos)
          _Campo(rotulo: campo.key, valor: campo.value),
      ],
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
