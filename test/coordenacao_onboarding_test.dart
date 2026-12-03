import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/core/constants/institutional_email.dart';
import 'package:ondonto_uninassau/core/network/api_client.dart';
import 'package:ondonto_uninassau/core/network/auth_token_store.dart';
import 'package:ondonto_uninassau/core/utils/invite_link.dart';
import 'package:ondonto_uninassau/main.dart';
import 'package:ondonto_uninassau/models/dashboard_coordenacao_model.dart';
import 'package:ondonto_uninassau/services/repositories/atendimento_repository.dart';
import 'package:ondonto_uninassau/services/repositories/autenticacao_repository.dart';
import 'package:ondonto_uninassau/services/repositories/paciente_repository.dart';
import 'package:ondonto_uninassau/services/repositories/professor_repository.dart';
import 'package:ondonto_uninassau/services/repositories/semiologia_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('e-mail institucional', () {
    test('aceita os domínios do grupo e seus subdomínios', () {
      expect(InstitutionalEmail.isValid('1@sempreuninassau.com.br'), isTrue);
      expect(InstitutionalEmail.isValid('Ana@UNINASSAU.edu.br'), isTrue);
      expect(InstitutionalEmail.isValid('ana@aluno.uninassau.edu.br'), isTrue);
    });

    test('recusa domínios externos e imitações', () {
      for (final email in [
        'ana@gmail.com',
        'ana@uninassau.edu.br.evil.com',
        'ana@meuuninassau.edu.br',
        'sem-arroba',
        '@uninassau.edu.br',
      ]) {
        expect(InstitutionalEmail.isValid(email), isFalse, reason: email);
      }
    });
  });

  test('o token do convite é lido da query ou do fragmento', () {
    String? token(String url) => inviteTokenFromUri(Uri.parse(url));
    expect(token('http://localhost:3000/?convite=abc-123_X'), 'abc-123_X');
    expect(token('http://localhost:3000/#/?convite=tok'), 'tok');
    expect(token('http://localhost:3000/'), isNull);
    expect(token('http://localhost:3000/?convite='), isNull);
  });

  test('datas da API (UTC sem fuso) são convertidas para o horário local', () {
    expect(
      parseApiDate('2026-11-30T12:00:00')!.toUtc(),
      DateTime.utc(2026, 11, 30, 12),
    );
    expect(parseApiDate(null), isNull);
  });

  testWidgets('o link de convite abre a ativação e envia os dados', (
    tester,
  ) async {
    final adapter = _FakeAdapter();
    await tester.pumpWidget(_app(inviteToken: 'tok-123', adapter: adapter));
    expect(find.text('E-mail institucional'), findsOneWidget);
    expect(find.textContaining('Bem-vindo'), findsNothing);

    // e-mail de fora da instituição não chega à API
    await _fillActivation(tester, email: 'ana@gmail.com');
    await _tapActivate(tester);
    expect(find.textContaining('e-mail institucional (ex.:'), findsOneWidget);
    expect(adapter.requests, isEmpty);

    await _fillActivation(tester);
    await _tapActivate(tester);
    expect(adapter.requests.single.path, 'auth/ativar-conta');
    expect(adapter.requests.single.data, {
      'token': 'tok-123',
      'email': '123456@sempreuninassau.com.br',
      'senha': 'minhaSenha123',
    });
    expect(find.text('Conta ativada com sucesso'), findsOneWidget);

    await tester.tap(find.text('Ir para o login'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Bem-vindo'), findsOneWidget);
  });

  testWidgets('link inválido mostra o erro devolvido pela API', (tester) async {
    final adapter = _FakeAdapter(activationError: 'Link inválido ou expirado.');
    await tester.pumpWidget(_app(inviteToken: 'velho', adapter: adapter));
    await _fillActivation(tester);
    await _tapActivate(tester);

    expect(find.text('Link inválido ou expirado.'), findsOneWidget);
    expect(find.text('Conta ativada com sucesso'), findsNothing);
  });

  testWidgets('recuperação de senha exige e-mail institucional', (
    tester,
  ) async {
    final adapter = _FakeAdapter();
    await tester.pumpWidget(_app(adapter: adapter));
    await tester.ensureVisible(find.text('Esqueceu sua senha?'));
    await tester.tap(find.text('Esqueceu sua senha?'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'x@gmail.com');
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();
    expect(find.textContaining('e-mail institucional (ex.:'), findsOneWidget);
    expect(adapter.requests, isEmpty);

    await tester.enterText(
      find.byType(TextFormField).first,
      '123456@sempreuninassau.com.br',
    );
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();
    expect(adapter.requests.single.path, 'auth/recuperar-senha');
    expect(find.text('Redefinir senha'), findsOneWidget);
  });

  testWidgets('o dashboard mostra a atuação de alunos e professores', (
    tester,
  ) async {
    // largura de celular: garante que os cartões não estouram a tela
    _phone(tester);
    await tester.pumpWidget(_app());
    await _loginAsAdmin(tester);

    expect(find.text('Alunos (1)'), findsOneWidget);
    expect(find.text('Ana Aluna'), findsOneWidget);
    expect(find.text('Matrícula: 123456'), findsOneWidget);
    expect(find.textContaining('Aguardando aprovação'), findsOneWidget);

    await tester.tap(find.text('Professores (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Paulo Professor'), findsOneWidget);
    expect(find.textContaining('Correções solicitadas'), findsOneWidget);
    expect(find.text('Nenhuma ficha avaliada'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('falha no dashboard permite tentar novamente', (tester) async {
    final adapter = _FakeAdapter(dashboardFails: true);
    await tester.pumpWidget(_app(adapter: adapter));
    await _loginAsAdmin(tester);
    expect(find.byKey(const Key('dashboard-error')), findsOneWidget);

    adapter.dashboardFails = false;
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Ana Aluna'), findsOneWidget);
  });

  testWidgets('a coordenação convida o aluno em vez de definir a senha', (
    tester,
  ) async {
    final adapter = _FakeAdapter();
    await tester.pumpWidget(_app(adapter: adapter));
    await _loginAsAdmin(tester);
    await tester.tap(find.byTooltip('Usuários'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();

    // Aluno é o perfil padrão: sem campo de senha
    expect(find.text('Senha'), findsNothing);
    final fields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextFormField),
    );
    expect(fields, findsNWidgets(3));
    await tester.enterText(fields.at(0), 'Maria Souza');
    await tester.enterText(fields.at(1), 'maria@gmail.com');
    await tester.tap(find.text('Enviar convite'));
    await tester.pumpAndSettle();
    expect(find.textContaining('e-mail institucional (ex.:'), findsOneWidget);

    await tester.enterText(fields.at(1), 'maria@sempreuninassau.com.br');
    await tester.tap(find.text('Enviar convite'));
    await tester.pumpAndSettle();

    final invite = adapter.requests.singleWhere(
      (r) => r.path == 'usuarios/convites',
    );
    expect(invite.data, {
      'nome': 'Maria Souza',
      'email': 'maria@sempreuninassau.com.br',
      'matricula': null,
      'perfil': 'ALUNO',
    });
    expect(find.textContaining('Convite enviado para'), findsOneWidget);

    // voltar ao dashboard recarrega os indicadores
    final before = adapter.dashboardCalls;
    await tester.tap(find.byTooltip('Início'));
    await tester.pumpAndSettle();
    expect(adapter.dashboardCalls, before + 1);
  });
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _loginAsAdmin(WidgetTester tester) async {
  await tester.enterText(
    find.byType(TextFormField).at(0),
    'coord@uninassau.edu.br',
  );
  await tester.enterText(find.byType(TextFormField).at(1), 'senha');
  final submit = find.widgetWithText(FilledButton, 'Entrar');
  await tester.ensureVisible(submit);
  await tester.tap(submit);
  await tester.pumpAndSettle();
}

Future<void> _fillActivation(
  WidgetTester tester, {
  String email = '123456@sempreuninassau.com.br',
}) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), email);
  await tester.enterText(fields.at(1), 'minhaSenha123');
  await tester.enterText(fields.at(2), 'minhaSenha123');
}

Future<void> _tapActivate(WidgetTester tester) async {
  await tester.ensureVisible(find.byType(ElevatedButton));
  await tester.tap(find.byType(ElevatedButton));
  await tester.pumpAndSettle();
}

Widget _app({String? inviteToken, _FakeAdapter? adapter}) {
  final tokenStore = AuthTokenStore();
  final dio = Dio(BaseOptions(baseUrl: 'https://test.invalid/api/v1'))
    ..httpClientAdapter = adapter ?? _FakeAdapter();
  final repository = AutenticacaoRepository(
    apiClient: ApiClient(
      dio: dio,
      tokenProvider: () async => tokenStore.accessToken,
    ),
    tokenStore: tokenStore,
  );
  final apiClient = repository.apiClient;
  return MyApp(
    authRepository: repository,
    patientRepository: PacienteRepository(apiClient: apiClient),
    atendimentoRepository: AtendimentoRepository(apiClient: apiClient),
    semiologiaRepository: SemiologiaRepository(apiClient: apiClient),
    professorRepository: ProfessorRepository(apiClient: apiClient),
    inviteToken: inviteToken,
  );
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter({this.activationError, this.dashboardFails = false});

  final String? activationError;
  bool dashboardFails;
  int dashboardCalls = 0;
  final List<RequestOptions> requests = [];

  static const _admin = {
    'id': 1,
    'nome': 'Coord Teste',
    'email': 'coord@uninassau.edu.br',
    'perfil': 'ADMIN',
    'ativo': true,
  };

  static const _dashboard = {
    'alunos': [
      {
        'id': 7,
        'nome': 'Ana Aluna',
        'matricula': '123456',
        'atendimentos_total': 3,
        'atendimentos_em_andamento': 1,
        'atendimentos_finalizados': 2,
        'fichas': {'rascunho': 1, 'aguardando_aprovacao': 1, 'aprovada': 1},
        'ultimo_atendimento_em': '2026-11-30T12:00:00',
      },
    ],
    'professores': [
      {
        'id': 8,
        'nome': 'Paulo Professor',
        'avaliacoes_total': 0,
        'fichas_aprovadas': 0,
        'correcoes_solicitadas': 0,
        'ultima_avaliacao_em': null,
      },
    ],
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (options.path == 'dashboard/coordenacao') dashboardCalls++;
    final (int status, Object body) = switch ((options.method, options.path)) {
      ('POST', 'auth/login') => (
        200,
        {'access_token': 'jwt', 'token_type': 'bearer', 'usuario': _admin},
      ),
      ('GET', 'usuarios/me') => (200, _admin),
      ('GET', 'usuarios') => (200, const <Object>[]),
      ('GET', 'dashboard/coordenacao') =>
        dashboardFails ? (500, {'detail': 'erro'}) : (200, _dashboard),
      ('POST', 'usuarios/convites') => (
        201,
        {...options.data as Map, 'id': 9, 'ativo': false},
      ),
      ('POST', 'auth/ativar-conta') =>
        activationError == null
            ? (200, {'message': 'ok'})
            : (400, {'detail': activationError}),
      ('POST', 'auth/recuperar-senha') => (200, {'message': 'ok'}),
      _ => (404, {'detail': 'não mapeado'}),
    };
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
