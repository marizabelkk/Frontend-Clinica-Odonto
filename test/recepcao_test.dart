import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/core/network/api_client.dart';
import 'package:ondonto_uninassau/core/network/auth_token_store.dart';
import 'package:ondonto_uninassau/core/utils/paciente_formato.dart';
import 'package:ondonto_uninassau/main.dart';
import 'package:ondonto_uninassau/services/repositories/atendimento_repository.dart';
import 'package:ondonto_uninassau/services/repositories/autenticacao_repository.dart';
import 'package:ondonto_uninassau/services/repositories/paciente_repository.dart';
import 'package:ondonto_uninassau/services/repositories/professor_repository.dart';
import 'package:ondonto_uninassau/services/repositories/semiologia_repository.dart';
import 'package:ondonto_uninassau/ui/components/components.dart';
import 'package:ondonto_uninassau/view_models/paciente_view_model.dart';
import 'package:ondonto_uninassau/view_models/tema_view_model.dart';
import 'package:ondonto_uninassau/views/pacientes/widgets/campo_sexo.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('o CPF só mostra o final', () {
    expect(mascararCpf('12345678912'), '***.***.***-12');
    expect(mascararCpf('123.456.789-12'), '***.***.***-12');
    expect(mascararCpf('1234'), '***.***.***-**');
    expect(mascararCpf(null), 'Não informado');
  });

  test('número menor que CPF é buscado como código', () async {
    final adapter = _Adapter();
    final model = PacienteViewModel(
      repository: PacienteRepository(apiClient: _client(adapter)),
    );
    for (final (texto, parametros) in [
      ('000012', {'busca': '000012'}),
      ('123.456', {'busca': '123456'}),
      ('123.456.789-12', {'cpf': '12345678912'}),
      ('Maria', {'busca': 'Maria'}),
    ]) {
      await model.loadPatients(query: texto);
      expect(adapter.requests.last.queryParameters, parametros);
    }
  });

  for (final largura in [360.0, 768.0, 1024.0, 1440.0]) {
    testWidgets('Recepção cabe em $largura, claro e escuro, a 130%', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final adapter = await _entrar(tester, largura);
      final tema = tester
          .element(find.text('Acesso rápido'))
          .read<TemaViewModel>();
      for (var i = 0; i < 2; i++) {
        expect(tester.takeException(), isNull);
        expect(find.text('Olá, Rita!'), findsOneWidget);
        expect(find.text('Resumo'), findsOneWidget);
        expect(find.text('Cadastrados recentemente'), findsOneWidget);
        tema.toggle();
        await tester.pumpAndSettle();
      }
      await _pacientes(tester);
      for (var i = 0; i < 2; i++) {
        expect(tester.takeException(), isNull);
        expect(find.text('Maria Antonieta de Albuquerque'), findsOneWidget);
        expect(
          find.text('Telefone'),
          largura >= 1024 ? findsOneWidget : findsNothing,
        );
        expect(find.textContaining('***.***.***-12'), findsOneWidget);
        expect(find.textContaining('12345678912'), findsNothing);
        expect(find.textContaining('123.456.789-12'), findsNothing);
        tema.toggle();
        await tester.pumpAndSettle();
      }
      _semDadosClinicos(adapter);
    });
  }

  testWidgets('o Início mostra os números e os últimos cadastros', (
    tester,
  ) async {
    await _entrar(tester, 1440);
    AppKpiCard kpi(String nome) =>
        tester.widget(find.widgetWithText(AppKpiCard, nome));
    expect(kpi('Pacientes cadastrados').value, '7');
    expect(kpi('Cadastros hoje').value, '1');
    // só os 5 últimos, do mais novo para o mais antigo
    expect(find.text('Maria Antonieta de Albuquerque'), findsOneWidget);
    expect(find.text('Paciente 2'), findsOneWidget);
    expect(find.text('Paciente 6'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Paciente 2')).dy,
      lessThan(tester.getTopLeft(find.text('Paciente 3')).dy),
    );
  });

  testWidgets('no celular, o Início também mostra números e cadastros', (
    tester,
  ) async {
    await _entrar(tester, 390);
    AppKpiCard kpi(String nome) =>
        tester.widget(find.widgetWithText(AppKpiCard, nome));
    expect(kpi('Pacientes cadastrados').value, '7');
    expect(kpi('Cadastros hoje').value, '1');
    // números antes dos atalhos, um embaixo do outro
    expect(
      tester.getTopLeft(find.text('Resumo')).dy,
      lessThan(tester.getTopLeft(find.text('Acesso rápido')).dy),
    );
    await tester.scrollUntilVisible(
      find.text('Maria Antonieta de Albuquerque'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Prontuário 000012'), findsOneWidget);
  });

  testWidgets('no computador, números e atalhos dividem a mesma linha', (
    tester,
  ) async {
    await _entrar(tester, 1440);
    final numero = tester.getTopLeft(find.byType(AppKpiCard).first);
    final atalho = tester.getTopLeft(find.byType(AppQuickAction).last);
    expect(atalho.dy, numero.dy);
    expect(
      tester.getTopLeft(find.text('Acesso rápido')).dx,
      tester.getTopLeft(find.byType(AppQuickAction).first).dx,
    );
  });

  testWidgets('erro no Início permite tentar de novo', (tester) async {
    final adapter = await _entrar(tester, 1440, falhar: true);
    expect(find.text('—'), findsNWidgets(2));
    adapter.falhar = false;
    await tester.ensureVisible(find.text('Tentar novamente'));
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Paciente 2'), findsOneWidget);
  });

  for (final largura in [360.0, 768.0, 1440.0]) {
    testWidgets('a busca do Início abre Pacientes com foco em $largura', (
      tester,
    ) async {
      final adapter = await _entrar(tester, largura);
      // na primeira visita e também ao voltar
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byType(AppSearchField));
        await tester.pumpAndSettle();
        expect(find.text('Permissões da Recepção'), findsOneWidget);
        final campo = tester.widget<TextField>(
          find.descendant(
            of: find.byType(AppSearchField),
            matching: find.byType(TextField),
          ),
        );
        expect(campo.focusNode!.hasFocus, isTrue);
        await _menu(tester, 'Início');
      }
      await _pacientes(tester);
      await tester.enterText(find.byType(AppSearchField), '000012');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(adapter.requests.last.queryParameters, {'busca': '000012'});
      await tester.tap(find.byTooltip('Limpar busca'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(adapter.requests.last.queryParameters, isEmpty);
    });
  }

  testWidgets('tocar na linha edita o cadastro, sem dados clínicos', (
    tester,
  ) async {
    for (final largura in [1440.0, 360.0]) {
      final adapter = await _entrar(tester, largura);
      await _pacientes(tester);
      await tester.tap(find.text('Maria Antonieta de Albuquerque'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Editar paciente'), findsOneWidget);
      // na edição o CPF aparece completo
      expect(find.text('12345678912'), findsOneWidget);
      _semDadosClinicos(adapter);
      await tester.pumpWidget(const SizedBox());
      tester.view.reset();
    }
  });

  testWidgets('exclusão recusada avisa e mantém a lista', (tester) async {
    final adapter = await _entrar(tester, 1440);
    await _pacientes(tester);
    await _excluir(tester);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(adapter.requests.where((r) => r.method == 'DELETE'), isEmpty);

    await _excluir(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await tester.pumpAndSettle();
    expect(find.text('Tem atendimentos.'), findsOneWidget);
    expect(find.text('Maria Antonieta de Albuquerque'), findsOneWidget);
    expect(find.text('Não foi possível carregar os pacientes'), findsNothing);

    adapter.recusarExclusao = false;
    await _excluir(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await tester.pumpAndSettle();
    expect(find.text('Maria Antonieta de Albuquerque'), findsNothing);
  });

  testWidgets('lista longa aparece aos poucos', (tester) async {
    await _entrar(tester, 1440, extras: 60);
    await _pacientes(tester);
    expect(find.text('Paciente 60', skipOffstage: false), findsNothing);
    await tester.ensureVisible(find.text('Mostrar mais'));
    await tester.tap(find.text('Mostrar mais'));
    await tester.pumpAndSettle();
    expect(find.text('Paciente 60', skipOffstage: false), findsOneWidget);
    expect(find.text('Mostrar mais'), findsNothing);
  });

  for (final largura in [360.0, 768.0, 1024.0, 1440.0]) {
    testWidgets('formulário cabe em $largura, claro e escuro, a 130%', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final adapter = await _entrar(tester, largura);
      await _pacientes(tester);
      final tema = tester
          .element(find.text('Permissões da Recepção'))
          .read<TemaViewModel>();
      await tester.tap(find.textContaining(RegExp('Cadastrar (novo )?pac')));
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        expect(tester.takeException(), isNull);
        expect(find.byType(AppTextField), findsNWidgets(5));
        expect(find.byType(CampoSexo), findsOneWidget);
        expect(find.text('Responsável'), findsNothing);
        expect(find.text('Endereço'), findsNothing);
        final nome = tester.getTopLeft(find.text('Nome completo *'));
        final cpf = tester.getTopLeft(find.text('CPF *'));
        expect(nome.dy == cpf.dy, largura >= 1024);
        tema.toggle();
        await tester.pumpAndSettle();
      }
      // botão sempre visível; nada é enviado sem os obrigatórios
      await tester.tap(find.text('Cadastrar paciente').last);
      await tester.pumpAndSettle();
      for (final erro in [
        'Informe o nome completo.',
        'Informe o CPF.',
        'Informe a data de nascimento.',
        'Informe sexo/gênero.',
        'Informe o celular.',
      ]) {
        expect(find.text(erro), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      expect(
        adapter.requests.where(
          (r) => r.path == 'pacientes' && r.method == 'POST',
        ),
        isEmpty,
      );
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('Permissões da Recepção'), findsOneWidget);
    });
  }

  testWidgets('cadastro envia só os 6 campos', (tester) async {
    final adapter = await _entrar(tester, 1440);
    await _pacientes(tester);
    await tester.tap(find.text('Cadastrar paciente').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cadastrar paciente').last);
    await tester.pumpAndSettle();
    expect(find.text('Número e órgão emissor'), findsOneWidget);
    final campos = find.byType(TextFormField);
    for (final (i, texto) in [
      (0, 'Ana Lima'),
      (1, '111.222.333-44'),
      (2, 'RG1'),
      (4, '81911112222'),
    ]) {
      await tester.enterText(campos.at(i), texto);
    }
    expect(find.text('Selecione'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    for (final opcao in ['Feminino', 'Masculino', 'Outro']) {
      expect(find.text(opcao), findsOneWidget);
    }
    await tester.tap(find.text('Feminino'));
    await tester.pumpAndSettle();
    await tester.tap(campos.at(3));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Informe a data de nascimento.'), findsNothing);
    await tester.tap(find.text('Cadastrar paciente').last);
    await tester.pumpAndSettle();
    final hoje = DateTime.now();
    final nascimento = DateTime(hoje.year - 18, hoje.month, hoje.day);
    expect(
      adapter.requests
          .singleWhere((r) => r.method == 'POST' && r.path == 'pacientes')
          .data,
      {
        'nome_completo': 'Ana Lima',
        'cpf': '11122233344',
        'rg': 'RG1',
        'data_nascimento': nascimento.toIso8601String().substring(0, 10),
        'sexo': 'Feminino',
        'celular': '81911112222',
      },
    );
    expect(find.text('Paciente cadastrado com sucesso.'), findsOneWidget);
  });

  testWidgets('edição só exige o nome e envia os mesmos campos', (
    tester,
  ) async {
    final adapter = await _entrar(tester, 1440);
    await _pacientes(tester);
    await tester.tap(find.text('Maria Antonieta de Albuquerque'));
    await tester.pumpAndSettle();
    expect(find.text('Nome completo *'), findsOneWidget);
    for (final campo in [
      'CPF',
      'Data de nascimento',
      'Sexo/gênero',
      'Celular',
    ]) {
      expect(find.text('$campo *'), findsNothing);
    }
    await tester.tap(find.text('Salvar alterações'));
    await tester.pumpAndSettle();
    final put = adapter.requests.singleWhere((r) => r.method == 'PUT');
    expect(put.path, 'pacientes/1');
    expect(put.data, {
      'nome_completo': 'Maria Antonieta de Albuquerque',
      'cpf': '12345678912',
      'rg': null,
      'data_nascimento': '2008-09-10',
      'sexo': 'Feminino',
      'celular': '81999998888',
    });
    expect(find.text('Cadastro atualizado.'), findsOneWidget);
    _semDadosClinicos(adapter, editou: true);
  });

  testWidgets('cada erro fica só na sua tela', (tester) async {
    final adapter = await _entrar(tester, 1440);
    await _pacientes(tester);
    adapter.recusarSalvar = true;
    await tester.tap(find.text('Maria Antonieta de Albuquerque'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar alterações'));
    await tester.pumpAndSettle();
    expect(find.text('CPF já cadastrado no sistema.'), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('CPF já cadastrado no sistema.'), findsNothing);
    expect(find.text('Maria Antonieta de Albuquerque'), findsOneWidget);

    // erro da lista não entra no formulário e continua na lista
    adapter.falhar = true;
    await tester.enterText(find.byType(AppSearchField), 'Ana');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Tentar novamente'), findsOneWidget);
    await tester.tap(find.text('Cadastrar paciente').last);
    await tester.pumpAndSettle();
    expect(find.byType(AppNotice), findsNothing);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Tentar novamente'), findsOneWidget);
  });
}

void _semDadosClinicos(_Adapter adapter, {bool editou = false}) {
  final rotas = adapter.requests.map((r) => r.path).toSet();
  expect(
    rotas.difference({
      'auth/login',
      'usuarios/me',
      'pacientes',
      if (editou) 'pacientes/1',
    }),
    isEmpty,
  );
}

Future<void> _menu(WidgetTester tester, String nome) async {
  final item = find.byTooltip(nome);
  await tester.tap(item.evaluate().isEmpty ? find.text(nome).last : item.last);
  await tester.pumpAndSettle();
}

Future<void> _pacientes(WidgetTester tester) => _menu(tester, 'Pacientes');

Future<void> _excluir(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Mais ações').first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Excluir'));
  await tester.pumpAndSettle();
}

Future<_Adapter> _entrar(
  WidgetTester tester,
  double largura, {
  bool falhar = false,
  int extras = 6,
}) async {
  final adapter = _Adapter(extras: extras)..falhar = falhar;
  tester.view.physicalSize = Size(largura, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cliente = _client(adapter);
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
    'rita@uninassau.edu.br',
  );
  await tester.enterText(find.byType(TextFormField).at(1), 'senha');
  final botao = find.widgetWithText(FilledButton, 'Entrar');
  await tester.ensureVisible(botao);
  await tester.tap(botao);
  await tester.pumpAndSettle();
  return adapter;
}

ApiClient _client(_Adapter adapter) => ApiClient(
  dio: Dio(BaseOptions(baseUrl: 'https://test.invalid/api/v1'))
    ..httpClientAdapter = adapter,
  tokenProvider: () async => null,
);

class _Adapter implements HttpClientAdapter {
  _Adapter({this.extras = 6});

  final int extras;
  bool falhar = false, recusarExclusao = true, recusarSalvar = false;
  final List<RequestOptions> requests = [];

  static const _rita = {
    'id': 3,
    'nome': 'Rita Recepção',
    'email': 'rita@uninassau.edu.br',
    'perfil': 'RECEPCAO',
    'ativo': true,
  };

  List<Map<String, Object?>> get _lista => [
    {
      'id': 1,
      'prontuario_id': 12,
      'nome_completo': 'Maria Antonieta de Albuquerque',
      'cpf': '12345678912',
      'data_nascimento': '2008-09-10',
      'sexo': 'Feminino',
      'celular': '81999998888',
      'criado_em': DateTime.now().toUtc().toIso8601String().replaceFirst(
        'Z',
        '',
      ),
    },
    for (var i = 1; i <= extras; i++)
      {
        'id': 100 + i,
        'nome_completo': 'Paciente $i',
        'criado_em': DateTime.utc(
          2025,
          1,
          1,
        ).subtract(Duration(days: i)).toIso8601String().replaceFirst('Z', ''),
      },
  ];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final (int status, Object body) = switch ((options.method, options.path)) {
      ('POST', 'auth/login') => (
        200,
        {'access_token': 'jwt', 'token_type': 'bearer', 'usuario': _rita},
      ),
      ('GET', 'usuarios/me') => (200, _rita),
      ('GET', 'pacientes') =>
        falhar ? (500, {'detail': 'erro'}) : (200, _lista),
      ('POST', 'pacientes') || ('PUT', 'pacientes/1') =>
        recusarSalvar
            ? (409, {'detail': 'CPF já cadastrado no sistema.'})
            : (200, {..._lista.first, 'paciente_id': 1}),
      ('DELETE', _) =>
        recusarExclusao
            ? (409, {'detail': 'Tem atendimentos.'})
            : (200, const <String, Object>{}),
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
