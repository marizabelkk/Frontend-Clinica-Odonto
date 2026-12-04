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
import 'package:ondonto_uninassau/ui/shell/app_headers.dart';
import 'package:ondonto_uninassau/services/repositories/atendimento_repository.dart';
import 'package:ondonto_uninassau/services/repositories/autenticacao_repository.dart';
import 'package:ondonto_uninassau/services/repositories/paciente_repository.dart';
import 'package:ondonto_uninassau/services/repositories/professor_repository.dart';
import 'package:ondonto_uninassau/services/repositories/semiologia_repository.dart';
import 'package:ondonto_uninassau/ui/components/components.dart';
import 'package:ondonto_uninassau/view_models/atendimento_view_model.dart';
import 'package:ondonto_uninassau/view_models/tema_view_model.dart';
import 'package:ondonto_uninassau/views/atendimentos/semiologia/formulario_semiologia_view.dart';
import 'package:ondonto_uninassau/views/pacientes/prontuario/prontuario_view.dart';
import 'package:ondonto_uninassau/views/pacientes/buscar_paciente_view.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> tamanho(WidgetTester tester, double largura) async {
    tester.view.physicalSize = Size(largura, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();
  }

  Future<void> entrar(WidgetTester tester, _Api api, double largura) async {
    await tester.pumpWidget(_app(api));
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'aluno@uninassau.edu.br',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'senha');
    final entrar = find.widgetWithText(FilledButton, 'Entrar');
    await tester.ensureVisible(entrar);
    await tester.tap(entrar);
    await tester.pumpAndSettle();
    await tamanho(tester, largura);
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Finder aba(String nome) => find.widgetWithText(Tab, nome);

  const abas = [
    'Rascunho',
    'Aguardando aprovação',
    'Correção solicitada',
    'Aprovadas',
  ];

  for (final largura in [360.0, 768.0, 1024.0, 1440.0]) {
    testWidgets('Início do Aluno cabe em $largura, claro e escuro, a 130%', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await entrar(tester, _Api(), largura);
      final tema = tester
          .element(find.text('Olá, Joana!'))
          .read<TemaViewModel>();
      for (final nome in abas) {
        await tocar(tester, aba(nome));
        for (var i = 0; i < 2; i++) {
          expect(tester.takeException(), isNull);
          tema.toggle();
          await tester.pumpAndSettle();
        }
        expect(find.byType(AppStatusChip), findsWidgets);
      }
      expect(
        find.byType(AppKpiCard),
        largura >= 1024 ? findsNWidgets(4) : findsNothing,
      );
      expect(
        find.text('Tipo de ficha'),
        largura >= 1440 ? findsOneWidget : anything,
      );
      expect(find.text('Precisa de ajuda?'), findsNothing);
      expect(find.text('Ver todos'), findsOneWidget);
      expect(
        find.text('Aluno(a) de Odontologia · Matrícula OD2026A'),
        findsOneWidget,
      );
      expect(find.byType(AppQuickAction), findsNWidgets(4));
    });
  }

  testWidgets('conteúdo fica no meio em tela larga', (tester) async {
    await entrar(tester, _Api(), 1920);
    final conteudo = tester.getRect(find.byType(AppNotice));
    final area = tester.getRect(find.byType(AppTopBar));
    expect(conteudo.width, AppSpacing.maxContentWidth);
    expect(conteudo.center.dx, moreOrLessEquals(area.center.dx, epsilon: 1));
  });

  for (final depois in [false, true]) {
    testWidgets('ao sair, nada da conta fica; resposta atrasada: $depois', (
      tester,
    ) async {
      final api = _Api();
      await entrar(tester, api, 1440);
      final antigo = tester
          .element(find.text('Olá, Joana!'))
          .read<AtendimentoViewModel>();
      expect(antigo.myAttendances, isNotEmpty);
      final carga = Completer<void>();
      if (depois) {
        api.espera = carga.future;
        unawaited(antigo.loadMyAttendances());
      }
      await tester.tap(find.text('Sair'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Sair'));
      await tester.pumpAndSettle();
      carga.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // outra conta, com o servidor falhando
      api
        ..espera = null
        ..falhar = true;
      await tester.enterText(find.byType(TextFormField).at(0), 'b@x.br');
      await tester.enterText(find.byType(TextFormField).at(1), 'senha');
      await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
      await tester.pumpAndSettle();
      final novo = tester
          .element(find.text('Olá, Joana!'))
          .read<AtendimentoViewModel>();
      expect(novo, isNot(same(antigo)));
      expect(novo.myAttendances, isEmpty);
      expect(find.text('Maria Oliveira'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('até 5 por aba; lápis no rascunho, texto na correção', (
    tester,
  ) async {
    await entrar(tester, _Api(), 1440);
    AppKpiCard numero(String nome) =>
        tester.widget(find.widgetWithText(AppKpiCard, nome));
    expect(numero('Rascunhos').value, '7');
    expect(numero('Aguardando aprovação').value, '1');
    expect(numero('Aprovadas').value, '1');
    for (final (nome, linhas, lapis) in [
      ('Rascunho', 5, 5),
      ('Aguardando aprovação', 1, 0),
      ('Correção solicitada', 1, 0),
      ('Aprovadas', 1, 0),
    ]) {
      await tocar(tester, aba(nome));
      expect(find.byType(AppNameCell), findsNWidgets(linhas), reason: nome);
      expect(find.byTooltip('Editar ficha'), findsNWidgets(lapis));
      expect(
        find.text('Corrigir ficha'),
        nome == 'Correção solicitada' ? findsOneWidget : findsNothing,
      );
    }
    // o número leva à aba
    await tocar(tester, find.widgetWithText(AppKpiCard, 'Rascunhos'));
    expect(find.byType(AppNameCell), findsNWidgets(5));
  });

  for (final largura in [390.0, 1440.0]) {
    testWidgets('tocar no atendimento abre o prontuário em $largura', (
      tester,
    ) async {
      await entrar(tester, _Api(), largura);
      await tocar(tester, find.text('Maria Oliveira').first);
      final tela = tester.widget<ProntuarioView>(find.byType(ProntuarioView));
      expect(tela.pacienteId, 10);
    });
  }

  for (final alvo in ['Corrigir ficha', 'Maria Oliveira']) {
    for (final largura in [390.0, 1440.0]) {
      testWidgets('devolvida: tocar em "$alvo" abre a correção em $largura', (
        tester,
      ) async {
        await entrar(tester, _Api(), largura);
        await tocar(tester, aba('Correção solicitada'));
        await tocar(tester, find.text(alvo));
        final tela = tester.widget<FormularioSemiologiaView>(
          find.byType(FormularioSemiologiaView),
        );
        expect(tela.teacherComment, 'Rever o diagnóstico');
        expect(tela.ficha.id, 109);
        expect(tela.readOnly, isFalse);
      });
    }
  }

  testWidgets('avisa quando falta o paciente ou a ficha', (tester) async {
    final api = _Api()
      ..atendimentos = [_atendimento(1, 'RASCUNHO', prontuario: 99)];
    await entrar(tester, api, 390);
    await tocar(tester, find.text('Atendimento #1'));
    expect(
      find.text('Não foi possível localizar o paciente deste atendimento.'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tocar(tester, find.byTooltip('Editar ficha'));
    expect(
      find.text('Este atendimento ainda não tem ficha para editar.'),
      findsOneWidget,
    );
    expect(find.byType(FormularioSemiologiaView), findsNothing);
  });

  testWidgets('lista vazia e carregamento', (tester) async {
    await entrar(tester, _Api()..atendimentos = [], 390);
    expect(find.text('Nenhum atendimento nesta etapa.'), findsOneWidget);
    final model = tester
        .element(find.text('Olá, Joana!'))
        .read<AtendimentoViewModel>();
    final carga = model.loadMyAttendances();
    await tester.pump();
    expect(find.byType(AppListSkeleton), findsOneWidget);
    await tester.pumpAndSettle();
    await carga;
    expect(find.byType(AppListSkeleton), findsNothing);
  });

  testWidgets('falha mostra o erro, mantém a lista e deixa tentar de novo', (
    tester,
  ) async {
    final api = _Api();
    await entrar(tester, api, 390);
    api.falhar = true;
    await tocar(tester, find.text('Perfil').last);
    await tocar(tester, find.text('Início').last);
    expect(find.text('Tentar novamente'), findsOneWidget);
    expect(find.text('Maria Oliveira'), findsNWidgets(5));
    api.falhar = false;
    await tocar(tester, find.text('Tentar novamente'));
    expect(find.text('Tentar novamente'), findsNothing);
    expect(find.text('Maria Oliveira'), findsNWidgets(5));
  });

  testWidgets('atalhos: Minhas fichas e Ver todos abrem Atendimentos', (
    tester,
  ) async {
    await entrar(tester, _Api(), 390);
    for (final nome in ['Minhas fichas', 'Ver todos']) {
      await tocar(tester, find.text(nome));
      expect(
        find.text('Buscar por paciente, tipo de ficha ou data'),
        findsOneWidget,
      );
      await tocar(tester, find.text('Início').last);
    }
    for (final nome in ['Buscar paciente', 'Novo atendimento']) {
      await tocar(tester, find.text(nome));
      expect(find.byType(BuscarPacienteView), findsOneWidget);
      await tocar(tester, find.text('Início').last);
    }
  });
}

Map<String, Object?> _atendimento(
  int id,
  String status, {
  int prontuario = 8,
  int? ficha,
}) => {
  'id': id,
  'prontuario_id': prontuario,
  'iniciado_em': '2026-11-30T23:10:00',
  'especialidade_nome': 'Semiologia',
  'ficha_id': ficha,
  'status': status,
  if (status == 'CORRECAO_SOLICITADA')
    'observacao_correcao': 'Rever o diagnóstico',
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
  bool falhar = false;
  Future<void>? espera;
  List<Object?> atendimentos = [
    for (var i = 1; i <= 7; i++) _atendimento(i, 'RASCUNHO', ficha: 100 + i),
    _atendimento(8, 'AGUARDANDO_APROVACAO', ficha: 108),
    _atendimento(9, 'CORRECAO_SOLICITADA', ficha: 109),
    _atendimento(10, 'APROVADA', ficha: 110),
  ];

  static const _aluno = {
    'id': 4,
    'nome': 'Joana Silva',
    'email': 'aluno@uninassau.edu.br',
    'matricula': 'OD2026A',
    'perfil': 'ALUNO',
    'ativo': true,
  };

  static const _paciente = {
    'id': 10,
    'prontuario_id': 8,
    'nome_completo': 'Maria Oliveira',
    'cpf': '12345678901',
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await espera;
    final (codigo, corpo) = switch ('${options.method} ${options.path}') {
      'POST auth/login' => (
        200,
        {'access_token': 'jwt', 'token_type': 'bearer', 'usuario': _aluno},
      ),
      'GET usuarios/me' => (200, _aluno),
      _ when falhar => (500, {'detail': 'erro'}),
      'GET atendimentos/meus' => (200, atendimentos),
      'GET pacientes' => (200, [_paciente]),
      'GET fichas/109' => (
        200,
        {
          'id': 109,
          'atendimento_id': 9,
          'status': 'CORRECAO_SOLICITADA',
          'versao': 1,
        },
      ),
      'GET pacientes/10/prontuario' => (
        200,
        {
          'id': 8,
          'paciente_id': 10,
          'criado_em': '2026-11-30T23:10:00',
          'paciente': _paciente,
          'atendimentos': <Object>[],
        },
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
