part of '../inicio_administrador_view.dart';

const _meses = [
  'janeiro',
  'fevereiro',
  'março',
  'abril',
  'maio',
  'junho',
  'julho',
  'agosto',
  'setembro',
  'outubro',
  'novembro',
  'dezembro',
];

/// Números do período escolhido, somados de todas as contas ativas.
class _ResumoClinica extends StatelessWidget {
  const _ResumoClinica({
    required this.periodo,
    required this.onPeriodo,
    required this.onTentarNovamente,
  });

  final PeriodoPainel periodo;
  final ValueChanged<PeriodoPainel> onPeriodo;

  final VoidCallback onTentarNovamente;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<DashboardCoordenacaoViewModel>();
    final dados = model.dashboard(periodo);
    final erro = model.erro(periodo);
    return AppCard(
      title: 'Resumo da clínica',
      actionLabel: 'Ver painel',
      onAction: () => AppShellScope.of(context).select(AppDestination.painel),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          if (model.filtroDisponivel)
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final opcao in PeriodoPainel.doResumo)
                  ChoiceChip(
                    label: Text(_nome(opcao)),
                    selected: periodo == opcao,
                    onSelected: (_) => onPeriodo(opcao),
                  ),
              ],
            ),
          _destaque(context, model.efetivo(periodo), dados?.desde),
          if (erro != null)
            AppErrorState(title: erro, onRetry: onTentarNovamente)
          else if (dados == null)
            const AppSkeleton(height: 160)
          else
            _numeros(context, dados),
        ],
      ),
    );
  }

  static String _nome(PeriodoPainel periodo) => switch (periodo) {
    PeriodoPainel.mes => 'Mensal',
    PeriodoPainel.ano => 'Anual',
    PeriodoPainel.tudo => 'Todos os anos',
    PeriodoPainel.semestre || PeriodoPainel.personalizado => periodo.label,
  };

  /// Período dos números na tela; enquanto carregam, o do pedido.
  Widget _destaque(
    BuildContext context,
    PeriodoPainel periodo,
    DateTime? confirmado,
  ) {
    final data = confirmado ?? DateTime.now();
    final nome = switch (periodo) {
      PeriodoPainel.mes => '${_meses[data.month - 1]} de ${data.year}',
      PeriodoPainel.ano => 'ano de ${data.year}',
      PeriodoPainel.tudo => 'todos os anos',
      PeriodoPainel.semestre => periodo.label,
      PeriodoPainel.personalizado =>
        context.read<DashboardCoordenacaoViewModel>().personalizado?.rotulo ??
            periodo.label,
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

  Widget _numeros(BuildContext context, DashboardCoordenacaoModel dados) =>
      LayoutBuilder(
        builder: (context, box) {
          final total = _total(context, dados);
          final status = _status(context, dados.fichas, box.maxWidth);
          if (box.maxWidth < 880) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.lg,
              children: [total, status, _pessoas(dados)],
            );
          }
          return Row(
            spacing: AppSpacing.xl,
            children: [
              Expanded(flex: 2, child: total),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.lg,
                  children: [status, _pessoas(dados)],
                ),
              ),
            ],
          );
        },
      );

  Widget _total(BuildContext context, DashboardCoordenacaoModel dados) {
    final text = Theme.of(context).textTheme;
    final secundario = text.bodySmall!.copyWith(
      color: context.brand.textSecondary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${contagem(dados.fichas.total, 'ficha', 'fichas')} no período',
          style: text.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.md),
        BarraFichas(dados.fichas),
        const SizedBox(height: AppSpacing.sm),
        Text('Somente contas ativas', style: secundario),
      ],
    );
  }

  Widget _status(
    BuildContext context,
    FichasPorStatusModel fichas,
    double largura,
  ) {
    final itens = fichasPorStatus(fichas);
    final colunas = largura < 560 ? 2 : 4;
    return Column(
      spacing: AppSpacing.sm,
      children: [
        for (var i = 0; i < itens.length; i += colunas)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [
                for (final item in itens.sublist(i, i + colunas))
                  Expanded(child: _caixa(context, item)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _caixa(BuildContext context, FichasDoStatus item) {
    final text = Theme.of(context).textTheme;
    final estilo = context.status.of(item.status);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: estilo.bg,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${item.total}',
              style: text.titleLarge!.copyWith(color: estilo.fg),
            ),
            Text(item.nome, style: text.bodySmall!.copyWith(color: estilo.fg)),
          ],
        ),
      ),
    );
  }

  Widget _pessoas(DashboardCoordenacaoModel dados) => Row(
    spacing: AppSpacing.sm,
    children: [
      for (final (valor, nome) in [
        (dados.atendimentosTotal, 'Atendimentos'),
        (dados.alunos.length, 'Alunos ativos'),
        (dados.avaliacoesTotal, 'Avaliações'),
      ])
        Expanded(child: NumeroComNome(valor, nome)),
    ],
  );
}
