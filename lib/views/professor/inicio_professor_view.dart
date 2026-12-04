import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/api_date.dart';
import '../../models/professor_ficha_model.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_destinations.dart';
import '../../ui/shell/app_headers.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../ui/shell/botao_alternar_tema.dart';
import '../../view_models/autenticacao_view_model.dart';
import '../../view_models/professor_view_model.dart';
import 'abrir_ficha.dart';

class InicioProfessorView extends StatefulWidget {
  const InicioProfessorView({
    required this.onAbrirRevisoes,
    required this.onBuscar,
    this.responsavelTecnica = false,
    super.key,
  });

  /// O mesmo início, com os atalhos de gestão da Responsável Técnica.
  final bool responsavelTecnica;

  /// Abre Pacientes com a busca pronta para digitar.
  final VoidCallback onBuscar;

  /// Abre a tela Revisões na aba do status.
  final ValueChanged<FichaStatus> onAbrirRevisoes;

  @override
  State<InicioProfessorView> createState() => _InicioProfessorViewState();
}

class _InicioProfessorViewState extends State<InicioProfessorView>
    with AppTabAware {
  static const _subtitulo = 'Acompanhe as atividades da clínica-escola';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _recarregar();
    });
  }

  @override
  void onTabResumed() => _recarregar();

  Future<void> _recarregar() =>
      context.read<ProfessorViewModel>().loadDashboard();

  void _abrirPacientes() =>
      AppShellScope.of(context).select(AppDestination.pacientes);

  @override
  Widget build(BuildContext context) {
    final nome =
        context.watch<AutenticacaoViewModel>().usuario?.nome ?? 'Professor(a)';
    final primeiroNome = nome.split(' ').first;
    final expanded = context.isExpanded, compact = context.isCompact;
    return Scaffold(
      appBar: expanded
          ? AppTopBar(
              title: 'Olá, $primeiroNome!',
              search: AppSearchField(readOnly: true, onTap: widget.onBuscar),
              themeButton: const BotaoAlternarTema(),
            )
          : compact
          ? null
          : PageHeader(
              title: 'Olá, $primeiroNome!',
              subtitle: _subtitulo,
              actions: const [BotaoAlternarTema(color: Colors.white)],
            ),
      body: RefreshIndicator(
        onRefresh: _recarregar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            if (compact)
              HeroHeader(
                firstName: primeiroNome,
                profileLine: widget.responsavelTecnica
                    ? 'Responsável Técnica · Clínica-escola'
                    : 'Professor(a) · Clínica-escola',
              ),
            AppPageBody(child: _conteudo(context.watch<ProfessorViewModel>())),
          ],
        ),
      ),
    );
  }

  Widget _conteudo(ProfessorViewModel model) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (context.isExpanded) ...[
          Text(
            _subtitulo,
            style: text.bodyMedium!.copyWith(
              color: context.brand.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        _numeros(model),
        const SizedBox(height: AppSpacing.xl),
        if (model.overviewError case final erro?) ...[
          AppErrorState(title: erro, onRetry: _recarregar),
          const SizedBox(height: AppSpacing.xl),
        ],
        LayoutBuilder(
          builder: (context, box) {
            final pendentes = _pendentes(model);
            final lateral = _lateral(model);
            if (box.maxWidth < 900) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.xl,
                children: [pendentes, lateral],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.lg,
              children: [
                Expanded(flex: 7, child: pendentes),
                Expanded(flex: 4, child: lateral),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.xl),
        const AppNotice(
          title: 'Informações clínicas confidenciais',
          message:
              'Acesse apenas prontuários sob sua responsabilidade acadêmica.',
        ),
      ],
    );
  }

  Widget _numeros(ProfessorViewModel model) {
    final agora = DateTime.now();
    final semPendentes =
        model.pending.isEmpty &&
        (model.isLoading || model.errorMessage != null);
    final noMes = model.approved?.where(
      (f) => DateUtils.isSameMonth(f.aprovadaEm, agora),
    );
    return AppCardGrid(
      children: [
        AppKpiCard.status(
          status: FichaStatus.aguardando,
          value: semPendentes ? '—' : '${model.pending.length}',
          label: 'Aguardando aprovação',
          onTap: () => widget.onAbrirRevisoes(FichaStatus.aguardando),
        ),
        AppKpiCard.status(
          status: FichaStatus.correcao,
          value: '${model.returned?.length ?? '—'}',
          label: 'Correção solicitada',
          onTap: () => widget.onAbrirRevisoes(FichaStatus.correcao),
        ),
        AppKpiCard.status(
          status: FichaStatus.aprovada,
          value: '${noMes?.length ?? '—'}',
          label: 'Aprovadas no mês',
          onTap: () => widget.onAbrirRevisoes(FichaStatus.aprovada),
        ),
        AppKpiCard(
          icon: Icons.people_outline,
          value: '${model.patients?.length ?? '—'}',
          label: 'Pacientes cadastrados',
          onTap: _abrirPacientes,
        ),
      ],
    );
  }

  Widget _pendentes(ProfessorViewModel model) {
    final fichas = [...model.pending]
      ..sort(
        (a, b) =>
            (b.enviadaEm ?? DateTime(0)).compareTo(a.enviadaEm ?? DateTime(0)),
      );
    final erro = model.errorMessage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Aguardando aprovação',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            TextButton.icon(
              onPressed: () => widget.onAbrirRevisoes(FichaStatus.aguardando),
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.chevron_right, size: 20),
              label: const Text('Ver todas'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (erro != null && !model.isLoading) ...[
          AppErrorState(title: erro, onRetry: _recarregar),
          const SizedBox(height: AppSpacing.md),
        ],
        if (model.isLoading && fichas.isEmpty)
          const AppListSkeleton()
        else if (fichas.isNotEmpty)
          AppDataTable<ProfessorFichaModel>(
            items: fichas.take(5).toList(),
            minTableWidth: 560,
            onRowTap: (f) => abrirFicha(context, f),
            columns: [
              AppDataColumn(
                label: 'Paciente',
                flex: 4,
                cell: (_, f) => AppNameCell(f.pacienteNome),
              ),
              AppDataColumn(
                label: 'Tipo de ficha',
                flex: 3,
                cell: (_, f) => Text(f.tipoLabel),
              ),
              AppDataColumn(
                label: 'Aluno responsável',
                flex: 3,
                cell: (_, f) => Text(f.alunoRotulo),
              ),
              AppDataColumn(
                label: 'Ação',
                flex: 3,
                alignEnd: true,
                cell: (_, f) => FilledButton.tonal(
                  onPressed: () => abrirFicha(context, f),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                  ),
                  child: const Text('Revisar'),
                ),
              ),
            ],
            listItemBuilder: (_, f) => AppListItem(
              title: f.pacienteNome,
              line1: f.tipoLabel,
              line2: _alunoEData(f, f.enviadaEm),
              onTap: () => abrirFicha(context, f),
              asCard: true,
            ),
          )
        else if (erro == null)
          const AppEmptyState(
            icon: Icons.task_alt,
            title: 'Não há fichas aguardando aprovação.',
          ),
      ],
    );
  }

  /// Atalhos para o que só a Responsável Técnica faz.
  Widget _gestao() {
    void abrir(AppDestination destino) =>
        AppShellScope.of(context).select(destino);
    return AppCard(
      title: 'Gestão da clínica',
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          AppListItem(
            title: 'Pacientes',
            line1: 'Cadastrar, editar e excluir cadastros',
            icon: Icons.group_outlined,
            onTap: () => abrir(AppDestination.pacientes),
          ),
          const Divider(),
          AppListItem(
            title: 'Alunos ativos',
            line1: 'Consultar quem está atendendo',
            icon: Icons.school_outlined,
            onTap: () => abrir(AppDestination.equipe),
          ),
          const Divider(),
          AppListItem(
            title: 'Contas da Recepção',
            line1: 'Criar uma conta para a Recepção',
            icon: Icons.badge_outlined,
            onTap: () => abrir(AppDestination.equipe),
          ),
        ],
      ),
    );
  }

  Widget _lateral(ProfessorViewModel model) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.lg,
    children: [
      if (widget.responsavelTecnica) _gestao(),
      _lista(
        model,
        titulo: 'Correção solicitada',
        status: FichaStatus.correcao,
        fichas: model.returned,
        data: (f) => f.enviadaEm,
        vazio: 'Nenhuma ficha devolvida para correção.',
      ),
      _lista(
        model,
        titulo: 'Aprovações recentes',
        status: FichaStatus.aprovada,
        fichas: model.approved,
        data: (f) => f.aprovadaEm,
        vazio: 'Nenhuma ficha aprovada ainda.',
      ),
    ],
  );

  Widget _lista(
    ProfessorViewModel model, {
    required String titulo,
    required FichaStatus status,
    required List<ProfessorFichaModel>? fichas,
    required DateTime? Function(ProfessorFichaModel) data,
    required String vazio,
  }) => AppCard(
    title: titulo,
    actionLabel: 'Ver todas',
    onAction: () => widget.onAbrirRevisoes(status),
    padding: EdgeInsets.zero,
    child: fichas == null && model.isLoadingOverview
        ? const AppListSkeleton(itemCount: 2)
        : fichas == null || fichas.isEmpty
        ? Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              fichas == null ? 'Dados indisponíveis no momento.' : vazio,
              style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                color: context.brand.textSecondary,
              ),
            ),
          )
        : Column(
            children: [
              for (final (i, f) in fichas.take(4).indexed) ...[
                if (i > 0) const Divider(),
                AppListItem(
                  title: f.pacienteNome,
                  line1: f.tipoLabel,
                  line2: _alunoEData(f, data(f)),
                  status: status,
                  statusBesideFrom: 340,
                  onTap: () => abrirFicha(context, f),
                ),
              ],
            ],
          ),
  );

  String _alunoEData(ProfessorFichaModel f, DateTime? data) =>
      [f.alunoRotulo, if (data != null) formatarDataHora(data)].join(' · ');
}
