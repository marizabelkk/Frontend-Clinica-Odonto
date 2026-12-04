import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_headers.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../ui/shell/botao_alternar_tema.dart';
import '../../view_models/professor_view_model.dart';
import '../professor/lista_revisoes_view.dart';

/// Fichas aprovadas, para a Coordenação consultar e reabrir.
class FichasAprovadasView extends StatefulWidget {
  const FichasAprovadasView({super.key});

  @override
  State<FichasAprovadasView> createState() => _FichasAprovadasViewState();
}

class _FichasAprovadasViewState extends State<FichasAprovadasView>
    with AppTabAware {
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
      context.read<ProfessorViewModel>().loadApproved();

  @override
  Widget build(BuildContext context) {
    const titulo = 'Fichas aprovadas';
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
      body: const SafeArea(
        top: false,
        bottom: false,
        child: ListaRevisoesView(
          status: FichaStatus.aprovada,
          coordenacao: true,
        ),
      ),
    );
  }
}
