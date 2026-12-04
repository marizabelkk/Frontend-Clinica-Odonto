part of '../dashboard_coordenacao_view.dart';

/// " neste mês", " neste semestre" ou nada.
String _noPeriodo(PeriodoPainel periodo) => switch (periodo) {
  PeriodoPainel.mes => ' neste mês',
  PeriodoPainel.semestre => ' neste semestre',
  PeriodoPainel.ano => ' neste ano',
  PeriodoPainel.tudo => '',
};

class _AlunoCard extends StatelessWidget {
  const _AlunoCard({required this.aluno, required this.periodo});

  final DesempenhoAlunoModel aluno;
  final PeriodoPainel periodo;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final fichas = aluno.fichas;
    final ultimo = aluno.ultimoAtendimentoEm;
    final atendimentos = contagem(
      aluno.atendimentosTotal,
      'atendimento',
      'atendimentos',
    );
    return _PessoaCard(
      nome: aluno.nome,
      identificacao: 'Matrícula ${aluno.matricula ?? 'não informada'}',
      chip: aluno.semAtividade
          ? const AppIdChip('Sem atividade')
          : fichas.correcaoSolicitada > 0
          ? AppStatusChip(
              FichaStatus.correcao,
              label: '${fichas.correcaoSolicitada} em correção',
            )
          : fichas.aguardandoAprovacao > 0
          ? AppStatusChip(
              FichaStatus.aguardando,
              label: '${fichas.aguardandoAprovacao} aguardando',
            )
          : null,
      rodape: aluno.atendimentosTotal == 0
          ? 'Nenhum atendimento iniciado${_noPeriodo(periodo)}.'
          : [
              '$atendimentos · ${aluno.atendimentosEmAndamento} em andamento',
              if (ultimo != null) 'Último: ${formatarDataHora(ultimo)}',
            ].join('\n'),
      children: aluno.semAtividade
          ? const []
          : [
              Text(
                contagem(fichas.total, 'ficha', 'fichas'),
                style: text.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              BarraFichas(fichas),
              const SizedBox(height: AppSpacing.md),
              Row(
                spacing: AppSpacing.sm,
                children: [
                  for (final item in fichasPorStatus(fichas))
                    Expanded(
                      child: NumeroComNome(
                        item.total,
                        item.nomeCurto,
                        status: item.status,
                      ),
                    ),
                ],
              ),
            ],
    );
  }
}

class _ProfessorCard extends StatelessWidget {
  const _ProfessorCard({required this.professor, required this.periodo});

  final DesempenhoProfessorModel professor;
  final PeriodoPainel periodo;

  @override
  Widget build(BuildContext context) {
    final ultima = professor.ultimaAvaliacaoEm;
    final semAtividade = professor.avaliacoesTotal == 0;
    return _PessoaCard(
      nome: professor.nome,
      identificacao: 'Professor(a)',
      chip: semAtividade ? const AppIdChip('Sem atividade') : null,
      rodape: semAtividade
          ? 'Nenhuma ficha avaliada${_noPeriodo(periodo)}.'
          : ultima == null
          ? null
          : 'Última avaliação: ${formatarDataHora(ultima)}',
      children: semAtividade
          ? const []
          : [
              Row(
                spacing: AppSpacing.sm,
                children: [
                  for (final (valor, nome, status) in [
                    (professor.avaliacoesTotal, 'Avaliações', null),
                    (
                      professor.fichasAprovadas,
                      'Aprovadas',
                      FichaStatus.aprovada,
                    ),
                    (
                      professor.correcoesSolicitadas,
                      'Correções',
                      FichaStatus.correcao,
                    ),
                  ])
                    Expanded(child: NumeroComNome(valor, nome, status: status)),
                ],
              ),
            ],
    );
  }
}

class _PessoaCard extends StatelessWidget {
  const _PessoaCard({
    required this.nome,
    required this.identificacao,
    required this.children,
    this.chip,
    this.rodape,
  });

  final String nome, identificacao;
  final Widget? chip;
  final String? rodape;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final secundario = text.bodySmall!.copyWith(
      color: context.brand.textSecondary,
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppAvatar(nome),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nome,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium,
                    ),
                    Text(identificacao, style: secundario),
                    if (chip != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      chip!,
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (children.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            ...children,
          ],
          if (rodape != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(rodape!, style: secundario),
          ],
        ],
      ),
    );
  }
}
