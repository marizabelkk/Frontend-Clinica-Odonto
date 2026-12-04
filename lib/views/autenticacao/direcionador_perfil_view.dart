import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/perfil_nome.dart';
import '../../models/usuario_model.dart';
import '../../ui/shell/app_destinations.dart';
import '../../ui/shell/app_shell.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../view_models/odontograma_view_model.dart';
import '../../view_models/paciente_view_model.dart';
import '../../view_models/professor_view_model.dart';
import '../administracao/dashboard_coordenacao_view.dart';
import '../administracao/fichas_aprovadas_view.dart';
import '../administracao/inicio_administrador_view.dart';
import '../aluno/inicio_aluno_view.dart';
import '../atendimentos/meus_atendimentos_view.dart';
import '../equipe/equipe_view.dart';
import '../pacientes/buscar_paciente_view.dart';
import '../perfil/perfil_view.dart';
import '../professor/inicio_professor_view.dart';
import '../professor/revisoes_view.dart';
import '../recepcao/inicio_recepcao_view.dart';
import '../recepcao/pacientes_recepcao_view.dart';
import 'perfil_nao_reconhecido_view.dart';
import 'perfil_navegacao.dart';

/// Monta a área permitida para o perfil do usuário autenticado.
class DirecionadorPerfilView extends StatefulWidget {
  const DirecionadorPerfilView({required this.usuario, super.key});

  final UsuarioModel usuario;

  @override
  State<DirecionadorPerfilView> createState() => _DirecionadorPerfilViewState();
}

class _DirecionadorPerfilViewState extends State<DirecionadorPerfilView> {
  /// Aba da tela Revisões, escolhida também pelos atalhos do início.
  final _abaRevisoes = ValueNotifier(FichaStatus.aguardando);

  /// O Início pediu para abrir Pacientes já na busca.
  final _pedidoBusca = ValueNotifier(false);

  UsuarioModel get usuario => widget.usuario;

  @override
  void dispose() {
    _abaRevisoes.dispose();
    _pedidoBusca.dispose();
    super.dispose();
  }

  void _abrirBusca(BuildContext context) {
    _pedidoBusca.value = true;
    AppShellScope.of(context).select(AppDestination.pacientes);
  }

  Widget _pagina(AppDestination destino) => switch (destino) {
    AppDestination.inicio => switch (usuario.perfil) {
      PerfilUsuario.professor || PerfilUsuario.responsavelTecnica => Builder(
        builder: (context) => InicioProfessorView(
          responsavelTecnica:
              usuario.perfil == PerfilUsuario.responsavelTecnica,
          onAbrirRevisoes: (status) {
            _abaRevisoes.value = status;
            AppShellScope.of(context).select(AppDestination.revisoes);
          },
          onBuscar: () => _abrirBusca(context),
        ),
      ),
      PerfilUsuario.recepcao => Builder(
        builder: (context) =>
            InicioRecepcaoView(onBuscar: () => _abrirBusca(context)),
      ),
      PerfilUsuario.admin => const InicioAdministradorView(),
      _ => Builder(
        builder: (context) => InicioAlunoView(
          usuario: usuario,
          onBuscar: () => _abrirBusca(context),
        ),
      ),
    },
    AppDestination.revisoes => RevisoesView(aba: _abaRevisoes),
    // A recepção não abre o prontuário clínico.
    AppDestination.pacientes =>
      usuario.perfil == PerfilUsuario.recepcao
          ? PacientesRecepcaoView(pedidoBusca: _pedidoBusca)
          : BuscarPacienteView(pedidoBusca: _pedidoBusca),
    AppDestination.atendimentos => const MeusAtendimentosView(),
    AppDestination.painel => const DashboardCoordenacaoView(),
    AppDestination.fichas => const FichasAprovadasView(),
    AppDestination.equipe => const EquipeView(),
    AppDestination.perfil => PerfilView(
      usuario: usuario,
      onLogout: () => sairDaConta(context),
    ),
  };

  /// Cada destino tem o seu paciente aberto: assim um prontuário nunca mostra
  /// os dados de outro, aberto em outro destino.
  Widget _isolar(Widget child) => MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (_) => PacienteViewModel(
          repository: context.read<PacienteViewModel>().repository,
        ),
      ),
      ChangeNotifierProvider(
        create: (_) => OdontogramaViewModel(
          repository: context.read<OdontogramaViewModel>().repository,
        ),
      ),
    ],
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final perfil = usuario.perfil;
    if (perfil == PerfilUsuario.desconhecido) {
      return PerfilNaoReconhecidoView(
        usuario: usuario,
        onLogout: () => sairDaConta(context),
      );
    }
    return AppShell(
      destinations: navFor(perfil),
      pageBuilder: _pagina,
      tabWrapper: _isolar,
      userName: usuario.nome,
      profileLabel: nomePerfil(perfil),
      onLogout: () => sairDaConta(context),
      badges: {
        if (perfil.revisaFichas)
          AppDestination.revisoes: context
              .watch<ProfessorViewModel>()
              .pending
              .length,
      },
    );
  }
}
