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
import 'package:ondonto_uninassau/models/odontograma_model.dart';
import 'package:ondonto_uninassau/services/repositories/atendimento_repository.dart';
import 'package:ondonto_uninassau/services/repositories/autenticacao_repository.dart';
import 'package:ondonto_uninassau/services/repositories/paciente_repository.dart';
import 'package:ondonto_uninassau/services/repositories/professor_repository.dart';
import 'package:ondonto_uninassau/services/repositories/semiologia_repository.dart';
import 'package:ondonto_uninassau/ui/components/components.dart';
import 'package:ondonto_uninassau/view_models/tema_view_model.dart';
import 'package:ondonto_uninassau/views/odontograma/odontograma_view.dart';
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

  final tela = find.byType(OdontogramaView);
  Finder dente(int numero) => find.byKey(Key('dente-$numero'));
  final janela = find.byType(AlertDialog);
  final adicionar = find.byKey(const Key('odontograma-add'));

  Future<void> abrir(
    WidgetTester tester,
    _Api api, {
    double largura = 1440,
    bool edita = true,
    int prontuario = 111,
    bool esperar = true,
  }) async {
    if (find.byType(NavigationBar).evaluate().isEmpty &&
        find.text('Bruno Lima').evaluate().isEmpty) {
      await entrar(tester, api, largura);
      await menu(tester, 'Pacientes');
    }
    unawaited(
      Navigator.of(tester.element(find.text('Bruno Lima').first)).push<void>(
        MaterialPageRoute(
          builder: (_) => OdontogramaView(
            prontuarioId: prontuario,
            atendimentoId: edita ? 50 : null,
            canEdit: edita,
            pacienteNome: 'Bruno Lima',
          ),
        ),
      ),
    );
    if (esperar) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
  }

  Future<void> escolher(WidgetTester tester, Finder lista, String opcao) async {
    await tocar(tester, lista);
    await tester.tap(find.text(opcao).last);
    await tester.pumpAndSettle();
  }

  final condicao = find.byKey(const Key('odontograma-condicao'));

  for (final perfil in ['ALUNO', 'PROFESSOR']) {
    for (final largura in [360.0, 768.0, 1024.0, 1440.0, 1920.0]) {
      testWidgets('$perfil cabe em $largura, claro e escuro, a 130%', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final aluno = perfil == 'ALUNO';
        await abrir(tester, _Api(perfil), largura: largura, edita: aluno);
        final tema = tester.element(tela).read<TemaViewModel>();
        Future<void> conferir() async {
          for (var i = 0; i < 2; i++) {
            expect(tester.takeException(), isNull);
            tema.toggle();
            await tester.pumpAndSettle();
          }
        }

        await conferir();
        expect(
          tester.getSize(dente(11)).width,
          greaterThanOrEqualTo(largura < 1024 ? 44 : 32),
        );
        await tocar(tester, dente(11));
        await conferir();
        if (largura == 1920) {
          final area = tester.getRect(tela);
          final primeiro = tester.getRect(
            find.descendant(of: tela, matching: find.byType(AppCard)).first,
          );
          final ultimo = tester.getRect(
            find.descendant(of: tela, matching: find.byType(AppCard)).last,
          );
          expect(ultimo.right - primeiro.left, AppSpacing.maxContentWidth);
          expect(
            (ultimo.right + primeiro.left) / 2,
            moreOrLessEquals(area.center.dx, epsilon: 1),
          );
        }
        if (!aluno) return;
        await tocar(tester, adicionar);
        await conferir();
      });
    }
  }

  testWidgets('os 52 dentes são botões com o total de condições', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await abrir(tester, _Api());
    expect(
      find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('dente-'),
      ),
      findsNWidgets(52),
    );
    expect(
      find.bySemanticsLabel(
        'Dente 11, 2 condições, com marca sua, que você pode editar',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        'Dente 12, 1 condição, com marca sua, que você pode editar',
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Dente 85, sem condições'), findsOneWidget);
    semantica.dispose();
  });

  testWidgets('no celular, o dente da lista aparece no mapa', (tester) async {
    await abrir(tester, _Api(), largura: 360);
    expect(tester.getRect(dente(28)).left, greaterThan(360));
    final lista = find.byType(DropdownButtonFormField<int>);
    await tocar(tester, lista);
    await tester.scrollUntilVisible(
      find.text('Dente 28 · permanente').last,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tocar(tester, find.text('Dente 28 · permanente').last);
    expect(tester.getRect(dente(28)).right, lessThanOrEqualTo(360));
  });

  testWidgets('só altera o que é deste atendimento', (tester) async {
    await abrir(tester, _Api());
    await tocar(tester, dente(11));
    expect(find.text('Face: Vestibular'), findsOneWidget);
    expect(find.text('Face: Mesial'), findsOneWidget);
    expect(find.byTooltip('Editar condição'), findsOneWidget);
    expect(find.byTooltip('Excluir condição'), findsOneWidget);
    expect(find.text('Suas marcas, pode editar'), findsOneWidget);
    expect(find.text('De outros atendimentos, só leitura'), findsOneWidget);
    expect(adicionar, findsOneWidget);
    expect(find.textContaining(RegExp(r'2026 · \d\d:')), findsNWidgets(2));
  });

  for (final perfil in ['ALUNO', 'PROFESSOR']) {
    testWidgets('$perfil em consulta não altera nada', (tester) async {
      await abrir(tester, _Api(perfil), edita: false);
      await tocar(tester, dente(11));
      expect(find.text('Face: Vestibular'), findsOneWidget);
      expect(find.byTooltip('Editar condição'), findsNothing);
      expect(find.byTooltip('Excluir condição'), findsNothing);
      expect(adicionar, findsNothing);
      expect(find.textContaining('Somente consulta'), findsOneWidget);
    });
  }

  testWidgets('registrar: só ativas, toque duplo cria uma', (tester) async {
    final api = _Api();
    await abrir(tester, api);
    await tocar(tester, dente(16));
    await tocar(tester, adicionar);
    await tocar(tester, condicao);
    // só o nome na legenda, atrás da janela
    expect(find.text('Antiga'), findsOneWidget);
    await tester.tap(find.text('Implante').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('dente inteiro. Você'), findsOneWidget);
    await escolher(tester, condicao, 'Cárie');
    final salvar = find.widgetWithText(FilledButton, 'Salvar');
    final espera = Completer<void>();
    api.espera = espera.future;
    await tester.tap(salvar);
    await tester.tap(salvar);
    await tester.pump();
    expect(find.text('Salvando…'), findsOneWidget);
    espera.complete();
    await tester.pumpAndSettle();
    expect(api.total(_post), 1);
    expect(api.corpos[_post], {
      'numero_dente': 16,
      'face': 'OCLUSAL',
      'condicao_id': 2,
      'observacao': '',
    });
    expect(janela, findsNothing);
    expect(find.text('Condição registrada.'), findsOneWidget);
  });

  testWidgets('erro ao salvar mantém a janela e o texto', (tester) async {
    final api = _Api()..falhar.add(_post);
    await abrir(tester, api);
    await tocar(tester, dente(16));
    await tocar(tester, adicionar);
    await escolher(tester, condicao, 'Cárie');
    await escolher(
      tester,
      find.byType(DropdownButtonFormField<FaceDente>),
      'Mesial',
    );
    await tester.enterText(
      find.descendant(of: janela, matching: find.byType(TextField)),
      'Profunda',
    );
    await tocar(tester, find.text('Salvar'));
    expect(find.text('Não foi possível salvar a condição'), findsOneWidget);
    expect(find.text('Profunda'), findsOneWidget);
    api.falhar.clear();
    await tocar(tester, find.text('Salvar'));
    expect(janela, findsNothing);
    expect(api.total(_post), 2);
  });

  testWidgets('salvou, mas a lista falhou: avisa e não deixa repetir', (
    tester,
  ) async {
    final api = _Api();
    await abrir(tester, api);
    await tocar(tester, dente(11));
    await tocar(tester, adicionar);
    await escolher(tester, condicao, 'Cárie');
    await escolher(
      tester,
      find.byType(DropdownButtonFormField<FaceDente>),
      'Mesial',
    );
    api.falhar.add(_lista);
    await tocar(tester, find.text('Salvar'));
    expect(janela, findsNothing);
    expect(find.textContaining('A alteração foi salva'), findsOneWidget);
    IconButton editar() => tester.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(Icons.edit_outlined),
        matching: find.byType(IconButton),
      ),
    );
    expect(editar().onPressed, isNull);
    api.falhar.clear();
    await tocar(tester, find.widgetWithText(OutlinedButton, 'Atualizar'));
    expect(find.textContaining('A alteração foi salva'), findsNothing);
    expect(editar().onPressed, isNotNull);
    expect(api.total(_post), 1);
  });

  testWidgets('editar mantém a condição inativa já escolhida', (tester) async {
    final api = _Api();
    await abrir(tester, api);
    await tocar(tester, dente(12));
    await tocar(tester, find.byTooltip('Editar condição'));
    expect(
      find.descendant(of: janela, matching: find.text('Antiga')),
      findsOneWidget,
    );
    await tester.enterText(
      find.descendant(of: janela, matching: find.byType(TextField)),
      'Nova',
    );
    await tocar(tester, find.text('Salvar'));
    expect(api.corpos['PUT atendimentos/50/odontograma/registros/3'], {
      'numero_dente': 12,
      'face': 'DISTAL',
      'condicao_id': 9,
      'observacao': 'Nova',
    });
  });

  testWidgets('fechar a janela só pergunta se algo mudou', (tester) async {
    await abrir(tester, _Api());
    await tocar(tester, dente(16));
    await tocar(tester, adicionar);
    await tocar(tester, find.text('Cancelar'));
    expect(janela, findsNothing);
    await tocar(tester, adicionar);
    await escolher(tester, condicao, 'Cárie');
    await tester.tapAt(const Offset(5, 5)); // fora da janela
    await tester.pumpAndSettle();
    expect(find.text('Sair sem salvar?'), findsOneWidget);
    await tocar(tester, find.text('Continuar editando'));
    expect(janela, findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Sair sem salvar'));
    expect(janela, findsNothing);
    expect(tela, findsOneWidget);
  });

  testWidgets('excluir confirma; erro não apaga a tela', (tester) async {
    const excluir = 'DELETE atendimentos/50/odontograma/registros/1';
    final api = _Api()..falhar.add(excluir);
    await abrir(tester, api);
    await tocar(tester, dente(11));
    await tocar(tester, find.byTooltip('Excluir condição'));
    await tocar(tester, find.text('Cancelar'));
    expect(api.total(excluir), 0);
    for (final total in [1, 2]) {
      await tocar(tester, find.byTooltip('Excluir condição'));
      expect(find.byType(AppDangerButton), findsOneWidget);
      await tocar(tester, find.text('Excluir'));
      expect(api.total(excluir), total);
      expect(
        find.text('Condição excluída.'),
        total == 1 ? findsNothing : findsOneWidget,
      );
      expect(dente(11), findsOneWidget);
      api.falhar.clear();
    }
  });

  testWidgets('carregando, erro e tentar de novo', (tester) async {
    final espera = Completer<void>();
    final api = _Api()..falhar.add(_lista);
    await entrar(tester, api, 1440);
    await menu(tester, 'Pacientes');
    api.espera = espera.future;
    await abrir(tester, api, esperar: false);
    expect(find.byType(AppListSkeleton), findsOneWidget);
    espera.complete();
    await tester.pumpAndSettle();
    expect(dente(11), findsNothing);
    api.falhar.clear();
    await tocar(tester, find.text('Tentar novamente'));
    expect(dente(11), findsOneWidget);
  });

  testWidgets('atualizar mantém o dente, mesmo com erro', (tester) async {
    final api = _Api();
    await abrir(tester, api);
    await tocar(tester, dente(11));
    api.falhar.add(_lista);
    await tocar(tester, find.byTooltip('Atualizar'));
    expect(
      find.text('Não foi possível atualizar o odontograma'),
      findsOneWidget,
    );
    expect(find.text('Face: Vestibular'), findsOneWidget);
    api.falhar.clear();
    await tocar(tester, find.byTooltip('Atualizar'));
    expect(find.text('Face: Vestibular'), findsOneWidget);
    expect(find.text('Não foi possível atualizar o odontograma'), findsNothing);
  });

  testWidgets('resposta atrasada de outro paciente é ignorada', (tester) async {
    final espera = Completer<void>();
    final api = _Api()..esperaLista = espera.future;
    await abrir(tester, api, esperar: false);
    await tester.tap(find.byTooltip('Voltar').last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await abrir(tester, api, prontuario: 222);
    espera.complete();
    await tester.pumpAndSettle();
    await tocar(tester, dente(11));
    expect(
      find.text('Nenhuma condição registrada neste dente.'),
      findsOneWidget,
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

const _lista = 'GET prontuarios/111/odontograma';
const _post = 'POST atendimentos/50/odontograma/registros';

const _paciente = {
  'id': 11,
  'prontuario_id': 111,
  'nome_completo': 'Bruno Lima',
  'cpf': '12345678901',
  'data_nascimento': '1990-05-10',
};

class _Api implements HttpClientAdapter {
  _Api([this.perfil = 'ALUNO']);

  final String perfil;
  final Set<String> falhar = {};
  Future<void>? espera, esperaLista;
  final List<String> chamadas = [];
  final Map<String, Object?> corpos = {};

  int total(String chave) => chamadas.where((c) => c == chave).length;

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
    chamadas.add(chave);
    corpos[chave] = options.data;
    await espera;
    if (chave == _lista) await esperaLista;
    final (codigo, corpo) = switch (chave) {
      'POST auth/login' => (
        200,
        {'access_token': 'jwt', 'token_type': 'bearer', 'usuario': usuario},
      ),
      'GET usuarios/me' => (200, usuario),
      _ when falhar.contains(chave) => (500, {'detail': 'erro'}),
      'GET pacientes' => (200, [_paciente]),
      'GET atendimentos/meus' || 'GET fichas' => (200, <Object>[]),
      'GET especialidades' => (
        200,
        [
          {'id': 1, 'nome': 'Semiologia', 'ativo': true},
        ],
      ),
      _lista => (
        200,
        {
          'registros': [
            for (final (id, atendimento, dente, face, condicao) in [
              (1, 50, 11, 'VESTIBULAR', 2),
              (2, 40, 11, 'MESIAL', 2),
              (3, 50, 12, 'DISTAL', 9),
            ])
              {
                'id': id,
                'atendimento_id': atendimento,
                'numero_dente': dente,
                'face': face,
                'condicao_id': condicao,
                'registrado_por': 4,
                'registrado_em': '2026-11-30T23:10:00',
              },
          ],
        },
      ),
      'GET prontuarios/222/odontograma' => (200, {'registros': <Object>[]}),
      'GET condicoes-odontologicas' => (
        200,
        [
          {'id': 2, 'codigo': 'CARIE', 'nome': 'Cárie', 'ativo': true},
          {'id': 7, 'codigo': 'IMPLANTE', 'nome': 'Implante', 'ativo': true},
          {'id': 9, 'codigo': 'ANTIGA', 'nome': 'Antiga', 'ativo': false},
        ],
      ),
      _post || 'PUT atendimentos/50/odontograma/registros/3' => (
        200,
        {
          'id': 8,
          'atendimento_id': 50,
          'numero_dente': 16,
          'face': 'OCLUSAL',
          'condicao_id': 2,
        },
      ),
      'DELETE atendimentos/50/odontograma/registros/1' => (204, null),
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
