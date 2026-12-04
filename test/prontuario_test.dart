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
import 'package:ondonto_uninassau/views/atendimentos/semiologia/formulario_semiologia_view.dart';
import 'package:ondonto_uninassau/views/odontograma/odontograma_view.dart';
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
      find.descendant(of: find.byType(ProntuarioView), matching: alvo);

  Future<void> abrir(WidgetTester tester, _Api api, double largura) async {
    await entrar(tester, api, largura);
    await menu(tester, 'Pacientes');
    await tocar(tester, find.text('Bruno Lima'));
  }

  Finder aba(String nome) => naTela(
    find.descendant(
      of: find.byType(AppTabBar),
      matching: find.textContaining(RegExp(nome.replaceAll(' ', r'\s'))),
    ),
  );

  for (final perfil in ['ALUNO', 'PROFESSOR']) {
    for (final largura in [360.0, 768.0, 1024.0, 1440.0, 1920.0]) {
      testWidgets('$perfil cabe em $largura, claro e escuro, a 130%', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await abrir(tester, _Api(perfil), largura);
        await tocar(tester, naTela(find.text('Ver mais')));
        final tema = tester
            .element(find.byType(ProntuarioView))
            .read<TemaViewModel>();
        for (final nome in [
          'Resumo',
          'Avaliação inicial',
          'Atendimentos',
          'Odontogramas',
          'Documentos',
        ]) {
          await tocar(tester, aba(nome));
          for (var i = 0; i < 2; i++) {
            expect(tester.takeException(), isNull);
            tema.toggle();
            await tester.pumpAndSettle();
          }
        }
        expect(find.textContaining('123.456.789'), findsNothing);
        if (largura == 1920) {
          final area = tester.getRect(find.byType(ProntuarioView));
          final card = tester.getRect(naTela(find.byType(AppCard)).first);
          expect(card.width, AppSpacing.maxContentWidth);
          expect(card.center.dx, moreOrLessEquals(area.center.dx, epsilon: 1));
        }
      });
    }

    testWidgets('$perfil: permissões', (tester) async {
      await abrir(tester, _Api(perfil), 1440);
      final aluno = perfil == 'ALUNO';
      Matcher se(bool v) => v ? findsOneWidget : findsNothing;
      expect(naTela(find.byTooltip('Editar paciente')), se(aluno));
      // cabeçalho do prontuário: '1234567' formatado
      expect(naTela(find.text('RG 1.234.567')), findsOneWidget);
      await tocar(tester, aba('Atendimentos'));
      // rascunho não aparece para o professor; o resto, sim
      expect(naTela(find.byType(AppListItem)), findsNWidgets(aluno ? 5 : 4));
      expect(naTela(find.text('Rascunho')), se(aluno));
      expect(naTela(find.text('Novo atendimento')), se(aluno));
      // só as fichas próprias em rascunho ou correção
      expect(
        naTela(find.byTooltip('Editar ficha')),
        aluno ? findsOneWidget : findsNothing,
      );
      expect(naTela(find.text('Corrigir ficha')), se(aluno));
      expect(
        naTela(find.byType(AppMoreMenu)),
        aluno ? findsNWidgets(3) : findsNothing,
      );
      // de outro aluno, o aluno só vê a aprovada
      VoidCallback? toque(String nome) => tester
          .widget<AppListItem>(naTela(find.widgetWithText(AppListItem, nome)))
          .onTap;
      expect(toque('Cirurgia') != null, !aluno);
      expect(toque('Prótese') != null, isTrue);
      expect(toque('Dentística'), isNull);
      expect(naTela(find.text('Refazer o exame')), findsOneWidget);
      expect(
        naTela(find.textContaining(RegExp(r'2026 · \d\d:'))),
        findsWidgets,
      );
      await tocar(tester, aba('Avaliação inicial'));
      expect(naTela(find.text('Nova avaliação inicial')), se(aluno));
    });

    testWidgets('$perfil: odontograma', (tester) async {
      await abrir(tester, _Api(perfil), 390);
      await tocar(tester, aba('Odontogramas'));
      await tocar(tester, naTela(find.text('Abrir odontograma')));
      expect(find.byType(OdontogramaView), findsWidgets);
    });

    testWidgets('$perfil: tocar na linha abre a ficha só para leitura', (
      tester,
    ) async {
      await abrir(tester, _Api(perfil), 1440);
      await tocar(tester, aba('Atendimentos'));
      await tocar(tester, naTela(find.text('Prótese')));
      final tela = tester.widget<FormularioSemiologiaView>(
        find.byType(FormularioSemiologiaView),
      );
      expect(tela.readOnly, isTrue);
      expect(tela.atendimentoId, 4);
      // o RG só com números aparece formatado também na ficha
      expect(
        find.descendant(
          of: find.byType(FormularioSemiologiaView),
          matching: find.textContaining('RG 1.234.567'),
        ),
        findsOneWidget,
      );
    });
  }

  testWidgets('resumo mostra todas as alergias e expande o resto', (
    tester,
  ) async {
    await abrir(tester, _Api('ALUNO'), 390);
    for (final a in ['Látex', 'Dipirona', 'Penicilina']) {
      expect(naTela(find.text(a)), findsOneWidget);
    }
    expect(naTela(find.text('Alergia antiga')), findsNothing);
    expect(naTela(find.text('Asma')), findsNothing);
    expect(naTela(find.text('+1')), findsOneWidget);
    expect(
      naTela(find.text('Nada cadastrado aqui. Confira também as fichas.')),
      findsOneWidget,
    );
    await tocar(tester, naTela(find.text('Ver tudo')));
    expect(naTela(find.text('Asma')), findsOneWidget);
    await tocar(tester, naTela(find.text('Ver mais')));
    expect(naTela(find.text('Dentista')), findsOneWidget);
  });

  testWidgets('resumo mostra o que foi escrito nas fichas', (tester) async {
    await abrir(tester, _Api('PROFESSOR'), 390);
    expect(naTela(find.text('Alergia a dipirona')), findsOneWidget);
    expect(naTela(find.text('Usa losartana')), findsOneWidget);
    expect(naTela(find.text('Ainda não aprovado')), findsOneWidget);
    expect(
      naTela(find.textContaining('Na ficha de 04/12/2026 · Ana · Aprovada')),
      findsOneWidget,
    );
    expect(naTela(find.text('Nega alergias')), findsNothing);
    await tocar(tester, naTela(find.text('Ver fichas anteriores (1)')));
    expect(naTela(find.text('Nega alergias')), findsOneWidget);
    // quem não é aluno só consulta
    expect(naTela(find.textContaining('Adicionar ')), findsNothing);
    expect(naTela(find.byTooltip('Mais ações')), findsNothing);
  });

  for (final largura in [360.0, 1440.0]) {
    testWidgets('aluno adiciona, edita e retira alergia em $largura', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final api = _Api('ALUNO');
      await abrir(tester, api, largura);
      const criar = 'POST pacientes/11/alergias';
      final nome = find.descendant(
        of: find.byWidgetPredicate(
          (w) => w is AppTextField && w.label == 'Alergia a',
        ),
        matching: find.byType(TextField),
      );
      await tocar(tester, naTela(find.byKey(const Key('adicionar-alergia'))));
      await tocar(tester, find.text('Salvar'));
      expect(find.text('Escreva pelo menos 2 letras.'), findsOneWidget);
      expect(find.text('Escolha o tipo.'), findsOneWidget);
      await tester.enterText(nome, ' dipirona ');
      await tocar(tester, find.byKey(const Key('clinico-tipo')));
      await tester.tap(find.text('Medicamento').last);
      await tester.pumpAndSettle();
      await tocar(tester, find.text('Salvar'));
      expect(
        find.text('Já está cadastrado para este paciente.'),
        findsOneWidget,
      );
      await tester.enterText(nome, 'Nimesulida');
      api.falharClinico = true;
      await tocar(tester, find.text('Salvar'));
      expect(find.text('Não foi possível salvar'), findsOneWidget);
      expect(tester.takeException(), isNull);
      api.falharClinico = false;
      final antes = api.prontuarios;
      await tester.tap(find.text('Salvar'));
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(api.corpos[criar], {
        'tipo': 'MEDICAMENTO',
        'agente': 'Nimesulida',
        'reacao': '',
      });
      expect(api.chamadas.where((c) => c == criar), hasLength(2)); // 1 erro
      expect(api.prontuarios, antes + 1);
      expect(find.text('Salvo no prontuário.'), findsOneWidget);

      Future<void> acao(String texto) async {
        final linha = find.ancestor(
          of: naTela(find.text('Látex')),
          matching: find.byType(Row),
        );
        await tocar(
          tester,
          find.descendant(of: linha.first, matching: find.byType(AppMoreMenu)),
        );
        await tester.tap(find.text(texto));
        await tester.pumpAndSettle();
      }

      await acao('Editar');
      await tester.enterText(nome, 'Látex natural');
      await tocar(tester, find.text('Cancelar'));
      expect(find.text('Sair sem salvar?'), findsOneWidget);
      await tocar(tester, find.text('Continuar editando'));
      await tocar(tester, find.text('Salvar'));
      expect(
        api.corpos['PUT pacientes/11/alergias/1'],
        containsPair('agente', 'Látex natural'),
      );
      await acao('Retirar');
      await tocar(tester, find.text('Cancelar'));
      expect(api.chamadas, isNot(contains('DELETE pacientes/11/alergias/1')));
      await acao('Retirar');
      await tester.tap(find.widgetWithText(FilledButton, 'Retirar'));
      await tester.pumpAndSettle();
      expect(api.chamadas, contains('DELETE pacientes/11/alergias/1'));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('aluno adiciona medicamento e condição', (tester) async {
    final api = _Api('ALUNO');
    await abrir(tester, api, 1440);
    await tocar(tester, naTela(find.byKey(const Key('adicionar-medicamento'))));
    await tester.enterText(
      find.descendant(
        of: find.byWidgetPredicate(
          (w) => w is AppTextField && w.label == 'Nome do medicamento',
        ),
        matching: find.byType(TextField),
      ),
      'Losartana',
    );
    await tocar(tester, find.text('Salvar'));
    expect(
      api.corpos['POST pacientes/11/medicamentos'],
      containsPair('nome', 'Losartana'),
    );
    await tocar(tester, naTela(find.byKey(const Key('adicionar-condicao'))));
    await tocar(tester, find.byKey(const Key('clinico-condicao')));
    expect(find.text('Epilepsia'), findsWidgets);
    await tester.tap(find.text('Epilepsia').last);
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Salvar'));
    expect(api.corpos['POST pacientes/11/condicoes-medicas'], {
      'condicao_id': 9,
      'observacao': '',
    });
  });

  for (final (perfil, dono, edita) in [
    ('ALUNO', 4, true),
    ('ALUNO', 9, null), // ficha devolvida de outro aluno: nem abre
    ('PROFESSOR', 4, false),
  ]) {
    testWidgets('ficha devolvida: $perfil, dono $dono, edita $edita', (
      tester,
    ) async {
      final api = _Api(perfil)
        ..atendimentos = [
          _atendimento(2, 'Cirurgia', 'CORRECAO_SOLICITADA', aluno: dono),
        ];
      await abrir(tester, api, 390);
      await tocar(tester, aba('Atendimentos'));
      expect(
        naTela(find.text('Corrigir ficha')),
        edita == true ? findsOneWidget : findsNothing,
      );
      await tocar(tester, naTela(find.text('Cirurgia')));
      final tela = find.byType(FormularioSemiologiaView);
      if (edita == null) {
        expect(tela, findsNothing);
        return;
      }
      expect(tester.widget<FormularioSemiologiaView>(tela).readOnly, !edita);
      expect(
        find.text('Corrigir ficha'),
        edita ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets('editar abre a ficha e a aba continua a mesma ao voltar', (
    tester,
  ) async {
    final api = _Api('ALUNO');
    await abrir(tester, api, 1440);
    await tocar(tester, aba('Atendimentos'));
    await tocar(tester, naTela(find.byTooltip('Editar ficha')).first);
    final tela = find.byType(FormularioSemiologiaView);
    expect(tester.widget<FormularioSemiologiaView>(tela).readOnly, isFalse);
    final pedidos = api.prontuarios;
    Navigator.of(tester.element(tela)).pop(true);
    await tester.pumpAndSettle();
    expect(api.prontuarios, pedidos + 1);
    expect(naTela(find.text('Avaliação inicial (Semiologia)')), findsNothing);
    expect(naTela(find.text('Histórico de atendimentos')), findsOneWidget);
  });

  for (final falha in [false, true]) {
    testWidgets('excluir pede confirmação; erro: $falha', (tester) async {
      final api = _Api('ALUNO');
      await abrir(tester, api, 1440);
      await tocar(tester, aba('Atendimentos'));
      Future<void> excluir(String botao) async {
        await tocar(tester, naTela(find.byType(AppMoreMenu)).first);
        await tester.tap(find.text('Excluir rascunho'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(botao));
        await tester.pumpAndSettle();
      }

      await excluir('Cancelar');
      expect(api.chamadas.where((c) => c.startsWith('DELETE')), isEmpty);
      api.falharExclusao = falha;
      await excluir('Excluir');
      expect(api.chamadas, contains('DELETE fichas/101'));
      expect(find.byType(SnackBar), falha ? findsOneWidget : findsNothing);
      expect(naTela(find.text('Histórico de atendimentos')), findsOneWidget);
    });
  }

  testWidgets('toque duplo cria só uma avaliação', (tester) async {
    final api = _Api('ALUNO');
    final espera = Completer<void>();
    await abrir(tester, api, 1440);
    await tocar(tester, aba('Avaliação inicial'));
    api.espera = espera.future;
    final botao = naTela(find.text('Nova avaliação inicial'));
    await tester.ensureVisible(botao);
    await tester.tap(botao);
    await tester.tap(botao);
    await tester.pump();
    await tester.tap(botao);
    espera.complete();
    await tester.pumpAndSettle();
    expect(api.chamadas.where((c) => c == 'GET especialidades'), hasLength(1));
    expect(api.chamadas.where((c) => c == 'POST atendimentos'), hasLength(1));
  });

  testWidgets('com rascunho, a nova avaliação oferece continuar', (
    tester,
  ) async {
    final api = _Api('ALUNO')
      ..criar = true
      ..meus = [
        {
          'id': 1,
          'prontuario_id': 111,
          'especialidade_id': 1,
          'ficha_id': 101,
          'status': 'RASCUNHO',
        },
      ];
    await abrir(tester, api, 1440);
    await tocar(tester, aba('Avaliação inicial'));
    await tocar(tester, naTela(find.text('Nova avaliação inicial')));
    expect(find.text('Você já tem um rascunho'), findsOneWidget);
    await tocar(tester, find.text('Continuar rascunho'));
    final form = tester.widget<FormularioSemiologiaView>(
      find.byType(FormularioSemiologiaView),
    );
    expect(form.ficha.id, 101);
    expect(api.chamadas.where((c) => c == 'POST atendimentos'), isEmpty);
  });

  testWidgets('avaliação nova não enviada aparece no prontuário', (
    tester,
  ) async {
    final api = _Api('ALUNO')..criar = true;
    await abrir(tester, api, 1440);
    await tocar(tester, aba('Avaliação inicial'));
    await tocar(tester, naTela(find.text('Nova avaliação inicial')));
    expect(find.byType(FormularioSemiologiaView), findsOneWidget);
    final antes = api.prontuarios;
    await tester.tap(find.byTooltip('Voltar').last);
    await tester.pumpAndSettle();
    expect(find.byType(FormularioSemiologiaView), findsNothing);
    expect(api.prontuarios, antes + 1);
    expect(api.chamadas.where((c) => c == 'POST atendimentos'), hasLength(1));
  });

  testWidgets('editar paciente e novo atendimento abrem a tela certa', (
    tester,
  ) async {
    await abrir(tester, _Api('ALUNO'), 1440);
    await tocar(tester, naTela(find.byTooltip('Editar paciente')));
    expect(
      tester
          .widget<CadastrarPacienteView>(find.byType(CadastrarPacienteView))
          .paciente
          ?.pacienteId,
      11,
    );
    await tester.tap(find.byTooltip('Voltar').last);
    await tester.pumpAndSettle();
    await tocar(tester, naTela(find.text('Novo atendimento')));
    expect(
      tester
          .widget<IniciarAtendimentoView>(find.byType(IniciarAtendimentoView))
          .prontuarioId,
      111,
    );
  });

  testWidgets('carregando, erro, tentar de novo e sem atendimentos', (
    tester,
  ) async {
    final espera = Completer<void>();
    final api = _Api('ALUNO')..atendimentos = [];
    await entrar(tester, api, 390);
    await menu(tester, 'Pacientes');
    api.espera = espera.future;
    api.falharProntuario = true;
    await tester.tap(find.text('Bruno Lima'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(naTela(find.byType(AppListSkeleton)), findsOneWidget);
    espera.complete();
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível carregar o prontuário'), findsOneWidget);
    api.falharProntuario = false;
    await tocar(tester, naTela(find.text('Tentar novamente')));
    expect(naTela(find.text('Nenhum atendimento')), findsOneWidget);
  });

  testWidgets('no celular, puxar a tela atualiza em qualquer aba', (
    tester,
  ) async {
    final api = _Api('ALUNO');
    await abrir(tester, api, 390);
    await tocar(tester, aba('Odontogramas'));
    final pedidos = api.prontuarios;
    await tester.fling(
      naTela(find.text('Abrir odontograma')),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(api.prontuarios, pedidos + 1);
    expect(naTela(find.text('Abrir odontograma')), findsOneWidget);
  });
}

Map<String, Object?> _atendimento(
  int id,
  String especialidade,
  String? status, {
  int aluno = 4,
}) => {
  'id': id,
  'especialidade_id': id,
  'especialidade_nome': especialidade,
  'aluno_id': aluno,
  'aluno_nome': 'Joana Silva',
  'iniciado_em': '2026-11-30T23:10:00',
  'ficha_id': status == null ? null : 100 + id,
  'status': status,
  'observacao_correcao': status == 'CORRECAO_SOLICITADA'
      ? 'Refazer o exame'
      : null,
};

const _paciente = {
  'id': 11,
  'prontuario_id': 111,
  'nome_completo': 'Bruno Lima',
  'cpf': '12345678901',
  'rg': '1234567',
  'sexo': 'Masculino',
  'data_nascimento': '1990-05-10',
  'celular': '83999990000',
  'profissao': 'Dentista',
  'endereco': 'Rua das Flores, 100',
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
  bool falharProntuario = false, falharExclusao = false, criar = false;
  Future<void>? espera;
  bool falharClinico = false;
  final List<String> chamadas = [];
  final Map<String, Object?> corpos = {};
  List<Object?> meus = [];
  List<Object?> atendimentos = [
    _atendimento(1, 'Semiologia', 'RASCUNHO'),
    _atendimento(2, 'Semiologia', 'CORRECAO_SOLICITADA'),
    _atendimento(3, 'Cirurgia', 'AGUARDANDO_APROVACAO', aluno: 9),
    _atendimento(4, 'Prótese', 'APROVADA', aluno: 9),
    _atendimento(5, 'Dentística', null),
  ];

  int get prontuarios =>
      chamadas.where((c) => c.endsWith('/prontuario')).length;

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
      'GET pacientes' => (200, [_paciente]),
      'GET atendimentos/meus' => (200, meus),
      'GET fichas' => (200, <Object>[]),
      'GET fichas/101' => (200, ficha(101, 'RASCUNHO')),
      'GET fichas/102' => (200, ficha(102, 'CORRECAO_SOLICITADA')),
      'GET fichas/104' => (200, ficha(104, 'APROVADA')),
      'POST atendimentos' when criar => (
        201,
        {'id': 6, 'prontuario_id': 111, 'especialidade_id': 1},
      ),
      'POST atendimentos/6/fichas/semiologia' => (201, ficha(106, 'RASCUNHO')),
      'DELETE fichas/101' when !falharExclusao => (204, null),
      'GET especialidades' => (
        200,
        [
          {'id': 1, 'nome': 'Semiologia', 'ativa': true, 'ativo': true},
        ],
      ),
      'GET pacientes/11/prontuario' when !falharProntuario => (
        200,
        {
          'id': 111,
          'paciente_id': 11,
          'criado_em': '2026-11-30T23:10:00',
          'paciente': _paciente,
          'condicoes_medicas': [
            for (final nome in ['Diabetes', 'Hipertensão', 'Asma'])
              {
                'ativo': true,
                'condicao': {'id': 1, 'nome': nome},
              },
          ],
          'alergias': [
            for (final (i, nome) in ['Látex', 'Dipirona', 'Penicilina'].indexed)
              {'id': i + 1, 'tipo': 'OUTRA', 'agente': nome, 'ativa': true},
            {'tipo': 'OUTRA', 'agente': 'Alergia antiga', 'ativa': false},
          ],
          'medicamentos': <Object>[],
          'atendimentos': atendimentos,
          'relatos': [
            for (final (i, texto, status, quando) in [
              (
                3,
                'Usa losartana',
                'AGUARDANDO_APROVACAO',
                '2026-12-05T12:00:00',
              ),
              (2, 'Alergia a dipirona', 'APROVADA', '2026-12-04T12:00:00'),
              (1, 'Nega alergias', 'APROVADA', '2026-10-01T12:00:00'),
            ])
              {
                'ficha_id': i,
                'texto': texto,
                'status': status,
                'data': quando,
                'aluno_nome': 'Ana',
              },
          ],
        },
      ),
      'GET condicoes-medicas' => (
        200,
        [
          {'id': 1, 'nome': 'Diabetes'},
          {'id': 9, 'nome': 'Epilepsia'},
        ],
      ),
      _ when chave.startsWith('GET ') => (404, {'detail': 'não mapeado'}),
      _ when chave.contains('pacientes/11/') =>
        falharClinico ? (500, {'detail': 'erro'}) : (200, <String, Object?>{}),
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
