import 'dart:async';
import 'dart:convert';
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
import 'package:ondonto_uninassau/ui/components/components.dart';
import 'package:ondonto_uninassau/view_models/tema_view_model.dart';
import 'package:ondonto_uninassau/views/atendimentos/iniciar_atendimento_view.dart';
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
      find.descendant(of: find.byType(IniciarAtendimentoView), matching: alvo);

  Future<void> abrir(WidgetTester tester, _Api api, double largura) async {
    await entrar(tester, api, largura);
    await menu(tester, 'Atendimentos');
    await tocar(tester, find.text('Novo atendimento').last);
    await tocar(tester, find.text('Bruno Lima'));
  }

  final semiologia = naTela(find.text('Semiologia'));

  for (final largura in [360.0, 768.0, 1024.0, 1440.0, 1920.0]) {
    testWidgets('cabe em $largura, claro e escuro, a 130%', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await abrir(tester, _Api(), largura);
      final tema = tester
          .element(find.byType(IniciarAtendimentoView))
          .read<TemaViewModel>();
      for (var i = 0; i < 2; i++) {
        expect(tester.takeException(), isNull);
        tema.toggle();
        await tester.pumpAndSettle();
      }
      expect(naTela(find.text('CPF ***.***.***-01')), findsOneWidget);
      expect(naTela(find.text('Código: 000111')), findsOneWidget);
      expect(naTela(find.text('Em breve')), findsNWidgets(3));
      if (largura == 1920) {
        final area = tester.getRect(find.byType(IniciarAtendimentoView));
        final card = tester.getRect(naTela(find.byType(AppCard)).first);
        expect(card.width, 760);
        expect(card.center.dx, moreOrLessEquals(area.center.dx, epsilon: 1));
      }
    });
  }

  testWidgets('as especialidades em breve não abrem nada', (tester) async {
    final api = _Api();
    await abrir(tester, api, 390);
    for (final item in tester.widgetList<AppListItem>(
      naTela(find.byType(AppListItem)),
    )) {
      expect(item.onTap == null, item.title != 'Semiologia');
    }
  });

  testWidgets('ver prontuário abre o paciente', (tester) async {
    await abrir(tester, _Api(), 390);
    await tocar(tester, naTela(find.text('Ver prontuário')));
    expect(
      tester.widget<ProntuarioView>(find.byType(ProntuarioView)).pacienteId,
      11,
    );
  });

  for (final enviou in [true, false]) {
    testWidgets('toque duplo cria uma ficha; ao voltar, enviada: $enviou', (
      tester,
    ) async {
      final api = _Api();
      await abrir(tester, api, 390);
      final antes = api.total('GET atendimentos/meus');
      await tester.ensureVisible(semiologia);
      await tester.tap(semiologia);
      await tester.tap(semiologia);
      await tester.pumpAndSettle();
      expect(api.total('POST atendimentos'), 1);
      expect(api.total('POST atendimentos/50/fichas/semiologia'), 1);
      final form = find.byType(FormularioSemiologiaView);
      expect(tester.widget<FormularioSemiologiaView>(form).atendimentoId, 50);
      Navigator.of(tester.element(form)).pop(enviou ? true : null);
      await tester.pumpAndSettle();
      expect(find.byType(IniciarAtendimentoView), findsNothing);
      expect(
        find.text('Rascunho salvo em Atendimentos.'),
        enviou ? findsNothing : findsOneWidget,
      );
      // uma para procurar rascunho, outra para atualizar a lista
      expect(api.total('GET atendimentos/meus'), antes + 2);
    });
  }

  Map<String, Object?> rascunho({
    int prontuario = 111,
    int especialidade = 1,
  }) => {
    'id': 40,
    'prontuario_id': prontuario,
    'especialidade_id': especialidade,
    'ficha_id': 70,
    'status': 'RASCUNHO',
    'iniciado_em': '2026-12-01T10:00:00',
  };

  testWidgets('com rascunho, continuar abre o mesmo e não cria outro', (
    tester,
  ) async {
    final api = _Api()..meus = [rascunho()];
    await abrir(tester, api, 390);
    await tocar(tester, semiologia);
    expect(find.text('Você já tem um rascunho'), findsOneWidget);
    expect(find.textContaining('iniciado em 01/12/2026'), findsOneWidget);
    await tocar(tester, find.text('Continuar rascunho'));
    final form = tester.widget<FormularioSemiologiaView>(
      find.byType(FormularioSemiologiaView),
    );
    expect(form.atendimentoId, 40);
    expect(form.ficha.id, 70);
    expect(api.total('POST atendimentos'), 0);
  });

  testWidgets('com rascunho, cancelar não cria nem abre nada', (tester) async {
    final api = _Api()..meus = [rascunho()];
    await abrir(tester, api, 390);
    await tocar(tester, semiologia);
    await tocar(tester, find.text('Cancelar'));
    expect(find.byType(FormularioSemiologiaView), findsNothing);
    expect(find.byType(IniciarAtendimentoView), findsOneWidget);
    expect(api.total('POST atendimentos'), 0);
  });

  testWidgets('rascunho de outro paciente ou de outra ficha não conta', (
    tester,
  ) async {
    final api = _Api()
      ..meus = [rascunho(prontuario: 999), rascunho(especialidade: 2)];
    await abrir(tester, api, 390);
    await tocar(tester, semiologia);
    expect(find.text('Você já tem um rascunho'), findsNothing);
    expect(find.byType(FormularioSemiologiaView), findsOneWidget);
    expect(api.total('POST atendimentos'), 1);
  });

  testWidgets('sem conseguir procurar rascunhos, não cria outro', (
    tester,
  ) async {
    final api = _Api()..falharMeus = true;
    await abrir(tester, api, 390);
    await tocar(tester, semiologia);
    expect(find.text('Não foi possível iniciar o atendimento'), findsOneWidget);
    expect(find.textContaining('já tem um rascunho'), findsOneWidget);
    expect(api.total('POST atendimentos'), 0);
  });

  testWidgets('se a API recusar por rascunho, desfaz o atendimento vazio', (
    tester,
  ) async {
    final api = _Api()..conflito = true;
    await abrir(tester, api, 390);
    await tocar(tester, semiologia);
    expect(
      find.text('Você já tem um rascunho de Semiologia deste paciente.'),
      findsOneWidget,
    );
    expect(api.total('DELETE atendimentos/50'), 1);
    expect(find.byType(FormularioSemiologiaView), findsNothing);
  });

  testWidgets('erro mantém o botão e repetir não cria outro atendimento', (
    tester,
  ) async {
    final api = _Api()..falharFicha = true;
    await abrir(tester, api, 390);
    await tocar(tester, semiologia);
    expect(find.text('Não foi possível iniciar o atendimento'), findsOneWidget);
    expect(semiologia, findsOneWidget);
    api.falharFicha = false;
    await tocar(tester, naTela(find.text('Tentar novamente')));
    expect(find.byType(FormularioSemiologiaView), findsOneWidget);
    expect(api.total('POST atendimentos'), 1);
  });

  testWidgets('o erro antigo some ao abrir a tela de novo', (tester) async {
    await abrir(tester, _Api()..falharFicha = true, 390);
    await tocar(tester, semiologia);
    await tester.tap(naTela(find.byTooltip('Voltar')));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Bruno Lima'));
    expect(find.byType(IniciarAtendimentoView), findsOneWidget);
    expect(naTela(find.byType(AppErrorState)), findsNothing);
  });

  testWidgets('carregando, erro e tentar de novo', (tester) async {
    final espera = Completer<void>();
    final api = _Api();
    await entrar(tester, api, 390);
    await menu(tester, 'Atendimentos');
    await tocar(tester, find.text('Novo atendimento').last);
    api
      ..falhar = true
      ..espera = espera.future;
    await tester.tap(find.text('Bruno Lima'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(naTela(find.byType(AppListSkeleton)), findsOneWidget);
    espera.complete();
    await tester.pumpAndSettle();
    expect(semiologia, findsNothing);
    api.falhar = false;
    await tocar(tester, naTela(find.text('Tentar novamente')));
    expect(semiologia, findsOneWidget);
  });

  testWidgets('Semiologia inativa', (tester) async {
    await abrir(tester, _Api()..ativa = false, 390);
    expect(find.text('Semiologia indisponível'), findsOneWidget);
    expect(semiologia, findsNothing);
  });

  testWidgets('paciente sem prontuário explica o motivo', (tester) async {
    await abrir(tester, _Api()..prontuario = null, 390);
    expect(find.text('Paciente sem prontuário'), findsOneWidget);
    expect(
      tester
          .widget<AppListItem>(
            naTela(find.widgetWithText(AppListItem, 'Semiologia')),
          )
          .onTap,
      isNull,
    );
  });
}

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
  bool falhar = false, falharFicha = false, ativa = true;
  bool falharMeus = false, conflito = false;
  List<Object?> meus = [];
  int? prontuario = 111;
  Future<void>? espera;
  final List<String> chamadas = [];

  int total(String chave) => chamadas.where((c) => c == chave).length;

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
    final (codigo, corpo) = switch (chave) {
      'POST auth/login' => (
        200,
        {'access_token': 'jwt', 'token_type': 'bearer', 'usuario': usuario},
      ),
      'GET usuarios/me' => (200, usuario),
      _ when falhar => (500, {'detail': 'erro'}),
      'GET pacientes' => (
        200,
        [
          {
            'id': 11,
            'prontuario_id': prontuario,
            'nome_completo': 'Bruno Lima',
            'cpf': '12345678901',
          },
        ],
      ),
      'GET atendimentos/meus' when falharMeus => (500, {'detail': 'erro'}),
      'GET atendimentos/meus' => (200, meus),
      'GET fichas/70' => (
        200,
        {'id': 70, 'atendimento_id': 40, 'status': 'RASCUNHO', 'versao': 1},
      ),
      'POST atendimentos/50/fichas/semiologia' when conflito => (
        409,
        {'detail': 'Você já tem um rascunho de Semiologia deste paciente.'},
      ),
      'DELETE atendimentos/50' => (200, <String, Object>{}),
      'GET especialidades' => (
        200,
        [
          {'id': 1, 'nome': 'Semiologia', 'ativo': ativa},
        ],
      ),
      'POST atendimentos' => (
        201,
        {'id': 50, 'prontuario_id': 111, 'especialidade_id': 1},
      ),
      'POST atendimentos/50/fichas/semiologia' when !falharFicha => (
        201,
        {'id': 60, 'atendimento_id': 50, 'status': 'RASCUNHO', 'versao': 1},
      ),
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
