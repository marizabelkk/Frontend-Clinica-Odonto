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
import 'package:ondonto_uninassau/models/usuario_model.dart';
import 'package:ondonto_uninassau/services/repositories/atendimento_repository.dart';
import 'package:ondonto_uninassau/services/repositories/autenticacao_repository.dart';
import 'package:ondonto_uninassau/services/repositories/paciente_repository.dart';
import 'package:ondonto_uninassau/services/repositories/professor_repository.dart';
import 'package:ondonto_uninassau/services/repositories/semiologia_repository.dart';
import 'package:ondonto_uninassau/ui/components/components.dart';
import 'package:ondonto_uninassau/view_models/tema_view_model.dart';
import 'package:provider/provider.dart';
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

  for (final largura in [360.0, 768.0, 1440.0]) {
    testWidgets('senha e ativação cabem em $largura, claro e escuro, a 130%', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = Size(largura, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      Future<void> conferir() async {
        for (var i = 0; i < 2; i++) {
          final tema = find.byKey(const Key('theme-toggle')).last;
          await tester.ensureVisible(tema);
          await tester.tap(tema);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }

      Future<void> tocar(String texto) async {
        await tester.ensureVisible(find.text(texto).last);
        await tester.tap(find.text(texto).last);
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(_app(inviteToken: 'tok-123'));
      expect(find.byTooltip('Voltar'), findsNothing);
      await conferir();
      await _tapActivate(tester);
      expect(find.text('Use pelo menos 8 caracteres.'), findsOneWidget);
      await _fillActivation(tester);
      await _tapActivate(tester);
      expect(find.text('Conta ativada com sucesso'), findsOneWidget);
      await conferir();

      await tocar('Ir para o login');
      await tocar('Esqueceu sua senha?');
      expect(find.byTooltip('Voltar'), findsOneWidget);
      await conferir();
      await tester.enterText(
        find.byType(TextFormField).first,
        '123456@sempreuninassau.com.br',
      );
      await tocar('Enviar código');
      expect(find.byKey(const Key('reset-info')), findsOneWidget);
      await conferir();
      await tocar('Redefinir senha');
      expect(find.text('Informe os 6 dígitos do código.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      // No celular, o cabeçalho rola junto com a página.
      await tester.ensureVisible(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();
      await tocar('Voltar ao login');
      expect(find.textContaining('Bem-vindo'), findsOneWidget);
    });
  }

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
    await tester.tap(find.text('Adicionar usuário'));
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

  for (final largura in [360.0, 768.0, 1024.0, 1440.0]) {
    testWidgets('Usuários cabe em $largura, claro e escuro, a 130%', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await _abrirUsuarios(tester, largura: largura);
      final app = tester.element(find.byType(AppDataTable<UsuarioModel>));
      for (var i = 0; i < 2; i++) {
        expect(tester.takeException(), isNull);
        expect(find.textContaining('OD2026A'), findsOneWidget);
        expect(find.textContaining('Inativo'), findsOneWidget);
        // tabela só no computador
        expect(
          find.text('Identificação'),
          largura >= 1024 ? findsOneWidget : findsNothing,
        );
        await tester.ensureVisible(find.text('Adicionar usuário'));
        await tester.tap(find.text('Adicionar usuário'));
        await tester.pumpAndSettle();
        expect(
          find.byType(AlertDialog),
          largura < 600 ? findsNothing : findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Cancelar'));
        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();
        app.read<TemaViewModel>().toggle();
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('busca e filtros de Usuários', (tester) async {
    await _abrirUsuarios(tester);
    final busca = find.widgetWithText(
      AppSearchField,
      'Buscar por nome, e-mail ou matrícula',
    );
    for (final (termo, joao, paula) in [
      ('joao', 1, 0),
      ('PAULA@', 0, 1),
      ('od2026', 1, 0),
      ('ninguém', 0, 0),
      ('', 1, 1),
    ]) {
      await tester.enterText(busca, termo);
      await tester.pumpAndSettle();
      expect(find.textContaining('João Aluno'), findsNWidgets(joao));
      expect(find.text('Paula Professora'), findsNWidgets(paula));
    }
    await tester.tap(find.text('Professores'));
    await tester.pumpAndSettle();
    expect(find.textContaining('João Aluno'), findsNothing);
    expect(find.text('Paula Professora'), findsOneWidget);
    await tester.tap(find.text('Recepção'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhum usuário encontrado.'), findsOneWidget);
  });

  testWidgets('erro ao carregar Usuários permite tentar de novo', (
    tester,
  ) async {
    final adapter = await _abrirUsuarios(tester);
    adapter.usuariosFalham = true;
    await tester.tap(find.byTooltip('Atualizar usuários'));
    await tester.pumpAndSettle();
    expect(find.text('Paula Professora'), findsNothing);
    adapter.usuariosFalham = false;
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Paula Professora'), findsOneWidget);
  });

  testWidgets('desativar pede confirmação; ativar é direto', (tester) async {
    final adapter = await _abrirUsuarios(tester);
    Iterable<RequestOptions> status() =>
        adapter.requests.where((r) => r.method == 'PATCH');

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(status(), isEmpty);

    await _acao(tester, 'Desativar', 0);
    expect(find.text('Desativar usuário?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Desativar'));
    await tester.pumpAndSettle();
    expect(status().single.path, 'usuarios/7/status');
    expect(status().single.data, {'ativo': false});
    expect(find.text('Inativo'), findsNWidgets(2));

    await _acao(tester, 'Ativar', 1);
    expect(status().last.path, 'usuarios/8/status');
    expect(status().last.data, {'ativo': true});
    expect(find.text('Ativo'), findsOneWidget);
  });

  testWidgets('excluir continua no menu, com confirmação', (tester) async {
    final adapter = await _abrirUsuarios(tester);
    await _acao(tester, 'Excluir', 0);
    expect(adapter.requests.where((r) => r.method == 'DELETE'), isEmpty);
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await tester.pumpAndSettle();
    expect(
      adapter.requests.singleWhere((r) => r.method == 'DELETE').path,
      'usuarios/7',
    );
    expect(find.textContaining('João Aluno'), findsNothing);
  });

  testWidgets('redefinir senha usa a mesma chamada de edição', (tester) async {
    final adapter = await _abrirUsuarios(tester);
    await _acao(tester, 'Redefinir senha', 1);
    final campo = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(campo, 'curta');
    await tester.tap(find.text('Salvar senha'));
    await tester.pumpAndSettle();
    expect(find.text('Use pelo menos 8 caracteres.'), findsOneWidget);
    await tester.enterText(campo, 'novaSenha123');
    await tester.tap(find.text('Salvar senha'));
    await tester.pumpAndSettle();
    final put = adapter.requests.singleWhere((r) => r.method == 'PUT');
    expect(put.path, 'usuarios/8');
    expect(put.data, {
      'nome': 'Paula Professora',
      'email': 'paula@uninassau.edu.br',
      'perfil': 'PROFESSOR',
      'matricula': 'PROF-1',
      'senha': 'novaSenha123',
    });
    expect(find.text('Senha redefinida.'), findsOneWidget);
  });

  testWidgets('a matrícula só aparece para Aluno e não se perde', (
    tester,
  ) async {
    final adapter = await _abrirUsuarios(tester);
    await _acao(tester, 'Editar', 1);
    expect(find.byKey(const Key('campo-matricula')), findsNothing);
    expect(find.byKey(const Key('campo-senha')), findsNothing);
    await tester.tap(find.text('Salvar alterações'));
    await tester.pumpAndSettle();
    final put = adapter.requests.singleWhere((r) => r.method == 'PUT');
    expect(put.data['matricula'], 'PROF-1');
    expect(put.data.containsKey('senha'), isFalse);

    await _acao(tester, 'Editar', 0);
    expect(find.byKey(const Key('campo-matricula')), findsOneWidget);
  });
}

const _usuarios = <Map<String, Object?>>[
  {
    'id': 7,
    'nome': 'João Aluno de Albuquerque Cavalcanti',
    'email': 'joao.albuquerque@sempreuninassau.com.br',
    'matricula': 'OD2026A',
    'perfil': 'ALUNO',
    'ativo': true,
  },
  {
    'id': 8,
    'nome': 'Paula Professora',
    'email': 'paula@uninassau.edu.br',
    'matricula': 'PROF-1',
    'perfil': 'PROFESSOR',
    'ativo': false,
  },
];

Future<_FakeAdapter> _abrirUsuarios(
  WidgetTester tester, {
  double largura = 1440,
}) async {
  final adapter = _FakeAdapter(usuarios: _usuarios);
  await tester.pumpWidget(_app(adapter: adapter));
  await _loginAsAdmin(tester);
  tester.view.physicalSize = Size(largura, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpAndSettle();
  // o Início não entra nesta etapa
  tester.takeException();
  final item = find.byTooltip('Usuários');
  await tester.tap(
    item.evaluate().isEmpty ? find.text('Usuários').last : item.last,
  );
  await tester.pumpAndSettle();
  return adapter;
}

Future<void> _acao(WidgetTester tester, String nome, int linha) async {
  final menu = find.byTooltip('Mais ações').at(linha);
  await tester.ensureVisible(menu);
  await tester.tap(menu);
  await tester.pumpAndSettle();
  await tester.tap(find.text(nome).last);
  await tester.pumpAndSettle();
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
  await tester.ensureVisible(find.widgetWithText(FilledButton, 'Ativar conta'));
  await tester.tap(find.widgetWithText(FilledButton, 'Ativar conta'));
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
  _FakeAdapter({
    this.activationError,
    this.dashboardFails = false,
    this.usuarios = const [],
  });

  final List<Map<String, Object?>> usuarios;
  bool usuariosFalham = false;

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
      ('GET', 'usuarios') =>
        usuariosFalham ? (500, {'detail': 'erro'}) : (200, usuarios),
      ('PUT', final path) when path.startsWith('usuarios/') => (
        200,
        {
          ...options.data as Map,
          'id': int.parse(path.split('/')[1]),
          'ativo': true,
        },
      ),
      ('PATCH', final path) when path.endsWith('/status') => (
        200,
        {
          ...usuarios.firstWhere((u) => u['id'] == int.parse(path.split('/')[1])),
          ...options.data as Map,
        },
      ),
      ('DELETE', 'usuarios/7') => (200, const <String, Object>{}),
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
