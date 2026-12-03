import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/core/network/api_client.dart';
import 'package:ondonto_uninassau/core/network/auth_token_store.dart';
import 'package:ondonto_uninassau/core/theme/app_theme.dart';
import 'package:ondonto_uninassau/main.dart';
import 'package:ondonto_uninassau/services/repositories/atendimento_repository.dart';
import 'package:ondonto_uninassau/services/repositories/autenticacao_repository.dart';
import 'package:ondonto_uninassau/services/repositories/paciente_repository.dart';
import 'package:ondonto_uninassau/services/repositories/professor_repository.dart';
import 'package:ondonto_uninassau/services/repositories/semiologia_repository.dart';
import 'package:ondonto_uninassau/ui/components/components.dart';
import 'package:ondonto_uninassau/view_models/tema_view_model.dart';
import 'package:ondonto_uninassau/views/atendimentos/iniciar_atendimento_view.dart';
import 'package:ondonto_uninassau/views/pacientes/buscar_paciente_view.dart';
import 'package:ondonto_uninassau/views/pacientes/cadastrar_paciente_view.dart';
import 'package:ondonto_uninassau/views/pacientes/prontuario/prontuario_view.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> entrar(WidgetTester tester, _Api api, double largura) async {
    await tester.pumpWidget(_app(api));
    await tester.enterText(find.byType(TextFormField).at(0), 'a@x.br');
    await tester.enterText(find.byType(TextFormField).at(1), 'senha');
    final entrar = find.widgetWithText(FilledButton, 'Entrar');
    await tester.ensureVisible(entrar);
    await tester.tap(entrar);
    await tester.pumpAndSettle();
    tester.view.physicalSize = Size(largura, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> menu(WidgetTester tester, String item) async {
    final dica = find.byTooltip(item);
    await tester.tap(
      dica.evaluate().isEmpty ? find.text(item).last : dica.last,
    );
    await tester.pumpAndSettle();
  }

  Finder naTela(Finder alvo) =>
      find.descendant(of: find.byType(BuscarPacienteView), matching: alvo);

  Future<void> digitar(WidgetTester tester, String texto) async {
    await tester.enterText(naTela(find.byType(TextField)), texto);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  for (final perfil in ['ALUNO', 'PROFESSOR']) {
    for (final largura in [360.0, 768.0, 1024.0, 1440.0, 1920.0]) {
      testWidgets('$perfil cabe em $largura, claro e escuro, a 130%', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await entrar(tester, _Api(perfil), largura);
        await menu(tester, 'Pacientes');
        final tema = tester
            .element(find.byType(BuscarPacienteView))
            .read<TemaViewModel>();
        for (var i = 0; i < 2; i++) {
          expect(tester.takeException(), isNull);
          tema.toggle();
          await tester.pumpAndSettle();
        }
        final aluno = perfil == 'ALUNO';
        expect(
          find.byTooltip('Editar paciente'),
          aluno ? findsWidgets : findsNothing,
        );
        expect(
          naTela(find.textContaining('Cadastrar')),
          aluno ? findsOneWidget : findsNothing,
        );
        // o CPF nunca aparece inteiro
        expect(find.textContaining('***.***.***-01'), findsWidgets);
        expect(find.textContaining('123.456'), findsNothing);
        expect(naTela(find.byTooltip('Voltar')), findsNothing);
        if (largura == 1920) {
          final area = tester.getRect(find.byType(BuscarPacienteView));
          final conteudo = tester.getRect(naTela(find.byType(AppCard)));
          expect(conteudo.width, AppSpacing.maxContentWidth);
          expect(
            conteudo.center.dx,
            moreOrLessEquals(area.center.dx, epsilon: 1),
          );
        }
      });
    }

    testWidgets('$perfil: tocar no paciente abre o prontuário', (tester) async {
      await entrar(tester, _Api(perfil), 390);
      await menu(tester, 'Pacientes');
      await tocar(tester, find.text('Bruno Lima'));
      expect(
        tester.widget<ProntuarioView>(find.byType(ProntuarioView)).pacienteId,
        11,
      );
    });

    testWidgets('$perfil: a busca do Início já abre pronta para digitar', (
      tester,
    ) async {
      await entrar(tester, _Api(perfil), 1440);
      await tester.tap(find.byType(AppSearchField).first);
      await tester.pumpAndSettle();
      final campo = tester.widget<EditableText>(
        naTela(find.byType(EditableText)),
      );
      expect(campo.focusNode.hasFocus, isTrue);
    });

    testWidgets('$perfil: lista vazia', (tester) async {
      await entrar(tester, _Api(perfil)..pacientes = [], 390);
      await menu(tester, 'Pacientes');
      expect(find.text('Nenhum paciente encontrado'), findsOneWidget);
      expect(
        find.text(
          perfil == 'ALUNO'
              ? 'Verifique os dados digitados ou cadastre um novo paciente.'
              : 'Verifique os dados digitados.',
        ),
        findsOneWidget,
      );
    });
  }

  testWidgets('buscar, limpar e ordenar', (tester) async {
    final api = _Api('ALUNO');
    await entrar(tester, api, 390);
    await menu(tester, 'Pacientes');
    await digitar(tester, 'ana');
    expect(api.buscas.last, {'busca': 'ana'});
    await digitar(tester, '123.456.789-01');
    expect(api.buscas.last, {'cpf': '12345678901'});
    await digitar(tester, '000008');
    expect(api.buscas.last, {'busca': '000008'});
    await tester.tap(find.byTooltip('Limpar busca'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(api.buscas.last, isEmpty);

    double y(String nome) => tester.getTopLeft(find.text(nome)).dy;
    expect(y('Bruno Lima'), lessThan(y('Ana Souza')));
    await tester.tap(find.byTooltip('Ordenar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nome A–Z').last);
    await tester.pumpAndSettle();
    expect(y('Ana Souza'), lessThan(y('Bruno Lima')));
  });

  for (final falha in [false, true]) {
    testWidgets('resposta atrasada não troca a busca nova; erro: $falha', (
      tester,
    ) async {
      final api = _Api('ALUNO');
      await entrar(tester, api, 390);
      await menu(tester, 'Pacientes');
      final lenta = Completer<void>();
      api.esperas['antiga'] = lenta.future;
      await digitar(tester, 'antiga');
      await digitar(tester, 'nova');
      api.falhar = falha;
      lenta.complete();
      await tester.pumpAndSettle();
      expect(find.text('Resultado nova'), findsOneWidget);
      expect(find.text('Resultado antiga'), findsNothing);
      expect(naTela(find.byType(AppErrorState)), findsNothing);
    });
  }

  testWidgets('carregando, erro e tentar de novo', (tester) async {
    final api = _Api('ALUNO');
    await entrar(tester, api, 390);
    final lenta = Completer<void>();
    api
      ..falhar = true
      ..esperas[''] = lenta.future;
    await menu(tester, 'Pacientes');
    expect(naTela(find.byType(AppListSkeleton)), findsOneWidget);
    lenta.complete();
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível carregar os pacientes'), findsOneWidget);
    api.falhar = false;
    await tocar(tester, naTela(find.text('Tentar novamente')));
    expect(find.text('Ana Souza'), findsOneWidget);
  });

  testWidgets('mostra 50 por vez', (tester) async {
    final api = _Api('ALUNO')
      ..pacientes = [for (var i = 1; i <= 60; i++) _paciente(i, 'Paciente $i')];
    await entrar(tester, api, 390);
    await menu(tester, 'Pacientes');
    expect(naTela(find.byType(AppListItem)), findsNWidgets(50));
    await tocar(tester, find.text('Mostrar mais'));
    expect(naTela(find.byType(AppListItem)), findsNWidgets(60));
    expect(find.text('Mostrar mais'), findsNothing);
  });

  testWidgets('editar e cadastrar abrem o formulário certo', (tester) async {
    await entrar(tester, _Api('ALUNO'), 390);
    await menu(tester, 'Pacientes');
    await tocar(tester, find.byTooltip('Editar paciente').first);
    CadastrarPacienteView form() =>
        tester.widget(find.byType(CadastrarPacienteView));
    expect(form().paciente?.pacienteId, 11);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    await tocar(tester, naTela(find.text('Cadastrar novo paciente')));
    expect(form().paciente, isNull);
  });

  for (final largura in [390.0, 1440.0]) {
    testWidgets('Novo atendimento escolhe o paciente em $largura', (
      tester,
    ) async {
      await entrar(tester, _Api('ALUNO'), largura);
      await menu(tester, 'Atendimentos');
      await tocar(tester, find.text('Novo atendimento').last);
      expect(find.textContaining('Escolher paciente'), findsOneWidget);
      expect(naTela(find.byTooltip('Voltar')), findsOneWidget);
      await tocar(tester, find.text('Bruno Lima'));
      final tela = tester.widget<IniciarAtendimentoView>(
        find.byType(IniciarAtendimentoView),
      );
      expect(tela.prontuarioId, 111);
    });
  }
}

Map<String, Object?> _paciente(int id, String nome) => {
  'id': id,
  'prontuario_id': 100 + id,
  'nome_completo': nome,
  'cpf': '12345678901',
  'data_nascimento': '1990-05-10',
  'celular': '83999990000',
};

Widget _app(_Api api) {
  final tokenStore = AuthTokenStore();
  final client = ApiClient(
    dio: Dio(BaseOptions(baseUrl: 'https://test.invalid/api/v1'))
      ..httpClientAdapter = api,
    tokenProvider: () async => tokenStore.accessToken,
  );
  return MyApp(
    authRepository: AutenticacaoRepository(
      apiClient: client,
      tokenStore: tokenStore,
    ),
    patientRepository: PacienteRepository(apiClient: client),
    atendimentoRepository: AtendimentoRepository(apiClient: client),
    semiologiaRepository: SemiologiaRepository(apiClient: client),
    professorRepository: ProfessorRepository(apiClient: client),
  );
}

class _Api implements HttpClientAdapter {
  _Api(this.perfil);

  final String perfil;
  bool falhar = false;
  final List<Map<String, Object?>> buscas = [];
  final Map<String, Future<void>> esperas = {};
  List<Object?> pacientes = [
    _paciente(11, 'Bruno Lima'),
    _paciente(10, 'Ana Souza'),
  ];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final usuario = {
      'id': 4,
      'nome': 'Joana Silva',
      'email': 'a@x.br',
      'matricula': 'OD2026A',
      'perfil': perfil,
      'ativo': true,
    };
    final chave = '${options.method} ${options.path}';
    final busca = options.queryParameters['busca'] as String? ?? '';
    if (chave == 'GET pacientes') {
      buscas.add(options.queryParameters);
      await esperas[busca];
    }
    final (codigo, corpo) = switch (chave) {
      'POST auth/login' => (
        200,
        {'access_token': 'jwt', 'token_type': 'bearer', 'usuario': usuario},
      ),
      'GET usuarios/me' => (200, usuario),
      _ when falhar => (500, {'detail': 'erro'}),
      'GET pacientes' when busca == 'antiga' || busca == 'nova' => (
        200,
        [_paciente(20, 'Resultado $busca')],
      ),
      'GET pacientes' => (200, pacientes),
      'GET atendimentos/meus' || 'GET fichas' => (200, <Object>[]),
      final outra => (404, {'detail': 'não mapeado: $outra'}),
    };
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
