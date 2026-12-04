part of '../dashboard_coordenacao_view.dart';

/// " neste mês", " neste semestre" ou nada.
String _noPeriodo(PeriodoPainel periodo) => switch (periodo) {
  PeriodoPainel.mes => ' neste mês',
  PeriodoPainel.semestre => ' neste semestre',
  PeriodoPainel.ano => ' neste ano',
  PeriodoPainel.tudo => '',
  PeriodoPainel.personalizado => ' no período',
};

/// Ex.: "Período: janeiro a outubro de 2026".
class _PeriodoAtual extends StatelessWidget {
  const _PeriodoAtual({required this.periodo});

  final PeriodoPainel periodo;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<DashboardCoordenacaoViewModel>();
    final agora = DateTime.now();
    final nome = switch (periodo) {
      PeriodoPainel.mes => nomeMes(agora),
      PeriodoPainel.semestre =>
        agora.month <= 6
            ? 'janeiro a junho de ${agora.year}'
            : 'julho a dezembro de ${agora.year}',
      PeriodoPainel.ano => 'ano de ${agora.year}',
      PeriodoPainel.tudo => 'todo o período',
      PeriodoPainel.personalizado =>
        model.personalizado?.rotulo ?? 'todo o período',
    };
    final cor = Theme.of(context).colorScheme.primary;
    return Row(
      spacing: AppSpacing.sm,
      children: [
        Icon(Icons.calendar_month_outlined, size: 20, color: cor),
        Expanded(
          child: Text(
            'Período: $nome',
            style: Theme.of(
              context,
            ).textTheme.titleMedium!.copyWith(color: cor),
          ),
        ),
      ],
    );
  }
}

/// Destaques do período e totais gerais da clínica.
class _Estatisticas extends StatelessWidget {
  const _Estatisticas({required this.dados});

  final DashboardCoordenacaoModel dados;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<DashboardCoordenacaoViewModel>();
    final estatisticas = dados.estatisticas;
    String? total(int? valor) => valor?.toString();
    final itens = [
      _destaque(
        'Aluno com mais fichas aprovadas',
        dados.alunoMaisAprovacoes,
        'ficha aprovada',
        'fichas aprovadas',
        vazio: 'Nenhuma ficha aprovada no período',
      ),
      _destaque(
        'Aluno com mais atendimentos',
        dados.alunoMaisAtendimentos,
        'atendimento',
        'atendimentos',
        vazio: 'Nenhum atendimento no período',
      ),
      _destaque(
        'Professor que mais aprovou',
        dados.professorMaisAprovacoes,
        'aprovação',
        'aprovações',
        vazio: 'Nenhuma aprovação no período',
      ),
      (
        titulo: 'Usuários cadastrados',
        valor:
            total(estatisticas.usuariosTotal ?? model.usuariosContados) ?? '—',
        detalhe: 'Todas as contas, em qualquer data',
      ),
      (
        titulo: 'Pacientes cadastrados',
        valor:
            total(estatisticas.pacientesTotal ?? model.pacientesContados) ??
            '—',
        detalhe: 'Em qualquer data',
      ),
      (
        titulo: 'Atendimentos no período',
        valor: '${dados.atendimentosNoPeriodo}',
        detalhe: dados.atendimentosCompletos
            ? 'De todos os alunos'
            : 'Somente alunos com conta ativa',
      ),
    ];
    final destaquesDaLista =
        estatisticas.alunoMaisAprovacoes == null ||
        estatisticas.alunoMaisAtendimentos == null ||
        estatisticas.professorMaisAprovacoes == null;
    final secundario = Theme.of(
      context,
    ).textTheme.bodySmall!.copyWith(color: context.brand.textSecondary);
    return AppCard(
      title: 'Estatísticas gerais',
      child: LayoutBuilder(
        builder: (context, box) {
          final colunas = box.maxWidth >= 880
              ? 3
              : box.maxWidth >= 520
              ? 2
              : 1;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              for (var i = 0; i < itens.length; i += colunas)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.sm,
                    children: [
                      for (var j = i; j < i + colunas; j++)
                        Expanded(
                          child: j < itens.length
                              ? _Estatistica(itens[j])
                              : const SizedBox.shrink(),
                        ),
                    ],
                  ),
                ),
              if (destaquesDaLista)
                Text(
                  'Destaques entre as contas ativas. Empates aparecem juntos.',
                  style: secundario,
                ),
            ],
          );
        },
      ),
    );
  }

  static _Item _destaque(
    String titulo,
    DestaqueModel? destaque,
    String singular,
    String plural, {
    required String vazio,
  }) => destaque == null
      ? (titulo: titulo, valor: '—', detalhe: vazio)
      : (
          titulo: titulo,
          valor: destaque.nomesTexto,
          detalhe: contagem(destaque.total, singular, plural),
        );
}

typedef _Item = ({String titulo, String valor, String detalhe});

class _Estatistica extends StatelessWidget {
  const _Estatistica(this.item);

  final _Item item;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          border: Border.all(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.xs,
          children: [
            Text(
              item.titulo,
              style: text.labelMedium!.copyWith(
                color: context.brand.textSecondary,
              ),
            ),
            Text(item.valor, style: text.titleMedium),
            Text(
              item.detalhe,
              style: text.bodySmall!.copyWith(
                color: context.brand.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
