import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'core/network/api_client.dart';
import 'core/network/auth_token_store.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/invite_link.dart';
import 'services/arquivos/arquivos_dispositivo.dart';
import 'services/relatorio/relatorio_clinica_pdf.dart';
import 'services/repositories/autenticacao_repository.dart';
import 'services/repositories/atendimento_repository.dart';
import 'services/repositories/dashboard_repository.dart';
import 'services/repositories/documento_repository.dart';
import 'services/repositories/equipe_repository.dart';
import 'services/repositories/odontograma_repository.dart';
import 'services/repositories/paciente_repository.dart';
import 'services/repositories/semiologia_repository.dart';
import 'services/repositories/professor_repository.dart';
import 'view_models/atendimento_view_model.dart';
import 'view_models/autenticacao_view_model.dart';
import 'view_models/dashboard_coordenacao_view_model.dart';
import 'view_models/documentos_view_model.dart';
import 'view_models/equipe_view_model.dart';
import 'view_models/odontograma_view_model.dart';
import 'view_models/tema_view_model.dart';
import 'view_models/paciente_view_model.dart';
import 'view_models/semiologia_view_model.dart';
import 'view_models/sessao_view_model.dart';
import 'view_models/professor_view_model.dart';
import 'view_models/administracao_usuarios_view_model.dart';
import 'views/autenticacao/ativar_conta_view.dart';
import 'views/autenticacao/entrar_view.dart';

void main() {
  final tokenStore = AuthTokenStore();
  final apiClient = ApiClient(
    tokenProvider: () async => tokenStore.accessToken,
  );
  final authRepository = AutenticacaoRepository(
    apiClient: apiClient,
    tokenStore: tokenStore,
  );
  final patientRepository = PacienteRepository(apiClient: apiClient);
  final atendimentoRepository = AtendimentoRepository(apiClient: apiClient);
  final semiologiaRepository = SemiologiaRepository(apiClient: apiClient);
  final professorRepository = ProfessorRepository(apiClient: apiClient);

  runApp(
    MyApp(
      authRepository: authRepository,
      patientRepository: patientRepository,
      atendimentoRepository: atendimentoRepository,
      semiologiaRepository: semiologiaRepository,
      professorRepository: professorRepository,
      // Link de ativação enviado por e-mail: abre direto a tela de ativação.
      inviteToken: inviteTokenFromUri(Uri.base),
    ),
  );
}

/// Cria dados novos a cada sessão: uma conta nunca vê os dados da anterior.
SingleChildWidget _porSessao<T extends SessaoViewModel>(T Function() criar) =>
    ChangeNotifierProxyProvider<AutenticacaoViewModel, T>(
      create: (context) =>
          criar()..sessao = context.read<AutenticacaoViewModel>().sessao,
      update: (_, auth, atual) => atual!.sessao == auth.sessao
          ? atual
          : (criar()..sessao = auth.sessao),
    );

class MyApp extends StatelessWidget {
  const MyApp({
    required this.authRepository,
    required this.patientRepository,
    required this.atendimentoRepository,
    required this.semiologiaRepository,
    required this.professorRepository,
    this.odontogramaRepository,
    this.dashboardRepository,
    this.inviteToken,
    this.compartilhadorPdf = const CompartilhadorPdf(),
    this.arquivos = const ArquivosDispositivo(),
    super.key,
  });

  final AutenticacaoRepository authRepository;
  final PacienteRepository patientRepository;
  final AtendimentoRepository atendimentoRepository;
  final SemiologiaRepository semiologiaRepository;
  final ProfessorRepository professorRepository;

  /// Opcional: por padrão usa o mesmo cliente HTTP do login.
  final OdontogramaRepository? odontogramaRepository;

  /// Opcional: por padrão usa o mesmo cliente HTTP do login.
  final DashboardRepository? dashboardRepository;

  /// Entrega o PDF do relatório; os testes trocam por um falso.
  final CompartilhadorPdf compartilhadorPdf;

  /// Escolhe e salva arquivos no aparelho; os testes trocam por um falso.
  final ArquivosDispositivo arquivos;

  /// Token do link de ativação (`/?convite=...`); quando presente, abre a ativação de conta.
  final String? inviteToken;

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      Provider<CompartilhadorPdf?>.value(value: compartilhadorPdf),
      Provider<ArquivosDispositivo?>.value(value: arquivos),
      ChangeNotifierProvider(create: (_) => TemaViewModel()..load()),
      ChangeNotifierProvider(
        create: (_) => AutenticacaoViewModel(repository: authRepository),
      ),
      _porSessao(
        () => AdministracaoUsuariosViewModel(authRepository: authRepository),
      ),
      _porSessao(
        () => DashboardCoordenacaoViewModel(
          repository:
              dashboardRepository ??
              DashboardRepository(apiClient: authRepository.apiClient),
          // Só quando a API ainda não manda os totais gerais.
          contarUsuarios: () async =>
              (await authRepository.listUsuarios()).length,
          contarPacientes: () async =>
              (await patientRepository.searchPatients()).length,
        ),
      ),
      _porSessao(
        () => EquipeViewModel(
          repository: EquipeRepository(apiClient: authRepository.apiClient),
        ),
      ),
      _porSessao(() => PacienteViewModel(repository: patientRepository)),
      _porSessao(
        () => DocumentosViewModel(
          repository: DocumentoRepository(apiClient: authRepository.apiClient),
        ),
      ),
      _porSessao(
        () => AtendimentoViewModel(
          atendimentoRepository: atendimentoRepository,
          semiologiaRepository: semiologiaRepository,
          patientRepository: patientRepository,
        ),
      ),
      _porSessao(() => SemiologiaViewModel(repository: semiologiaRepository)),
      _porSessao(() => ProfessorViewModel(repository: professorRepository)),
      _porSessao(
        () => OdontogramaViewModel(
          repository:
              odontogramaRepository ??
              OdontogramaRepository(apiClient: authRepository.apiClient),
        ),
      ),
    ],
    child: Consumer<TemaViewModel>(
      builder: (context, theme, _) => MaterialApp(
        title: 'Prontuário Odontológico',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: theme.mode,
        home: inviteToken == null
            ? const EntrarView()
            : AtivarContaView(token: inviteToken!),
      ),
    ),
  );
}
