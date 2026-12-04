import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/api_date.dart';
import '../../models/dashboard_coordenacao_model.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_headers.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../ui/shell/botao_alternar_tema.dart';
import '../../view_models/dashboard_coordenacao_view_model.dart';
import 'widgets/escolher_periodo_dialog.dart';
import 'widgets/fichas_por_status.dart';

part 'widgets/dashboard_coordenacao_widgets.dart';

/// Painel da Coordenação: atuação de cada Aluno e de cada Professor.
class DashboardCoordenacaoView extends StatefulWidget {
  const DashboardCoordenacaoView({super.key});

  @override
  State<DashboardCoordenacaoView> createState() =>
      _DashboardCoordenacaoViewState();
}

class _DashboardCoordenacaoViewState extends State<DashboardCoordenacaoView>
    with AppTabAware, SingleTickerProviderStateMixin {
  late final _abas = TabController(length: 2, vsync: this);
  PeriodoPainel _periodo = PeriodoPainel.mes;

  @override
  void initState() {
    super.initState();
    _abas.addListener(_aoTrocarAba);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _carregar();
    });
  }

  @override
  void dispose() {
    _abas.dispose();
    super.dispose();
  }

  void _aoTrocarAba() => setState(() {});

  // Usuários podem ter sido criados, inativados ou excluídos.
  @override
  void onTabResumed() => _carregar();

  Future<void> _carregar() =>
      context.read<DashboardCoordenacaoViewModel>().load(_periodo);

  Future<void> _escolher(PeriodoPainel periodo) async {
    if (periodo != PeriodoPainel.personalizado) {
      setState(() => _periodo = periodo);
      await _carregar();
      return;
    }
    final model = context.read<DashboardCoordenacaoViewModel>();
    final intervalo = await escolherPeriodo(
      context,
      atual: model.personalizado,
    );
    // Desistiu: continua no período que estava.
    if (intervalo == null || !mounted) return;
    setState(() => _periodo = periodo);
    await model.escolherPersonalizado(intervalo);
  }

  @override
  Widget build(BuildContext context) {
    final expanded = context.isExpanded;
    IconButton atualizar({Color? color}) => IconButton(
      tooltip: 'Atualizar',
      onPressed: _carregar,
      color: color,
      icon: const Icon(Icons.refresh),
    );
    return Scaffold(
      appBar: expanded
          ? AppTopBar(
              title: 'Painel',
              themeButton: Row(
                mainAxisSize: MainAxisSize.min,
                children: [atualizar(), const BotaoAlternarTema()],
              ),
            )
          : PageHeader(
              title: 'Painel',
              actions: [
                atualizar(color: Colors.white),
                if (!context.isCompact)
                  const BotaoAlternarTema(color: Colors.white),
              ],
            ),
      body: RefreshIndicator(
        onRefresh: _carregar,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: AppPageBody(child: _conteudo()),
        ),
      ),
    );
  }

  Widget _conteudo() {
    final model = context.watch<DashboardCoordenacaoViewModel>();
    final dados = model.dashboard(_periodo);
    final erro = model.erro(_periodo);
    String aba(String nome, int? total) =>
        total == null ? nome : '$nome · $total';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (model.filtroDisponivel)
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final periodo in PeriodoPainel.doPainel)
                ChoiceChip(
                  avatar: periodo == PeriodoPainel.personalizado
                      ? const Icon(Icons.date_range_outlined, size: 18)
                      : null,
                  label: Text(periodo.label),
                  selected: _periodo == periodo,
                  // O personalizado reabre a escolha mesmo já selecionado.
                  onSelected: (_) => _escolher(periodo),
                ),
            ],
          ),
        const SizedBox(height: AppSpacing.md),
        _PeriodoAtual(periodo: model.efetivo(_periodo)),
        if (_semDataFinal(model)) ...[
          const SizedBox(height: AppSpacing.md),
          AppNotice(
            title: 'Data final ainda não aplicada',
            message:
                'O servidor ainda não filtra pela data final. Os números '
                'vão de ${formatarData(model.personalizado!.inicio)} até hoje.',
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (dados != null) ...[
          _Estatisticas(dados: dados),
          const SizedBox(height: AppSpacing.xl),
        ],
        AppTabBar(
          controller: _abas,
          tabs: [
            AppTab(aba('Alunos', dados?.alunos.length)),
            AppTab(aba('Professores', dados?.professores.length)),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        if (erro != null)
          AppErrorState(title: erro, onRetry: _carregar)
        else if (dados == null)
          const AppListSkeleton()
        else
          Column(
            key: const Key('painel-lista'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _lista(dados, model.efetivo(_periodo)),
          ),
      ],
    );
  }

  /// Período personalizado que termina antes de hoje, sem a data final
  /// confirmada pelo servidor.
  bool _semDataFinal(DashboardCoordenacaoViewModel model) =>
      model.efetivo(_periodo) == PeriodoPainel.personalizado &&
      !model.fimDisponivel &&
      model.intervalo(PeriodoPainel.personalizado, DateTime.now()).$2 != null;

  List<Widget> _lista(DashboardCoordenacaoModel dados, PeriodoPainel periodo) {
    final alunos = _abas.index == 0;
    final cards = alunos
        ? [
            for (final aluno in dados.alunosOrdenados)
              _AlunoCard(aluno: aluno, periodo: periodo),
          ]
        : [
            for (final professor in dados.professoresOrdenados)
              _ProfessorCard(professor: professor, periodo: periodo),
          ];
    if (cards.isEmpty) {
      return [
        AppEmptyState(
          icon: Icons.group_outlined,
          title: alunos
              ? 'Nenhum aluno ativo no momento.'
              : 'Nenhum professor ativo no momento.',
        ),
      ];
    }
    final ordem = alunos
        ? 'Quem tem mais correções aparece primeiro.'
        : 'Quem avaliou mais fichas aparece primeiro.';
    final text = Theme.of(context).textTheme;
    final secundario = text.bodySmall!.copyWith(
      color: context.brand.textSecondary,
    );
    final colunas = context.isExpanded ? 2 : 1;
    return [
      Text('$ordem Somente contas ativas.', style: secundario),
      if (alunos) ...[
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: [
            for (final item in fichasPorStatus(const FichasPorStatusModel()))
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.xs,
                children: [
                  Icon(
                    Icons.circle,
                    size: 12,
                    color: context.status.of(item.status).fg,
                  ),
                  Text(item.nome, style: secundario),
                ],
              ),
          ],
        ),
      ],
      const SizedBox(height: AppSpacing.md),
      for (var i = 0; i < cards.length; i += colunas) ...[
        if (i > 0) const SizedBox(height: AppSpacing.lg),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              for (var j = i; j < i + colunas; j++)
                Expanded(
                  child: j < cards.length ? cards[j] : const SizedBox.shrink(),
                ),
            ],
          ),
        ),
      ],
    ];
  }
}
