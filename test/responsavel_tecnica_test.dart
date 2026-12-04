import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/core/network/api_client.dart';
import 'package:ondonto_uninassau/core/network/auth_token_store.dart';
import 'package:ondonto_uninassau/core/utils/perfil_nome.dart';
import 'package:ondonto_uninassau/main.dart';
import 'package:ondonto_uninassau/models/decisao_ficha_model.dart';
import 'package:ondonto_uninassau/models/usuario_model.dart';
import 'package:ondonto_uninassau/services/repositories/atendimento_repository.dart';
import 'package:ondonto_uninassau/services/repositories/autenticacao_repository.dart';
import 'package:ondonto_uninassau/services/repositories/equipe_repository.dart';
import 'package:ondonto_uninassau/services/repositories/paciente_repository.dart';
import 'package:ondonto_uninassau/services/repositories/professor_repository.dart';
import 'package:ondonto_uninassau/services/repositories/semiologia_repository.dart';
import 'package:ondonto_uninassau/ui/shell/app_destinations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('perfil', () {
    test('a API manda RESPONSAVEL_TECNICA (ou no masculino)', () {
      expect(
        PerfilUsuario.fromApi('RESPONSAVEL_TECNICA'),
        PerfilUsuario.responsavelTecnica,
      );
      expect(
        PerfilUsuario.fromApi('RESPONSAVEL_TECNICO'),
        PerfilUsuario.responsavelTecnica,
      );
      expect(
        nomePerfil(PerfilUsuario.responsavelTecnica),
        'Responsável Técnica',
      );
    });

    test('permissões de cada perfil', () {
      final rt = PerfilUsuario.responsavelTecnica;
      expect(
        [rt.revisaFichas, rt.editaCadastroPaciente, rt.excluiPaciente],
        [true, true, true],
      );
      expect(rt.gerenciaEquipe, isTrue);
      // ninguém mais exclui paciente pelo app, nem a Recepção
      for (final perfil in PerfilUsuario.values) {
        if (perfil == rt) continue;
        expect(perfil.excluiPaciente, isFalse, reason: perfil.name);
        expect(perfil.gerenciaEquipe, isFalse, reason: perfil.name);
      }
      expect(PerfilUsuario.professor.editaCadastroPaciente, isFalse);
      expect(PerfilUsuario.recepcao.editaCadastroPaciente, isTrue);
      expect(PerfilUsuario.recepcao.revisaFichas, isFalse);
    });

    test('navegação: início do professor, pacientes e equipe', () {
      expect(navFor(PerfilUsuario.responsavelTecnica), [
        AppDestination.inicio,
        AppDestination.revisoes,
        AppDestination.pacientes,
        AppDestination.equipe,
        AppDestination.perfil,
      ]);
    });

    test('a decisão mostra quem decidiu como Responsável Técnica', () {
      final decisao = DecisaoRegistradaModel.fromJson({
        'decisao': 'APROVADA',
        'professor_id': 5,
        'professor_nome': 'Helena',
        'professor_perfil': 'RESPONSAVEL_TECNICA',
        'criado_em': '2026-12-01T10:00:00',
      });
      expect(decisao.professorNome, 'Helena (Responsável Técnica)');
    });
  });

  group('lista de alunos ativos', () {
    test('usa GET /alunos quando existe', () async {
      final api = _Api();
      final alunos = await EquipeRepository(
        apiClient: _cliente(api),
      ).listAlunosAtivos();
      // a ordem por nome fica com a tela
      expect(alunos.map((a) => a.nome), ['Bruno Lima', 'Ana Aluna']);
      expect(api.caminhos, ['alunos']);
    });

    test('sem /alunos, usa /usuarios e confere perfil e situação', () async {
      final api = _Api()..comAlunos = false;
      final alunos = await EquipeRepository(
        apiClient: _cliente(api),
      ).listAlunosAtivos();
      // a conta inativa e a da Recepção ficam de fora
      expect(alunos.map((a) => a.nome), ['Ana Aluna']);
      expect(api.caminhos, ['alunos', 'usuarios']);
      expect(api.consultas.last, {'perfil': 'ALUNO', 'ativo': true});
    });

    test('sem nenhuma das duas liberada, fica indisponível', () async {
      final api = _Api()
        ..comAlunos = false
        ..comUsuarios = false;
      expect(
        EquipeRepository(apiClient: _cliente(api)).listAlunosAtivos(),
        throwsA(isA<RecursoIndisponivel>()),
      );
    });
  });

  testWidgets('início do professor com os atalhos de gestão', (tester) async {
    await _entrar(tester, _Api());
    expect(find.text('Gestão da clínica'), findsOneWidget);
    for (final destino in ['Revisões', 'Pacientes', 'Equipe']) {
      expect(find.text(destino), findsWidgets);
    }
    await tester.tap(find.text('Contas da Recepção'));
    await tester.pumpAndSettle();
    expect(find.text('Criar conta'), findsOneWidget);
  });

  testWidgets('pacientes: edita e exclui; a exclusão recusada avisa', (
    tester,
  ) async {
    final api = await _entrar(tester, _Api());
    await _abrir(tester, 'Pacientes');

    await _excluir(tester);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(api.requests.where((r) => r.method == 'DELETE'), isEmpty);

    await _excluir(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await tester.pumpAndSettle();
    expect(
      find.text('Paciente com atendimentos não pode ser excluído.'),
      findsOneWidget,
    );
    expect(find.text('Maria Souza'), findsOneWidget);

    api.recusarExclusao = false;
    await _excluir(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await tester.pumpAndSettle();
    expect(find.text('Maria Souza'), findsNothing);
  });

  testWidgets('equipe: alunos ativos, busca e conta da Recepção', (
    tester,
  ) async {
    final api = await _entrar(tester, _Api());
    await _abrir(tester, 'Equipe');
    expect(find.text('Alunos ativos · 2'), findsOneWidget);
    expect(find.text('Matrícula 20261'), findsOneWidget);
    expect(find.text('Rita Recepção'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'bru');
    await tester.pumpAndSettle();
    expect(find.text('Ana Aluna'), findsNothing);
    expect(find.text('Bruno Lima'), findsOneWidget);

    await tester.tap(find.text('Criar conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
    await tester.pumpAndSettle();
    expect(find.text('Informe o e-mail.'), findsOneWidget);

    final campos = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(campos.at(0), 'Sara Recepção');
    await tester.enterText(campos.at(1), 'sara@uninassau.edu.br');
    await tester.enterText(campos.at(2), 'senha-forte');
    api.recusarConta = true;
    await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'O servidor ainda não permite que a Responsável Técnica crie contas.',
      ),
      findsOneWidget,
    );

    api.recusarConta = false;
    await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Conta da Recepção criada.'), findsOneWidget);
    expect(find.text('Sara Recepção'), findsOneWidget);
    final pedido = api.requests.lastWhere((r) => r.method == 'POST');
    expect((pedido.data as Map)['perfil'], 'RECEPCAO');
  });

  testWidgets('equipe sem os endpoints: avisa e não deixa criar', (
    tester,
  ) async {
    final api = _Api()
      ..comAlunos = false
      ..comUsuarios = false;
    await _entrar(tester, api);
    await _abrir(tester, 'Equipe');
    expect(find.text('Ainda não disponível'), findsNWidgets(2));
    expect(find.text('Criar conta'), findsNothing);
  });
}

Future<void> _abrir(WidgetTester tester, String nome) async {
  final item = find.byTooltip(nome);
  await tester.tap(item.evaluate().isEmpty ? find.text(nome).last : item.last);
  await tester.pumpAndSettle();
}

Future<void> _excluir(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Mais ações').first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Excluir'));
  await tester.pumpAndSettle();
}

