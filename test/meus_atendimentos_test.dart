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
import 'package:ondonto_uninassau/views/atendimentos/meus_atendimentos_view.dart';
import 'package:ondonto_uninassau/views/atendimentos/semiologia/formulario_semiologia_view.dart';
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
      find.descendant(of: find.byType(MeusAtendimentosView), matching: alvo);

  Future<void> abrir(WidgetTester tester, _Api api, double largura) async {
    await entrar(tester, api, largura);
    await menu(tester, 'Atendimentos');
  }

  Future<void> buscar(WidgetTester tester, String texto) async {
    await tester.enterText(naTela(find.byType(TextField)), texto);
    await tester.pumpAndSettle();
  }

  Future<void> aba(WidgetTester tester, String nome) => tocar(
    tester,
    naTela(
      find.descendant(of: find.byType(AppTabBar), matching: find.text(nome)),
    ),
  );

  Finder linha(String nome) => naTela(find.widgetWithText(AppListItem, nome));

  Future<void> acaoDoMenu(WidgetTester tester, String nome, String acao) async {
    await tocar(
      tester,
      find.descendant(of: linha(nome), matching: find.byType(AppMoreMenu)),
    );
    await tester.tap(find.text(acao));
    await tester.pumpAndSettle();
  }

  for (final largura in [360.0, 768.0, 1024.0, 1440.0, 1920.0]) {
    testWidgets('cabe em $largura, claro e escuro, a 130%', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await abrir(tester, _Api(), largura);
      final tema = tester
          .element(find.byType(MeusAtendimentosView))
          .read<TemaViewModel>();
      for (var i = 0; i < 2; i++) {
        expect(tester.takeException(), isNull);
        tema.toggle();
        await tester.pumpAndSettle();
      }
      expect(naTela(find.byTooltip('Voltar')), findsNothing);
      expect(naTela(find.text('Observação do professor')), findsOneWidget);
      expect(find.textContaining('12345678901'), findsNothing);
      expect(
        naTela(find.byTooltip('Atualizar')),
        largura >= 1024 ? findsOneWidget : findsNothing,
      );
      if (largura == 1920) {
        final area = tester.getRect(find.byType(MeusAtendimentosView));
        final card = tester.getRect(naTela(find.byType(AppCard)));
        expect(card.width, AppSpacing.maxContentWidth);
        expect(card.center.dx, moreOrLessEquals(area.center.dx, epsilon: 1));
      }
    });
  }

  testWidgets('cada status tem só as ações permitidas', (tester) async {
    await abrir(tester, _Api(), 390);
    AppListItem item(String nome) => tester.widget(linha(nome));
    String? acao(String nome) => (item(nome).action as IconButton?)?.tooltip;
    List<String> menus(String nome) => [
      for (final acao in item(nome).menu) acao.label,
    ];
    expect(acao('Rita'), 'Editar ficha');
    expect(menus('Rita'), ['Visualizar ficha', 'Excluir rascunho']);
    expect(acao('Ana'), 'Visualizar ficha');
    expect(menus('Ana'), ['Cancelar envio']);
    expect(acao('Caio'), isNull);
    expect(menus('Caio'), ['Visualizar ficha', 'Abrir prontuário']);
    expect(naTela(find.text('Corrigir ficha')), findsOneWidget);
    expect(acao('Paula'), 'Visualizar ficha');
    expect(menus('Paula'), isEmpty);
    expect(acao('Saulo'), isNull);
    expect(menus('Saulo'), ['Excluir atendimento']);
    expect(item('Saulo').status, isNull);
    expect(naTela(find.text('Cirurgia · Sem ficha')), findsOneWidget);
  });

  testWidgets('abas mostram o status certo; Todos inclui sem ficha', (
    tester,
  ) async {
    await abrir(tester, _Api(), 390);
    expect(naTela(find.byType(AppListItem)), findsNWidgets(5));
    for (final (nome, paciente) in [
      ('Rascunho', 'Rita'),
      ('Aguardando aprovação', 'Ana'),
      ('Correção solicitada', 'Caio'),
      ('Aprovadas', 'Paula'),
    ]) {
      await aba(tester, nome);
      expect(naTela(find.byType(AppListItem)), findsOneWidget);
      expect(linha(paciente), findsOneWidget);
    }
  });

  testWidgets('busca por nome, tipo, data, prontuário e CPF', (tester) async {
    await abrir(tester, _Api(), 390);
    for (final (texto, nome) in [
      ('rit', 'Rita'),
      ('cirurgia', 'Saulo'),
      ('05/11/2026', 'Saulo'),
      ('05/11/2026 1', 'Saulo'),
      ('05/11/2026 às 1', 'Saulo'),
      ('05/11/2026 · 1', 'Saulo'),
      ('000105', 'Saulo'),
      ('105', 'Saulo'),
      ('123.456.789-01', 'Rita'),
      ('12345678901', 'Rita'),
    ]) {
      await buscar(tester, texto);
      expect(naTela(find.byType(AppListItem)), findsOneWidget, reason: texto);
      expect(linha(nome), findsOneWidget);
    }
    await buscar(tester, '');
    expect(naTela(find.textContaining('05/11/2026 · ')), findsOneWidget);
    await buscar(tester, 'nada disso');
    expect(naTela(find.text('Nenhum atendimento encontrado')), findsOneWidget);
    await tocar(tester, naTela(find.byTooltip('Limpar busca')));
    expect(naTela(find.byType(AppListItem)), findsNWidgets(5));
  });

  for (final (largura, falha) in [
    (390.0, false),
    (1440.0, false),
    (390.0, true),
  ]) {
    testWidgets('abre o prontuário em $largura; sem pacientes: $falha', (
      tester,
    ) async {
      await abrir(tester, _Api()..falharPacientes = falha, largura);
      await tocar(tester, naTela(find.text('Ana')));
      expect(
        tester.widget<ProntuarioView>(find.byType(ProntuarioView)).pacienteId,
        12,
      );
    });
  }

  testWidgets('sem a lista de pacientes, a ficha não abre', (tester) async {
    final api = _Api()..falharPacientes = true;
    await abrir(tester, api, 390);
    await tocar(tester, naTela(find.byTooltip('Editar ficha')).first);
    expect(
      find.text('Não foi possível localizar o paciente desta ficha.'),
      findsOneWidget,
    );
    expect(api.chamadas.where((c) => c.contains('fichas/')), isEmpty);
  });

  testWidgets('corrigir e visualizar; só recarrega se mudou', (tester) async {
    final api = _Api();
    await abrir(tester, api, 390);
    FormularioSemiologiaView form() =>
        tester.widget(find.byType(FormularioSemiologiaView));
    Future<void> voltar(bool? mudou) async {
      Navigator.of(
        tester.element(find.byType(FormularioSemiologiaView)),
      ).pop(mudou);
      await tester.pumpAndSettle();
    }

    final antes = api.listas;
    await acaoDoMenu(tester, 'Caio', 'Visualizar ficha');
    expect(form().readOnly, isTrue);
    expect(form().teacherComment, 'Refazer o exame');
    await voltar(null);
    expect(api.listas, antes);

    await tocar(
      tester,
      find.descendant(of: linha('Caio'), matching: find.text('Corrigir ficha')),
    );
    expect(form().readOnly, isFalse);
    expect(form().atendimentoId, 3);
    await voltar(true);
    expect(api.listas, antes + 1);

    // tocar na linha também abre a correção
    await tocar(tester, naTela(find.text('Caio')));
    expect(form().readOnly, isFalse);
    await voltar(null);
    await acaoDoMenu(tester, 'Caio', 'Abrir prontuário');
    expect(find.byType(ProntuarioView), findsOneWidget);
  });

  testWidgets('toque duplo abre a ficha uma vez só', (tester) async {
    final api = _Api();
    await abrir(tester, api, 390);
    final espera = Completer<void>();
    api.espera = espera.future;
    final botao = naTela(find.byTooltip('Editar ficha')).first;
    await tester.ensureVisible(botao);
    await tester.tap(botao);
    await tester.tap(botao);
    await tester.pump();
    espera.complete();
    await tester.pumpAndSettle();
    expect(api.chamadas.where((c) => c == 'GET fichas/101'), hasLength(1));
    expect(find.byType(FormularioSemiologiaView), findsOneWidget);
  });

  for (final (status, conflita, aviso) in [
    ('RASCUNHO', false, 'Envio cancelado. A ficha voltou para Rascunho.'),
    (
      'CORRECAO_SOLICITADA',
      false,
      'Envio cancelado. A ficha voltou para Correção solicitada.',
    ),
    ('RASCUNHO', true, 'Um professor já decidiu sobre este envio.'),
  ]) {
    testWidgets('cancelar envio confirma e atualiza: $aviso', (tester) async {
      final api = _Api()
        ..voltaPara = status
        ..cancelarConflita = conflita;
      await abrir(tester, api, 390);
      const chamada = 'PATCH fichas/102/cancelar-envio';
      await acaoDoMenu(tester, 'Ana', 'Cancelar envio');
      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();
      expect(api.chamadas, isNot(contains(chamada)));
      final antes = api.listas;
      await acaoDoMenu(tester, 'Ana', 'Cancelar envio');
      await tester.tap(find.widgetWithText(FilledButton, 'Cancelar envio'));
      await tester.pumpAndSettle();
      expect(api.chamadas, contains(chamada));
      expect(api.listas, antes + 1);
      expect(find.text(aviso), findsOneWidget);
    });
  }

  testWidgets('excluir avisa que apaga o histórico', (tester) async {
    await abrir(tester, _Api(), 390);
    await acaoDoMenu(tester, 'Rita', 'Excluir rascunho');
    expect(
      find.textContaining('todo o seu histórico serão apagados'),
      findsOneWidget,
    );
  });

  for (final falha in [false, true]) {
    for (final (nome, acao, chamada) in [
      ('Rita', 'Excluir rascunho', 'DELETE fichas/101'),
      ('Saulo', 'Excluir atendimento', 'DELETE atendimentos/5'),
    ]) {
      testWidgets('$acao pede confirmação; erro: $falha', (tester) async {
        final api = _Api()..falharExclusao = falha;
        await abrir(tester, api, 390);
        await acaoDoMenu(tester, nome, acao);
        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();
        expect(api.chamadas, isNot(contains(chamada)));
        final antes = api.listas;
        await acaoDoMenu(tester, nome, acao);
        await tester.tap(find.text('Excluir'));
        await tester.pumpAndSettle();
        expect(api.chamadas, contains(chamada));
        expect(api.listas, falha ? antes : antes + 1);
        expect(find.byType(SnackBar), falha ? findsOneWidget : findsNothing);
      });
    }
  }

  for (final largura in [390.0, 1440.0]) {
    testWidgets('carregando, erro e falha ao atualizar em $largura', (
      tester,
    ) async {
      final api = _Api();
      await entrar(tester, api, largura);
      api.atendimentos = [];
      await menu(tester, 'Atendimentos');
      expect(
        naTela(find.text('Nenhum atendimento encontrado')),
        findsOneWidget,
      );
      api.falhar = true;
      Future<void> atualizar() async {
        if (largura > 1024) {
          await tester.tap(naTela(find.byTooltip('Atualizar')));
        } else {
          await tester.fling(
            naTela(find.byType(AppCard)),
            const Offset(0, 400),
            1000,
          );
        }
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
      }

      final espera = Completer<void>();
      api.espera = espera.future;
      await atualizar();
      expect(naTela(find.byType(AppListSkeleton)), findsOneWidget);
      espera.complete();
      await tester.pumpAndSettle();
      expect(
        find.text('Não foi possível carregar os atendimentos'),
        findsOneWidget,
      );
      api
        ..falhar = false
        ..atendimentos = _Api().atendimentos;
      await tocar(tester, naTela(find.text('Tentar novamente')));
      expect(naTela(find.text('Rita')), findsOneWidget);
      api.falhar = true;
      await atualizar();
      await tester.pumpAndSettle();
      expect(
        find.text('Não foi possível atualizar os atendimentos'),
        findsOneWidget,
      );
      expect(naTela(find.text('Rita')), findsOneWidget);
    });
  }

  testWidgets('mostra 50 por vez e busca em todos', (tester) async {
    final api = _Api()
      ..atendimentos = [
        for (var i = 1; i <= 60; i++) _atendimento(i, 'Pessoa $i', 'APROVADA'),
      ];
    await abrir(tester, api, 390);
    expect(naTela(find.byType(AppListItem)), findsNWidgets(50));
    await buscar(tester, 'pessoa 60');
    expect(linha('Pessoa 60'), findsOneWidget);
    await buscar(tester, '');
    await tocar(tester, naTela(find.text('Mostrar mais')));
    expect(naTela(find.byType(AppListItem)), findsNWidgets(60));
  });
}

