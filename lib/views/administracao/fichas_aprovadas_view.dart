import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_headers.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../ui/shell/botao_alternar_tema.dart';
import '../../view_models/professor_view_model.dart';
import '../professor/lista_revisoes_view.dart';

/// Fichas aprovadas, para a Coordenação consultar, reabrir ou anular, e as
/// fichas anuladas.
class FichasAprovadasView extends StatefulWidget {
  const FichasAprovadasView({super.key});

  @override
  State<FichasAprovadasView> createState() => _FichasAprovadasViewState();
}

class _FichasAprovadasViewState extends State<FichasAprovadasView>
    with AppTabAware {
  FichaStatus _lista = FichaStatus.aprovada;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _recarregar();
    });
  }

  @override
  void onTabResumed() => _recarregar();

  Future<void> _recarregar() {
    final model = context.read<ProfessorViewModel>();
    return _lista == FichaStatus.anulada
        ? model.loadAnuladas()
        : model.loadApproved();
  }

  void _trocar(FichaStatus lista) {
    setState(() => _lista = lista);
    _recarregar();
  }

  @override
  Widget build(BuildContext context) {
    final titulo = _lista == FichaStatus.anulada
        ? 'Fichas anuladas'
        : 'Fichas aprovadas';
    IconButton atualizar({Color? color}) => IconButton(
      tooltip: 'Atualizar',
      onPressed: _recarregar,
      color: color,
      icon: const Icon(Icons.refresh),
    );
    return Scaffold(
      appBar: context.isExpanded
          ? AppTopBar(
              title: titulo,
              themeButton: Row(
                mainAxisSize: MainAxisSize.min,
                children: [atualizar(), const BotaoAlternarTema()],
              ),
            )
          : PageHeader(
              title: titulo,
              actions: [
                atualizar(color: Colors.white),
                if (!context.isCompact)
                  const BotaoAlternarTema(color: Colors.white),
              ],
            ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.isExpanded
                    ? AppSpacing.pageExpanded
                    : AppSpacing.pageCompact,
                AppSpacing.lg,
                context.isExpanded
                    ? AppSpacing.pageExpanded
                    : AppSpacing.pageCompact,
                0,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SegmentedButton<FichaStatus>(
                  segments: const [
                    ButtonSegment(
                      value: FichaStatus.aprovada,
                      label: Text('Aprovadas'),
                    ),
                    ButtonSegment(
                      value: FichaStatus.anulada,
                      label: Text('Anuladas'),
                    ),
                  ],
                  selected: {_lista},
                  onSelectionChanged: (escolha) => _trocar(escolha.single),
                ),
              ),
            ),
            Expanded(
              child: ListaRevisoesView(
                // Uma lista nova a cada troca: busca e limite recomeçam.
                key: ValueKey(_lista),
                status: _lista,
                coordenacao: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
