import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/core/network/api_client.dart';
import 'package:ondonto_uninassau/core/network/auth_token_store.dart';
import 'package:ondonto_uninassau/main.dart';
import 'package:ondonto_uninassau/services/repositories/atendimento_repository.dart';
import 'package:ondonto_uninassau/services/repositories/autenticacao_repository.dart';
import 'package:ondonto_uninassau/services/repositories/paciente_repository.dart';
import 'package:ondonto_uninassau/services/repositories/professor_repository.dart';
import 'package:ondonto_uninassau/services/repositories/semiologia_repository.dart';
import 'package:ondonto_uninassau/ui/shell/app_sidebar.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Percorre todas as telas da área do professor com respostas REAIS da API
/// (capturadas em `fixtures/professor_api.json`: 1 ficha pendente, 1 devolvida,
/// 1 aprovada, 3 atendimentos e 1 paciente).
void main() {
  final api = jsonDecode(File('test/fixtures/professor_api.json').readAsStringSync())
      as Map<String, dynamic>;

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> entrar(WidgetTester tester, _FakeApi adapter) async {
    await tester.pumpWidget(_app(adapter));
    await tester.enterText(find.byType(TextFormField).at(0), 'prof@uninassau.edu.br');
    await tester.enterText(find.byType(TextFormField).at(1), 'senha');
    final entrar = find.widgetWithText(FilledButton, 'Entrar');
    await tester.ensureVisible(entrar);
    await tester.tap(entrar);
    await tester.pumpAndSettle();
    // só depois do login: estes testes são da área do professor no desktop
    tester.view.physicalSize = const Size(1910, 935);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpAndSettle();
  }

  Future<void> menu(WidgetTester tester, String item) async {
    await tester.tap(
      find.descendant(of: find.byType(AppSidebar), matching: find.text(item)),
    );
    await tester.pumpAndSettle();
  }

  final pendente = (api['fichas_pendentes'] as List).first as Map;
  final nomePaciente = (api['pacientes'] as List).first['nome_completo'] as String;

  testWidgets('início mostra os indicadores e as listas com dados da API', (tester) async {
    await entrar(tester, _FakeApi(api));

    expect(tester.takeException(), isNull);
    expect(find.text('Pendências de aprovação'), findsOneWidget);
    expect(find.text('Devolvidas para correção'), findsOneWidget);
    expect(find.text('Aprovações recentes'), findsOneWidget);
    // a ficha pendente aparece com paciente e aluno
    expect(find.text(nomePaciente), findsWidgets);
    expect(find.text(pendente['aluno']['nome'] as String), findsWidgets);
    expect(find.text('Revisar'), findsOneWidget);
  });

  testWidgets('menu: Revisões reúne as fichas em três abas, sem rascunhos', (
    tester,
  ) async {
    await entrar(tester, _FakeApi(api));

    await menu(tester, 'Revisões');
    expect(find.byType(Tab), findsNWidgets(3));
    expect(find.text('Rascunho'), findsNothing);
    expect(find.text(nomePaciente), findsWidgets);

    await tester.tap(find.widgetWithText(Tab, 'Correção solicitada'));
    await tester.pumpAndSettle();
    expect(find.text(nomePaciente), findsOneWidget);

    await tester.tap(find.widgetWithText(Tab, 'Aprovadas'));
    await tester.pumpAndSettle();
    expect(find.text(nomePaciente), findsOneWidget);

    await menu(tester, 'Início');
    expect(find.text('Pendências de aprovação'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('o texto da revisão continua lá ao trocar de menu', (
    tester,
  ) async {
    await entrar(tester, _FakeApi(api));
    await tester.tap(find.text('Revisar'));
    await tester.pumpAndSettle();
    final campo = find.byType(TextField).last;
    await tester.ensureVisible(campo);
    await tester.enterText(campo, 'Rever o diagnóstico');

    // abre outra ficha em outro destino
    await menu(tester, 'Revisões');
    await tester.tap(find.widgetWithText(Tab, 'Aprovadas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(nomePaciente).first);
    await tester.pumpAndSettle();

    await menu(tester, 'Início');
    expect(find.text('Rever o diagnóstico'), findsOneWidget);
    expect(find.text('Aprovar ficha'), findsOneWidget);

    // tocar no menu atual pede confirmação antes de descartar
    await menu(tester, 'Início');
    expect(find.text('Sair do formulário?'), findsOneWidget);
    await tester.tap(find.text('Continuar editando'));
    await tester.pumpAndSettle();
    expect(find.text('Rever o diagnóstico'), findsOneWidget);
  });

  testWidgets('abrir uma ficha pendente mostra a revisão com a semiologia', (tester) async {
    final adapter = _FakeApi(api);
    await entrar(tester, adapter);

    await tester.tap(find.text('Revisar'));
    await tester.pumpAndSettle();

    expect(adapter.pedidos, contains('GET fichas/${pendente['id']}'));
    expect(find.text('Queixa principal'), findsWidgets);
    expect(find.text('Dor'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('aprovar a ficha envia a decisão e recarrega as pendências', (tester) async {
    final adapter = _FakeApi(api);
    await entrar(tester, adapter);
    await tester.tap(find.text('Revisar'));
    await tester.pumpAndSettle();

    final aprovar = find.text('Aprovar ficha');
    await tester.ensureVisible(aprovar);
    await tester.tap(aprovar);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Aprovar'));
    await tester.pumpAndSettle();

    expect(find.text('Ficha aprovada.'), findsOneWidget);
    expect(find.text('Pendências de aprovação'), findsOneWidget); // voltou ao início
    expect(
      adapter.corpos['POST fichas/${pendente['id']}/aprovacoes'],
      containsPair('decisao', 'APROVADA'),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pacientes abre a busca e o prontuário do paciente', (tester) async {
    await entrar(tester, _FakeApi(api));
    await menu(tester, 'Pacientes');

    expect(find.text('Resultados da busca'), findsOneWidget);
    expect(find.text(nomePaciente), findsWidgets);

    await tester.tap(find.text(nomePaciente).first);
    await tester.pumpAndSettle();
    expect(find.text(nomePaciente), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('falha da API mostra aviso e não quebra a tela inicial', (tester) async {
    await entrar(tester, _FakeApi(api, falhar: true));

    expect(tester.takeException(), isNull);
    expect(find.text('Pendências de aprovação'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsWidgets);
  });

  testWidgets('Sair encerra a sessão e volta ao login', (tester) async {
    await entrar(tester, _FakeApi(api));
    tester.view.reset(); // o login é testado em tela pequena
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sair'));
    await tester.pumpAndSettle();
    expect(find.text('Sair da conta?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sair'));
    await tester.pumpAndSettle();
    expect(find.text('E-mail institucional'), findsOneWidget);
  });
}

Widget _app(_FakeApi adapter) {
  final tokenStore = AuthTokenStore();
  final repository = AutenticacaoRepository(
    apiClient: ApiClient(
      dio: Dio(BaseOptions(baseUrl: 'https://test.invalid/api/v1'))
        ..httpClientAdapter = adapter,
      tokenProvider: () async => tokenStore.accessToken,
    ),
    tokenStore: tokenStore,
  );
  final client = repository.apiClient;
  return MyApp(
    authRepository: repository,
    patientRepository: PacienteRepository(apiClient: client),
    atendimentoRepository: AtendimentoRepository(apiClient: client),
    semiologiaRepository: SemiologiaRepository(apiClient: client),
    professorRepository: ProfessorRepository(apiClient: client),
  );
}

/// API falsa que serve as respostas reais capturadas do backend Flask.
class _FakeApi implements HttpClientAdapter {
  _FakeApi(this.api, {this.falhar = false});

  final Map<String, dynamic> api;
  final bool falhar;
  final List<String> pedidos = [];
  final Map<String, Object?> corpos = {};

  static const _professor = {
    'id': 2,
    'nome': 'Professor Teste',
    'email': 'prof@uninassau.edu.br',
    'perfil': 'PROFESSOR',
    'ativo': true,
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final chave = '${options.method} ${options.path}';
    pedidos.add(chave);
    if (options.data != null) corpos[chave] = options.data;
    final status = options.queryParameters['status'];
    final ficha = api['ficha'] as Map<String, dynamic>;

    Object? corpo;
    var codigo = 200;
    if (chave == 'POST auth/login') {
      corpo = {
        'access_token': 'jwt',
        'token_type': 'bearer',
        'expires_in': 3600,
        'usuario': _professor,
      };
    } else if (chave == 'GET usuarios/me') {
      corpo = _professor;
    } else if (falhar) {
      codigo = 500;
      corpo = {'detail': 'erro'};
    } else if (chave == 'GET fichas') {
      corpo = switch (status) {
        'AGUARDANDO_APROVACAO' => api['fichas_pendentes'],
        'APROVADA' => api['fichas_aprovadas'],
        'CORRECAO_SOLICITADA' => api['fichas_devolvidas'],
        _ => <Object>[],
      };
    } else if (chave == 'GET fichas/${ficha['id']}') {
      corpo = ficha;
    } else if (chave.endsWith('/historico')) {
      corpo = api['historico'];
    } else if (chave.endsWith('/aprovacoes') && options.method == 'GET') {
      corpo = api['decisoes'];
    } else if (chave.endsWith('/aprovacoes')) {
      corpo = {'message': 'Decisão registrada com sucesso.', 'novo_status': 'APROVADA'};
    } else if (chave.endsWith('/sinais-vitais')) {
      corpo = api['sinais_vitais'];
    } else if (chave == 'GET atendimentos') {
      corpo = api['atendimentos'];
    } else if (chave == 'GET pacientes') {
      corpo = api['pacientes'];
    } else if (chave.endsWith('/prontuario')) {
      corpo = api['prontuario'];
    } else if (chave == 'GET pacientes/${api['paciente_id']}') {
      corpo = (api['pacientes'] as List).first;
    } else {
      codigo = 404;
      corpo = {'detail': 'não mapeado no teste: $chave'};
    }
    return ResponseBody.fromString(
      jsonEncode(corpo),
      codigo,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

