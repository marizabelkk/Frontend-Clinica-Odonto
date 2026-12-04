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
import 'package:ondonto_uninassau/models/ficha_semiologia_model.dart';
import 'package:ondonto_uninassau/models/paciente_model.dart';
import 'package:ondonto_uninassau/views/atendimentos/revisao_ficha_aluno_view.dart';
import 'package:ondonto_uninassau/views/atendimentos/semiologia/formulario_semiologia_view.dart';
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

  final form = find.byType(FormularioSemiologiaView);
  final resumo = find.byType(RevisaoFichaAlunoView);
  Finder campo(String rotulo) => find.descendant(
    of: find.byWidgetPredicate((w) => w is AppTextField && w.label == rotulo),
    matching: find.byType(TextField),
  );
  Finder botao(String texto) => find.ancestor(
    of: find.text(texto),
    matching: find.bySubtype<ButtonStyleButton>(),
  );
  String valor(WidgetTester tester, String rotulo) =>
      tester.widget<TextField>(campo(rotulo)).controller!.text;

  Future<List<bool?>> abrir(
    WidgetTester tester,
    _Api api, {
    double largura = 390,
    String status = 'RASCUNHO',
    bool leitura = false,
    int dono = 4,
    int? destino,
    bool esperar = true,
  }) async {
    final retornos = <bool?>[];
    await entrar(tester, api, largura);
    await menu(tester, 'Pacientes');
    unawaited(
      Navigator.of(tester.element(find.text('Bruno Lima')))
          .push<bool>(
            MaterialPageRoute(
              builder: (_) => FormularioSemiologiaView(
                paciente: PacienteModel.fromJson(_paciente),
                atendimentoId: 50,
                ficha: FichaSemiologiaModel.fromJson({
                  'id': 60,
                  'atendimento_id': 50,
                  'status': status,
                  'versao': 1,
                  'aluno': {'id': dono},
                  'semiologia': {
                    'queixa_principal': 'Dor',
                    'especialidade_encaminhamento_id': destino,
                  },
                }),
                readOnly: leitura,
                teacherComment: status == 'CORRECAO_SOLICITADA'
                    ? 'Refazer o exame'
                    : null,
              ),
            ),
          )
          .then(retornos.add),
    );
    if (esperar) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
    return retornos;
  }

  Future<void> digitar(WidgetTester tester, String rotulo, String texto) async {
    await tester.ensureVisible(campo(rotulo));
    await tester.pumpAndSettle();
    await tester.enterText(campo(rotulo), texto);
    await tester.pump();
  }

  Future<void> voltar(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Voltar').last);
    await tester.pumpAndSettle();
  }

  for (final perfil in ['ALUNO', 'PROFESSOR']) {
    for (final largura in [360.0, 768.0, 1024.0, 1440.0, 1920.0]) {
      testWidgets('$perfil cabe em $largura, claro e escuro, a 130%', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final aluno = perfil == 'ALUNO';
        await abrir(
          tester,
          _Api(perfil),
          largura: largura,
          status: 'CORRECAO_SOLICITADA',
          leitura: !aluno,
        );
        final tema = tester.element(form).read<TemaViewModel>();
        Future<void> conferir() async {
          for (var i = 0; i < 2; i++) {
            expect(tester.takeException(), isNull);
            tema.toggle();
            await tester.pumpAndSettle();
          }
        }

        await conferir();
        expect(find.textContaining('***.***.***-01'), findsOneWidget);
        expect(find.textContaining('123.456.789'), findsNothing);
        expect(find.text('Observação do professor'), findsOneWidget);
        if (largura == 1920) {
          final area = tester.getRect(form);
          final card = tester.getRect(
            find.descendant(of: form, matching: find.byType(AppCard)).first,
          );
          expect(card.width, AppSpacing.maxContentWidth);
          expect(card.center.dx, moreOrLessEquals(area.center.dx, epsilon: 1));
        }
        expect(
          botao('Revisar e reenviar'),
          aluno ? findsOneWidget : findsNothing,
        );
        expect(
          find.textContaining('Corrigir ficha', findRichText: true),
          aluno ? findsOneWidget : findsNothing,
        );
        if (!aluno) return;
        // o pedido do professor continua visível no fim da ficha
        await tester.ensureVisible(campo('Observações gerais'));
        await tester.pumpAndSettle();
        expect(find.text('Refazer o exame').hitTestable(), findsOneWidget);
        await tocar(tester, botao('Revisar e reenviar'));
        expect(resumo, findsOneWidget);
        await conferir();
      });
    }
  }

  for (final (status, leitura, edita) in [
    ('RASCUNHO', false, true),
    ('CORRECAO_SOLICITADA', false, true),
    ('AGUARDANDO_APROVACAO', false, false),
    ('APROVADA', false, false),
    ('RASCUNHO', true, false),
  ]) {
    testWidgets('$status, só leitura: $leitura → edita: $edita', (
      tester,
    ) async {
      await abrir(tester, _Api(), status: status, leitura: leitura);
      final quando = edita ? findsOneWidget : findsNothing;
      expect(botao('Salvar rascunho'), quando);
      final corrige = status == 'CORRECAO_SOLICITADA';
      expect(
        botao(corrige ? 'Revisar e reenviar' : 'Revisar e enviar'),
        quando,
      );
      expect(find.text('Dor'), findsOneWidget);
      if (edita) return;
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Não informado'), findsWidgets);
      expect(find.text('36.5'), findsOneWidget);
      await voltar(tester);
      expect(form, findsNothing);
    });
  }

  testWidgets('salvar: toque duplo grava uma vez e vitais não se repetem', (
    tester,
  ) async {
    final api = _Api();
    await abrir(tester, api);
    await tester.tap(botao('Salvar rascunho'));
    await tester.tap(botao('Salvar rascunho'));
    await tester.pumpAndSettle();
    expect(api.total('PATCH fichas/60'), 1);
    expect(api.total(_postVitais), 0);
    expect(find.text('Rascunho salvo.'), findsOneWidget);

    await digitar(tester, 'Peso (kg)', '70,5');
    await tester.tap(botao('Salvar rascunho'));
    await tester.tap(botao('Salvar rascunho'));
    await tester.pumpAndSettle();
    await tocar(tester, botao('Salvar rascunho'));
    expect(api.total(_postVitais), 1);
    expect(api.corpos[_postVitais], {'peso': 70.5, 'temperatura': 36.5});
    expect(api.total('PATCH fichas/60'), 3);
    await voltar(tester);
    expect(form, findsNothing);
  });

  testWidgets('salvar envia os mesmos dados de antes', (tester) async {
    final api = _Api();
    await abrir(tester, api);
    await digitar(tester, 'Diagnóstico', '  Cárie ');
    await tocar(tester, botao('Salvar rascunho'));
    final enviado = api.corpos['PATCH fichas/60']! as Map;
    expect(
      enviado,
      const SemiologiaDraftModel(
        queixaPrincipal: 'Dor',
        historiaDoencaAtual: '',
        antecedentesFamiliares: '',
        medicamentosAlergias: '',
        habitosHistoriaOdontologica: '',
        observacoesGerais: '',
        diagnostico: 'Cárie',
        planoTratamento: '',
        necessitaEncaminhamento: false,
        motivoEncaminhamento: '',
      ).toJson(),
    );
  });

  testWidgets('erro ao salvar aparece e some ao tentar de novo', (
    tester,
  ) async {
    final api = _Api()..falhar.add('PATCH fichas/60');
    await abrir(tester, api);
    await tocar(tester, botao('Revisar e enviar'));
    expect(resumo, findsNothing);
    expect(find.text('Não foi possível salvar a ficha'), findsOneWidget);
    api.falhar.clear();
    await tocar(tester, botao('Salvar rascunho'));
    expect(find.text('Não foi possível salvar a ficha'), findsNothing);
  });

  testWidgets('erro ao salvar os sinais vitais não salva nem perde', (
    tester,
  ) async {
    final api = _Api()..falhar.add(_postVitais);
    await abrir(tester, api);
    await digitar(tester, 'Peso (kg)', '70');
    await tocar(tester, botao('Salvar rascunho'));
    expect(find.text('Não foi possível salvar a ficha'), findsOneWidget);
    expect(api.total('PATCH fichas/60'), 0);
    api.falhar.clear();
    await tocar(tester, botao('Salvar rascunho'));
    expect(api.total(_postVitais), 2);
    expect(api.total('PATCH fichas/60'), 1);
  });

  for (final status in ['RASCUNHO', 'CORRECAO_SOLICITADA']) {
    testWidgets('$status: revisar, erro, enviar uma vez', (tester) async {
      final api = _Api()..falhar.add(_enviar);
      final retornos = await abrir(tester, api, status: status);
      final corrige = status == 'CORRECAO_SOLICITADA';
      final enviar = corrige
          ? 'Reenviar para aprovação'
          : 'Enviar para aprovação';
      await tocar(
        tester,
        botao(corrige ? 'Revisar e reenviar' : 'Revisar e enviar'),
      );
      expect(api.total('PATCH fichas/60'), 1);
      expect(find.text('Temperatura: 36.5 °C'), findsOneWidget);
      expect(find.text('Dente 11, Vestibular: Cárie'), findsOneWidget);
      await tocar(tester, botao(enviar));
      expect(resumo, findsOneWidget);
      expect(find.text('Não foi possível enviar a ficha'), findsOneWidget);
      api.falhar.clear();
      await tester.tap(botao(enviar));
      await tester.tap(botao(enviar));
      await tester.pumpAndSettle();
      expect(api.total(_enviar), 2); // o erro e um envio
      expect(form, findsNothing);
      expect(retornos, [true]);
    });
  }

  for (final (dono, perfil, pode) in [
    (4, 'ALUNO', true),
    (9, 'ALUNO', false),
    (4, 'PROFESSOR', false),
  ]) {
    testWidgets('devolvida só leitura: $perfil, dono $dono, corrige: $pode', (
      tester,
    ) async {
      await abrir(
        tester,
        _Api(perfil),
        status: 'CORRECAO_SOLICITADA',
        leitura: true,
        dono: dono,
      );
      expect(find.byType(TextField), findsNothing);
      expect(botao('Corrigir ficha'), pode ? findsOneWidget : findsNothing);
      if (!pode) return;
      await tocar(tester, botao('Corrigir ficha'));
      expect(tester.takeException(), isNull);
      expect(botao('Revisar e reenviar'), findsOneWidget);
      expect(find.text('Refazer o exame'), findsOneWidget);
      await digitar(tester, 'Diagnóstico', 'Cárie');
      await voltar(tester);
      expect(find.text('Sair sem salvar?'), findsOneWidget);
    });
  }

  testWidgets('vitais em branco: confirma, desiste e depois apaga', (
    tester,
  ) async {
    final api = _Api();
    await abrir(tester, api, status: 'CORRECAO_SOLICITADA');
    await digitar(tester, 'Temperatura (°C)', '');
    await tocar(tester, botao('Salvar rascunho'));
    expect(find.text('Apagar os sinais vitais?'), findsOneWidget);
    await tocar(tester, find.text('Cancelar'));
    expect(valor(tester, 'Temperatura (°C)'), '36.5');
    expect(api.total(_apagarVital) + api.total('PATCH fichas/60'), 0);

    api.falhar.add(_apagarVital);
    await digitar(tester, 'Temperatura (°C)', '');
    await tocar(tester, botao('Salvar rascunho'));
    await tocar(tester, find.text('Apagar'));
    expect(find.text('Não foi possível salvar a ficha'), findsOneWidget);
    expect(api.total('PATCH fichas/60'), 0);

    api.falhar.clear();
    await tocar(tester, botao('Salvar rascunho'));
    await tocar(tester, find.text('Apagar'));
    expect(api.total(_apagarVital), 2);
    expect(api.total(_postVitais), 0);
    expect(find.text('Rascunho salvo.'), findsOneWidget);
    // já apagado: não pergunta de novo
    await tocar(tester, botao('Salvar rascunho'));
    expect(find.text('Apagar os sinais vitais?'), findsNothing);
    expect(api.total('PATCH fichas/60'), 2);

    // um valor novo depois de apagar é gravado
    await digitar(tester, 'Peso (kg)', '70');
    await tocar(tester, botao('Salvar rascunho'));
    expect(api.corpos[_postVitais], {'peso': 70});
  });

  testWidgets('cadastra medicamento pela ficha, sem enviar', (tester) async {
    final api = _Api();
    final retornos = await abrir(tester, api);
    expect(find.text('Látex'), findsOneWidget);
    await tocar(tester, find.byKey(const Key('adicionar-medicamento')));
    await digitar(tester, 'Nome do medicamento', 'Losartana');
    await tocar(tester, find.text('Salvar'));
    expect(api.total('POST pacientes/11/medicamentos'), 1);
    expect(api.total('GET pacientes/11/prontuario'), 2);
    expect(api.total('PATCH fichas/60'), 0);
    await voltar(tester);
    // nada da ficha ficou por salvar, e quem abriu recarrega
    expect(retornos, [true]);
  });

  testWidgets('só leitura não mostra o cadastro clínico', (tester) async {
    await abrir(tester, _Api(), status: 'APROVADA', leitura: true);
    expect(find.textContaining('Adicionar '), findsNothing);
  });

  testWidgets('retirar a especialidade envia vazio', (tester) async {
    final api = _Api();
    await abrir(tester, api, destino: 1);
    final lista = find.byType(DropdownButtonFormField<int?>);
    await tocar(tester, lista);
    await tester.tap(find.text('Não informada').last);
    await tester.pumpAndSettle();
    await tocar(tester, botao('Salvar rascunho'));
    expect(
      api.corpos['PATCH fichas/60'],
      containsPair('especialidade_encaminhamento_id', null),
    );
  });

  testWidgets('durante o envio o resumo não fecha', (tester) async {
    final api = _Api();
    final retornos = await abrir(tester, api);
    await tocar(tester, botao('Revisar e enviar'));
    final espera = Completer<void>();
    api.espera = espera.future;
    await tester.tap(botao('Enviar para aprovação'));
    await tester.pump();
    await voltar(tester);
    expect(resumo, findsOneWidget);
    espera.complete();
    await tester.pumpAndSettle();
    expect(retornos, [true]);
  });

  testWidgets('voltar e editar não envia', (tester) async {
    final api = _Api();
    await abrir(tester, api);
    await tocar(tester, botao('Revisar e enviar'));
    await tocar(tester, botao('Voltar e editar'));
    expect(form, findsOneWidget);
    expect(api.total(_enviar), 0);
  });

  testWidgets('sair sem mudanças não pergunta', (tester) async {
    final retornos = await abrir(tester, _Api());
    await voltar(tester);
    expect(form, findsNothing);
    expect(retornos, [null]);
  });

  testWidgets('sair com mudanças pergunta, inclusive no voltar do sistema', (
    tester,
  ) async {
    final api = _Api();
    await abrir(tester, api);
    await digitar(tester, 'Diagnóstico', 'Cárie');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Sair sem salvar?'), findsOneWidget);
    await tocar(tester, find.text('Continuar editando'));
    expect(valor(tester, 'Diagnóstico'), 'Cárie');
    await voltar(tester);
    await tocar(tester, find.text('Sair sem salvar'));
    expect(form, findsNothing);
    expect(api.total('PATCH fichas/60'), 0);
  });

  testWidgets('vitais que chegam tarde não apagam o que foi digitado', (
    tester,
  ) async {
    final espera = Completer<void>();
    final api = _Api()..esperaVitais = espera.future;
    await abrir(tester, api, esperar: false);
    await tester.ensureVisible(campo('Temperatura (°C)'));
    await tester.enterText(campo('Temperatura (°C)'), '38');
    espera.complete();
    await tester.pumpAndSettle();
    expect(valor(tester, 'Temperatura (°C)'), '38');
    await tocar(tester, botao('Salvar rascunho'));
    expect(api.corpos[_postVitais], {'temperatura': 38});
  });

  testWidgets('falha ao carregar vitais: avisa e tenta de novo', (
    tester,
  ) async {
    final api = _Api()..falhar.add(_getVitais);
    await abrir(tester, api);
    expect(
      find.text('Não foi possível carregar os sinais vitais'),
      findsOneWidget,
    );
    api.falhar.clear();
    await tocar(tester, find.text('Tentar novamente'));
    expect(valor(tester, 'Temperatura (°C)'), '36.5');
    expect(find.byType(AppErrorState), findsNothing);
  });

  testWidgets('só leitura com falha nos vitais não diz "Não informado"', (
    tester,
  ) async {
    await abrir(
      tester,
      _Api()..falhar.add(_getVitais),
      status: 'APROVADA',
      leitura: true,
    );
    expect(find.text('Peso (kg)'), findsNothing);
  });

  testWidgets('valor inválido em seção fechada abre a seção', (tester) async {
    final api = _Api();
    await abrir(tester, api);
    await digitar(tester, 'Peso (kg)', 'abc');
    await tocar(tester, find.text('5. Exame físico e sinais vitais'));
    expect(campo('Peso (kg)'), findsNothing);
    await tocar(tester, botao('Salvar rascunho'));
    expect(campo('Peso (kg)'), findsOneWidget);
    expect(find.text('Informe um valor numérico.'), findsOneWidget);
    expect(api.total(_postVitais) + api.total('PATCH fichas/60'), 0);
  });

  testWidgets('odontograma com falha nunca mostra dados antigos', (
    tester,
  ) async {
    final api = _Api();
    await abrir(tester, api);
    await tocar(tester, botao('Revisar e enviar'));
    await tocar(tester, botao('Voltar e editar'));
    api.falhar.add('GET prontuarios/111/odontograma');
    await tocar(tester, botao('Revisar e enviar'));
    expect(find.textContaining('carregar o odontograma'), findsOneWidget);
    expect(find.textContaining('Dente 11'), findsNothing);
  });

  testWidgets('ir para seção reabre e mostra o que está preenchido', (
    tester,
  ) async {
    await abrir(tester, _Api());
    await tocar(
      tester,
      find.text('1. Queixa principal e história da doença atual'),
    );
    await tocar(tester, find.text('Ir para seção'));
    expect(find.byIcon(Icons.check_circle_outline), findsNWidgets(2));
    expect(find.byIcon(Icons.radio_button_unchecked), findsNWidgets(4));
    await tester.tap(
      find.text('1. Queixa principal e história da doença atual').last,
    );
    await tester.pumpAndSettle();
    expect(campo('Queixa principal'), findsOneWidget);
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

const _getVitais = 'GET atendimentos/50/sinais-vitais';
const _postVitais = 'POST atendimentos/50/sinais-vitais';
const _enviar = 'PATCH fichas/60/submeter';

const _apagarVital = 'DELETE atendimentos/50/sinais-vitais/1';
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
  Future<void>? espera, esperaVitais;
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
    if (chave == _getVitais) await esperaVitais;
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
      _getVitais => (
        200,
        [
          {'id': 1, 'temperatura': 36.5},
        ],
      ),
      _apagarVital => (204, null),
      _postVitais => (201, <String, Object?>{}),
      'GET pacientes/11/prontuario' => (
        200,
        {
          'id': 111,
          'paciente_id': 11,
          'criado_em': '2026-11-30T23:10:00',
          'paciente': _paciente,
          'condicoes_medicas': <Object>[],
          'alergias': [
            {'id': 1, 'tipo': 'OUTRA', 'agente': 'Látex', 'ativa': true},
          ],
          'medicamentos': <Object>[],
          'atendimentos': <Object>[],
        },
      ),
      'POST pacientes/11/medicamentos' => (201, <String, Object?>{}),
      'PATCH fichas/60' => (200, <String, Object?>{}),
      _enviar => (200, {'status': 'AGUARDANDO_APROVACAO'}),
      'GET prontuarios/111/odontograma' => (
        200,
        {
          'registros': [
            {
              'id': 1,
              'atendimento_id': 50,
              'numero_dente': 11,
              'face': 'VESTIBULAR',
              'condicao_id': 2,
            },
            // de outro atendimento: fora do resumo desta ficha
            {
              'id': 2,
              'atendimento_id': 40,
              'numero_dente': 12,
              'face': 'MESIAL',
              'condicao_id': 2,
            },
          ],
        },
      ),
      'GET condicoes-odontologicas' => (
        200,
        [
          {'id': 2, 'codigo': 'C', 'nome': 'Cárie'},
        ],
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
