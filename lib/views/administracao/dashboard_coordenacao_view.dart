import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/api_date.dart';
import '../../models/dashboard_coordenacao_model.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../view_models/autenticacao_view_model.dart';
import '../../view_models/dashboard_coordenacao_view_model.dart';
import '../../widgets/botao_alternar_tema.dart';
import '../../widgets/cabecalho_pagina_aluno.dart';

part 'widgets/dashboard_coordenacao_widgets.dart';

enum _VisaoDashboard { alunos, professores }

/// Dashboard da Coordenação: atuação de cada Aluno e de cada Professor nas consultas.
class DashboardCoordenacaoView extends StatefulWidget {
  const DashboardCoordenacaoView({super.key});

  @override
  State<DashboardCoordenacaoView> createState() =>
      _DashboardCoordenacaoViewState();
}

class _DashboardCoordenacaoViewState extends State<DashboardCoordenacaoView>
    with AppTabAware {
  _VisaoDashboard _visao = _VisaoDashboard.alunos;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _carregar();
    });
  }

  // Usuários podem ter sido criados, inativados ou excluídos.
  @override
  void onTabResumed() => _carregar();

  Future<void> _carregar() =>
      context.read<DashboardCoordenacaoViewModel>().load();

  @override
  Widget build(BuildContext context) {
    final nome =
        context.watch<AutenticacaoViewModel>().usuario?.nome.split(' ').first ??
        'Coordenação';
    final viewModel = context.watch<DashboardCoordenacaoViewModel>();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final dashboard = viewModel.dashboard;

    return Scaffold(
      backgroundColor: EstiloPaginaAluno.background(context),
      body: Theme(
        data: EstiloPaginaAluno.readableTheme(context),
        child: Column(
          children: [
            _CabecalhoDashboard(
              nome: nome,
              onRefresh: _carregar,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (visao, label, total) in [
                      (
                        _VisaoDashboard.alunos,
                        'Alunos',
                        dashboard?.alunos.length,
                      ),
                      (
                        _VisaoDashboard.professores,
                        'Professores',
                        dashboard?.professores.length,
                      ),
                    ])
                      ChoiceChip(
                        label: Text(total == null ? label : '$label ($total)'),
                        selected: _visao == visao,
                        onSelected: (_) => setState(() => _visao = visao),
                        selectedColor: dark
                            ? AppTheme.gold.withValues(alpha: .23)
                            : AppTheme.navy.withValues(alpha: .1),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(child: _conteudo(viewModel)),
          ],
        ),
      ),
    );
  }

  Widget _conteudo(DashboardCoordenacaoViewModel viewModel) {
    if (viewModel.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                viewModel.errorMessage!,
                key: const Key('dashboard-error'),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _carregar,
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }
    final dashboard = viewModel.dashboard;
    if (dashboard == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final cards = switch (_visao) {
      _VisaoDashboard.alunos => <Widget>[
        for (final aluno in dashboard.alunos)
          _AlunoDesempenhoCard(aluno: aluno),
      ],
      _VisaoDashboard.professores => <Widget>[
        for (final professor in dashboard.professores)
          _ProfessorDesempenhoCard(professor: professor),
      ],
    };
    if (cards.isEmpty) {
      return Center(
        child: Text(
          _visao == _VisaoDashboard.alunos
              ? 'Nenhum aluno ativo no momento.'
              : 'Nenhum professor ativo no momento.',
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
        itemCount: cards.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, index) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: cards[index],
          ),
        ),
      ),
    );
  }
}