Map<String, Object?> _atendimento(
  int id,
  String paciente,
  String? status, {
  String tipo = 'Semiologia',
}) => {
  'id': id,
  'prontuario_id': 100 + id,
  'especialidade_id': 1,
  'especialidade_nome': tipo,
  'aluno_id': 4,
  'paciente_id': 10 + id,
  'paciente_nome': paciente,
  'iniciado_em': '2026-11-${'${(id - 1) % 28 + 1}'.padLeft(2, '0')}T15:10:00',
  'ficha_id': status == null ? null : 100 + id,
  'status': status,
  'observacao_correcao': status == 'CORRECAO_SOLICITADA'
      ? 'Refazer o exame'
      : null,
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
  bool falhar = false, falharPacientes = false, falharExclusao = false;
  bool cancelarConflita = false;
  String voltaPara = 'RASCUNHO';
  Future<void>? espera;
  final List<String> chamadas = [];
  List<Map<String, Object?>> atendimentos = [
    _atendimento(1, 'Rita', 'RASCUNHO'),
    _atendimento(2, 'Ana', 'AGUARDANDO_APROVACAO'),
    _atendimento(3, 'Caio', 'CORRECAO_SOLICITADA'),
    _atendimento(4, 'Paula', 'APROVADA'),
    _atendimento(5, 'Saulo', null, tipo: 'Cirurgia'),
  ];

  int get listas => chamadas.where((c) => c == 'GET atendimentos/meus').length;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    const usuario = {
      'id': 4,
      'nome': 'Joana Silva',
      'email': 'a@x.br',
      'matricula': 'OD2026A',
      'perfil': 'ALUNO',
      'ativo': true,
    };
    final chave = '${options.method} ${options.path}';
    chamadas.add(chave);
    await espera;
    Map<String, Object?> ficha(int id, String status) => {
      'id': id,
      'atendimento_id': id - 100,
      'status': status,
      'versao': 1,
    };
    final (codigo, corpo) = switch (chave) {
      'POST auth/login' => (
        200,
        {'access_token': 'jwt', 'token_type': 'bearer', 'usuario': usuario},
      ),
      'GET usuarios/me' => (200, usuario),
      _ when falhar => (500, {'detail': 'erro'}),
      'GET pacientes' when !falharPacientes => (
        200,
        [
          for (final a in atendimentos)
            {
              'id': a['paciente_id'],
              'prontuario_id': a['prontuario_id'],
              'nome_completo': a['paciente_nome'],
              'cpf': a['id'] == 1 ? '12345678901' : '98765432100',
            },
        ],
      ),
      'GET atendimentos/meus' => (200, atendimentos),
      'GET fichas/101' => (200, ficha(101, 'RASCUNHO')),
      'GET fichas/103' => (200, ficha(103, 'CORRECAO_SOLICITADA')),
      'PATCH fichas/102/cancelar-envio' =>
        cancelarConflita
            ? (409, {'detail': 'Um professor já decidiu sobre este envio.'})
            : (200, {'id': 102, 'status': voltaPara}),
      'DELETE fichas/101' ||
      'DELETE atendimentos/5' when !falharExclusao => (204, null),
      final outra => (404, {'detail': 'não mapeado: $outra'}),
    };
    return ResponseBody.fromString(
      corpo == null ? '' : jsonEncode(corpo),
      codigo,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
