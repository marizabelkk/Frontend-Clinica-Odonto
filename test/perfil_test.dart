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
import 'package:ondonto_uninassau/ui/shell/app_bottom_nav.dart';
import 'package:ondonto_uninassau/ui/shell/app_sidebar.dart';
import 'package:ondonto_uninassau/view_models/autenticacao_view_model.dart';
import 'package:ondonto_uninassau/view_models/tema_view_model.dart';
import 'package:ondonto_uninassau/views/autenticacao/entrar_view.dart';
import 'package:ondonto_uninassau/views/autenticacao/recuperar_senha_view.dart';
import 'package:ondonto_uninassau/views/perfil/perfil_view.dart';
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
      dica.evaluate().isEmpty
          ? find.descendant(
              of: find.byWidgetPredicate(
                (w) => w is AppSidebar || w is AppBottomNav,
              ),
              matching: find.text(item),
            )
          : dica.last,
    );
    await tester.pumpAndSettle();
  }

  Finder naTela(Finder alvo) =>
      find.descendant(of: find.byType(PerfilView), matching: alvo);

  Future<void> abrir(WidgetTester tester, _Api api, double largura) async {
    await entrar(tester, api, largura);
    await menu(tester, 'Perfil');
  }

  const nomes = {
    'ALUNO': 'Aluno',
    'PROFESSOR': 'Professor',
    'RECEPCAO': 'Recepção',
    'ADMIN': 'Coordenação',
  };

  for (final MapEntry(key: perfil, value: nome) in nomes.entries) {
    for (final largura in [360.0, 768.0, 1024.0, 1440.0, 1920.0]) {
      testWidgets('$perfil cabe em $largura, claro e escuro, a 130%', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await abrir(tester, _Api(perfil), largura);
        final tema = tester
            .element(find.byType(PerfilView))
            .read<TemaViewModel>();
        for (var i = 0; i < 2; i++) {
          expect(tester.takeException(), isNull);
          tema.toggle();
          await tester.pumpAndSettle();
        }
        final celular = largura < 600;
        expect(naTela(find.byTooltip('Voltar')), findsNothing);
        expect(
          naTela(find.text('Aparência')),
          celular ? findsOneWidget : findsNothing,
        );
        expect(
          naTela(find.byKey(const Key('theme-toggle'))),
          celular ? findsNothing : findsOneWidget,
        );
        if (largura == 1920) {
          final area = tester.getRect(find.byType(PerfilView));
          final card = tester.getRect(naTela(find.byType(AppCard)).first);
          expect(card.width, 760);
          expect(card.center.dx, moreOrLessEquals(area.center.dx, epsilon: 1));
        }
      });
    }

    testWidgets('$perfil: dados, textos longos e nenhuma chamada', (
      tester,
    ) async {
      final api = _Api(perfil)
        ..nome = 'Joana Maria da Conceição Albuquerque de Vasconcelos'
        ..email = 'joana.maria.conceicao.vasconcelos@uninassau.edu.br';
      await entrar(tester, api, 360);
      final antes = api.chamadas;
      await menu(tester, 'Perfil');
      expect(api.chamadas, antes);
      for (final texto in [api.nome, api.email]) {
        final alvo = naTela(find.text(texto));
        expect(alvo, findsOneWidget);
        expect(tester.widget<Text>(alvo).maxLines, isNull);
      }
      expect(naTela(find.widgetWithText(AppIdChip, nome)), findsOneWidget);
      expect(naTela(find.text('OD2026A')), findsOneWidget);
      expect(naTela(find.text('Ativa')), findsOneWidget);
      expect(find.text('Meus dados'), findsNothing);
    });

    testWidgets('$perfil sem matrícula', (tester) async {
      await abrir(tester, _Api(perfil)..matricula = null, 390);
      final aluno = perfil == 'ALUNO';
      expect(
        naTela(find.text('Matrícula')),
        aluno ? findsOneWidget : findsNothing,
      );
      expect(
        naTela(find.text('Não informada')),
        aluno ? findsOneWidget : findsNothing,
      );
    });

    testWidgets('$perfil: sair pede confirmação', (tester) async {
      await abrir(tester, _Api(perfil), 390);
      await tocar(tester, naTela(find.text('Sair da conta')));
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.byType(PerfilView), findsOneWidget);
      await tocar(tester, naTela(find.text('Sair da conta')));
      await tester.tap(find.text('Sair'));
      await tester.pumpAndSettle();
      expect(find.byType(EntrarView), findsOneWidget);
      expect(find.byType(PerfilView), findsNothing);
      expect(
        tester
            .element(find.byType(EntrarView))
            .read<AutenticacaoViewModel>()
            .usuario,
        isNull,
      );
    });
  }

  testWidgets('alterar senha abre com o e-mail preenchido', (tester) async {
    await abrir(tester, _Api('ALUNO'), 390);
    await tocar(tester, naTela(find.text('Alterar senha')));
    expect(
      tester
          .widget<RecuperarSenhaView>(find.byType(RecuperarSenhaView))
          .initialEmail,
      'a@x.br',
    );
  });

  testWidgets('ajuda e sobre', (tester) async {
    await abrir(tester, _Api('ALUNO'), 390);
    await tocar(tester, naTela(find.text('Ajuda e suporte')));
    expect(find.textContaining('procure a coordenação'), findsOneWidget);
    await tester.tap(find.text('Entendi'));
    await tester.pumpAndSettle();
    await tocar(tester, naTela(find.text('Sobre o sistema')));
    expect(find.text('Prontuário Digital · Versão 1.0.0'), findsOneWidget);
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
  _Api(this.perfil);

  final String perfil;
  String nome = 'Joana Silva', email = 'a@x.br';
  String? matricula = 'OD2026A';
  int chamadas = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    chamadas++;
    final usuario = {
      'id': 4,
      'nome': nome,
      'email': email,
      'matricula': matricula,
      'perfil': perfil,
      'ativo': true,
    };
    final (codigo, corpo) = switch ('${options.method} ${options.path}') {
      'POST auth/login' => (
        200,
        {'access_token': 'jwt', 'token_type': 'bearer', 'usuario': usuario},
      ),
      'GET usuarios/me' => (200, usuario),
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
