import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../ui/components/app_tab_bar.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../view_models/professor_view_model.dart';
import '../../widgets/botao_alternar_tema.dart';
import 'lista_professor_view.dart';
import 'pendencias_professor/pendencias_professor_view.dart';

/// Fichas enviadas para o professor. Rascunhos são só do aluno.
class RevisoesView extends StatefulWidget {
  const RevisoesView({required this.aba, super.key});

  final ValueNotifier<FichaStatus> aba;

  @override
  State<RevisoesView> createState() => _RevisoesViewState();
}

class _RevisoesViewState extends State<RevisoesView>
    with SingleTickerProviderStateMixin, AppTabAware {
  static const _abas = [
    FichaStatus.aguardando,
    FichaStatus.correcao,
    FichaStatus.aprovada,
  ];

  late final TabController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TabController(
      length: _abas.length,
      initialIndex: _abas.indexOf(widget.aba.value),
      vsync: this,
    )..addListener(_guardarAba);
    widget.aba.addListener(_aplicarAba);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _recarregar();
    });
  }

  @override
  void dispose() {
    widget.aba.removeListener(_aplicarAba);
    _controller.dispose();
    super.dispose();
  }

  void _aplicarAba() => _controller.index = _abas.indexOf(widget.aba.value);

  void _guardarAba() {
    if (!_controller.indexIsChanging) {
      widget.aba.value = _abas[_controller.index];
    }
  }

  @override
  void onTabResumed() => _recarregar();

  Future<void> _recarregar() =>
      context.read<ProfessorViewModel>().loadDashboard();

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ProfessorViewModel>();
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.sm,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Revisões',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Atualizar',
                    onPressed: _recarregar,
                    icon: const Icon(Icons.refresh),
                  ),
                  const BotaoAlternarTema(),
                ],
              ),
            ),
            AppTabBar(
              controller: _controller,
              tabs: [
                AppTab.status(
                  'Aguardando aprovação',
                  FichaStatus.aguardando,
                  count: model.pending.length,
                ),
                AppTab.status(
                  'Correção solicitada',
                  FichaStatus.correcao,
                  count: model.returned?.length,
                ),
                AppTab.status(
                  'Aprovadas',
                  FichaStatus.aprovada,
                  count: model.approved?.length,
                ),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _controller,
                children: const [
                  PendenciasProfessorView(),
                  ListaProfessorView(secao: SecaoProfessor.devolvidas),
                  ListaProfessorView(secao: SecaoProfessor.aprovadas),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