Future<_Api> _entrar(WidgetTester tester, _Api api) async {
  tester.view.physicalSize = const Size(1440, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cliente = _cliente(api);
  await tester.pumpWidget(
    MyApp(
      authRepository: AutenticacaoRepository(
        apiClient: cliente,
        tokenStore: AuthTokenStore(),
      ),
      patientRepository: PacienteRepository(apiClient: cliente),
      atendimentoRepository: AtendimentoRepository(apiClient: cliente),
      semiologiaRepository: SemiologiaRepository(apiClient: cliente),
      professorRepository: ProfessorRepository(apiClient: cliente),
    ),
  );
  await tester.enterText(
    find.byType(TextFormField).at(0),
    'helena@uninassau.edu.br',
  );
  await tester.enterText(find.byType(TextFormField).at(1), 'senha');
  final botao = find.widgetWithText(FilledButton, 'Entrar');
  await tester.ensureVisible(botao);
  await tester.tap(botao);
  await tester.pumpAndSettle();
  return api;
}

ApiClient _cliente(_Api api) => ApiClient(
  dio: Dio(BaseOptions(baseUrl: 'https://test.invalid/api/v1'))
    ..httpClientAdapter = api,
  tokenProvider: () async => null,
);

class _Api implements HttpClientAdapter {
  /// O servidor já tem `GET /alunos` e libera `GET /usuarios` à RT.
  bool comAlunos = true, comUsuarios = true;
  bool recusarExclusao = true, recusarConta = false;
  final requests = <RequestOptions>[];

  List<String> get caminhos => [
    for (final r in requests)
      if (r.path == 'alunos' || r.path == 'usuarios') r.path,
  ];
  List<Map<String, dynamic>> get consultas => [
    for (final r in requests)
      if (r.path == 'usuarios') r.queryParameters,
  ];

  static const _helena = {
    'id': 5,
    'nome': 'Helena Técnica',
    'email': 'helena@uninassau.edu.br',
    'perfil': 'RESPONSAVEL_TECNICA',
    'ativo': true,
  };

  final _recepcao = [
    {
      'id': 3,
      'nome': 'Rita Recepção',
      'email': 'rita@uninassau.edu.br',
      'perfil': 'RECEPCAO',
      'ativo': true,
    },
  ];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final perfil = options.queryParameters['perfil'];
    final (int status, Object body) = switch ((options.method, options.path)) {
      ('POST', 'auth/login') => (
        200,
        {'access_token': 'jwt', 'token_type': 'bearer', 'usuario': _helena},
      ),
      ('GET', 'usuarios/me') => (200, _helena),
      ('GET', 'fichas') => (200, const <Object>[]),
      ('GET', 'pacientes') => (
        200,
        [
          {'id': 1, 'prontuario_id': 12, 'nome_completo': 'Maria Souza'},
        ],
      ),
      ('DELETE', 'pacientes/1') =>
        recusarExclusao
            ? (
                409,
                {'detail': 'Paciente com atendimentos não pode ser excluído.'},
              )
            : (204, const <String, Object>{}),
      ('GET', 'alunos') =>
        comAlunos
            ? (
                200,
                [
                  {'id': 2, 'nome': 'Bruno Lima', 'matricula': '20262'},
                  {'id': 1, 'nome': 'Ana Aluna', 'matricula': '20261'},
                ],
              )
            : (404, {'detail': 'Not Found'}),
      ('GET', 'usuarios') when !comUsuarios => (403, {'detail': 'Proibido'}),
      ('GET', 'usuarios') when perfil == 'RECEPCAO' => (200, _recepcao),
      // servidor que ignora o filtro de perfil
      ('GET', 'usuarios') => (
        200,
        [
          {
            'id': 1,
            'nome': 'Ana Aluna',
            'email': 'ana@uninassau.edu.br',
            'perfil': 'ALUNO',
            'ativo': true,
          },
          {
            'id': 7,
            'nome': 'Eva Inativa',
            'email': 'eva@uninassau.edu.br',
            'perfil': 'ALUNO',
            'ativo': false,
          },
          ..._recepcao,
        ],
      ),
      ('POST', 'usuarios') =>
        recusarConta
            ? (403, {'detail': 'Seu perfil não tem permissão.'})
            : (
                201,
                {'id': 8, ...options.data as Map, 'ativo': true}
                  ..remove('senha'),
              ),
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
