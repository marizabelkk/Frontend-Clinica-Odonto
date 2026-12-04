import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/core/network/api_client.dart';
import 'package:ondonto_uninassau/core/network/auth_token_store.dart';
import 'package:ondonto_uninassau/main.dart';
import 'package:ondonto_uninassau/models/usuario_model.dart';
import 'package:ondonto_uninassau/services/repositories/atendimento_repository.dart';
import 'package:ondonto_uninassau/services/repositories/autenticacao_repository.dart';
import 'package:ondonto_uninassau/services/repositories/paciente_repository.dart';
import 'package:ondonto_uninassau/services/repositories/professor_repository.dart';
import 'package:ondonto_uninassau/services/repositories/semiologia_repository.dart';
import 'package:ondonto_uninassau/ui/shell/app_bottom_nav.dart';
import 'package:ondonto_uninassau/ui/shell/app_sidebar.dart';
import 'package:ondonto_uninassau/ui/shell/botao_alternar_tema.dart';
import 'package:ondonto_uninassau/views/autenticacao/ativar_conta_view.dart';
import 'package:ondonto_uninassau/views/autenticacao/entrar_view.dart';
import 'package:ondonto_uninassau/views/autenticacao/perfil_nao_reconhecido_view.dart';
import 'package:ondonto_uninassau/views/autenticacao/recuperar_senha_view.dart';
import 'package:ondonto_uninassau/views/autenticacao/redefinir_senha_view.dart';
import 'package:ondonto_uninassau/views/autenticacao/widgets/header_login.dart';
import 'package:ondonto_uninassau/views/autenticacao/widgets/painel_login.dart';
import 'package:ondonto_uninassau/views/pacientes/buscar_paciente_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shows the institutional login form', (tester) async {
    await tester.pumpWidget(_app('ALUNO'));
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.debugShowCheckedModeBanner, isFalse);
    // o título varia com a largura da tela ('Bem-vindo(a)!' ou 'Bem-vindo(a) de volta!')
    expect(find.textContaining('Bem-vindo(a)'), findsOneWidget);
    expect(find.text('E-mail institucional'), findsOneWidget);
    expect(find.text('Senha'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
    // sem atalhos com credenciais fixas na tela de login
    expect(find.text('Contas de teste'), findsNothing);
    expect(find.textContaining('debug'), findsNothing);
  });

  for (final largura in [360.0, 768.0, 1024.0, 1440.0]) {
    testWidgets('login cabe em $largura, claro e escuro, texto a 130%', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(_app('ALUNO'));
      await _resize(tester, largura);
      for (var i = 0; i < 2; i++) {
        expect(tester.takeException(), isNull);
        expect(find.text('Bem-vindo(a) de volta!'), findsOneWidget);
        expect(find.text('Prontuário Digital'), findsOneWidget);
        expect(find.text('Lembrar de mim'), findsOneWidget);
        expect(find.textContaining('Versão 1.0.0'), findsOneWidget);
        await tester.tap(find.byKey(const Key('theme-toggle')));
        await tester.pumpAndSettle();
      }
      final entrar = find.widgetWithText(FilledButton, 'Entrar');
      await tester.ensureVisible(entrar);
      await tester.tap(entrar);
      await tester.pumpAndSettle();
      expect(find.text('Informe seu e-mail.'), findsOneWidget);
      expect(find.text('Informe sua senha.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the dark mode toggle switches the whole app theme', (
    tester,
  ) async {
    await tester.pumpWidget(_app('ALUNO'));
    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app().themeMode, ThemeMode.light);

    await tester.tap(find.byKey(const Key('theme-toggle')));
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.dark);

    await tester.tap(find.byKey(const Key('theme-toggle')));
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.light);
  });

  for (final perfil in ['ALUNO', 'PROFESSOR', 'RECEPCAO', 'ADMIN']) {
    testWidgets('$perfil troca o tema no Perfil do celular', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _loginAs(tester, perfil);
      await _resize(tester, 360);
      await tester.tap(find.text('Perfil').last);
      await tester.pumpAndSettle();
      ThemeMode? modo() =>
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode;
      for (final (nome, esperado) in [
        ('Escuro', ThemeMode.dark),
        ('Claro', ThemeMode.light),
      ]) {
        await tester.ensureVisible(find.text(nome));
        await tester.pumpAndSettle();
        await tester.tap(find.text(nome));
        await tester.pumpAndSettle();
        expect(modo(), esperado);
      }
      await _resize(tester, 1440);
      expect(find.text('Aparência'), findsNothing);
    });
  }

  for (final largura in [360.0, 768.0, 1024.0, 1440.0, 1920.0]) {
    testWidgets('telas de acesso com a moldura do login em $largura', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = Size(largura, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app('ALUNO'));
      await tester.pumpAndSettle();
      final navegador = Navigator.of(tester.element(find.byType(EntrarView)));
      for (final (tela, volta) in <(Widget, bool)>[
        (const RecuperarSenhaView(), true),
        (const RedefinirSenhaView(email: 'a@x.br', codeSent: true), true),
        (const AtivarContaView(token: 't'), false),
        (
          PerfilNaoReconhecidoView(
            usuario: UsuarioModel.fromJson(const {
              'id': 1,
              'nome': 'Joana Silva',
              'email': 'a@x.br',
              'perfil': 'OUTRO',
              'ativo': true,
            }),
            onLogout: () {},
          ),
          false,
        ),
      ]) {
        final rota = MaterialPageRoute<void>(builder: (_) => tela);
        unawaited(
          volta
              ? navegador.push(rota)
              : navegador.pushAndRemoveUntil(rota, (_) => false),
        );
        await tester.pumpAndSettle();
        final marca = find.byType(largura >= 1024 ? PainelLogin : HeaderLogin);
        expect(marca, findsOneWidget);
        expect(find.byTooltip('Voltar'), volta ? findsOneWidget : findsNothing);
        for (var i = 0; i < 2; i++) {
          expect(tester.takeException(), isNull);
          await tester.tap(find.byType(BotaoAlternarTema));
          await tester.pumpAndSettle();
        }
        if (volta) {
          await tester.tap(find.byTooltip('Voltar'));
          await tester.pumpAndSettle();
          expect(find.byType(EntrarView), findsOneWidget);
        }
      }
    });
  }

  testWidgets('password recovery asks for the code and then the new password', (
    tester,
  ) async {
    await tester.pumpWidget(_app('ALUNO'));
    await tester.ensureVisible(find.text('Esqueceu sua senha?'));
    await tester.tap(find.text('Esqueceu sua senha?'));
    await tester.pumpAndSettle();
    expect(find.text('Recuperar senha'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).first,
      'aluno@uninassau.edu.br',
    );
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();

    expect(find.text('Nova senha'), findsNWidgets(2));
    expect(find.text('Código de 6 dígitos'), findsOneWidget);
    expect(find.text('Redefinir senha'), findsOneWidget);
  });

  for (final largura in [360.0, 768.0, 1440.0]) {
    testWidgets('alterar senha abre dentro do app em $largura', (tester) async {
      await _loginAs(tester, 'ALUNO');
      await _resize(tester, largura);
      final perfil = largura < 600
          ? find.text('Perfil')
          : find.byTooltip('Perfil');
      await tester.tap(
        perfil.evaluate().isEmpty ? find.text('Perfil').last : perfil.last,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Alterar senha'));
      await tester.tap(find.text('Alterar senha'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // a marca fica só no menu
      expect(find.textContaining('Ensino que transforma'), findsNothing);
      await tester.ensureVisible(find.text('Voltar ao perfil'));
      await tester.tap(find.text('Voltar ao perfil'));
      await tester.pumpAndSettle();
      expect(find.text('Alterar senha'), findsOneWidget);
    });
  }

  testWidgets('routes a professor to the professor area', (tester) async {
    await _loginAs(tester, 'PROFESSOR');
    expect(find.textContaining('Acompanhe as atividades'), findsOneWidget);
  });

  testWidgets('o bloco azul ocupa toda a largura do menu', (tester) async {
    await _loginAs(tester, 'RECEPCAO');
    void conferir(double largura) {
      final bloco = tester.getRect(find.byKey(const Key('sidebar-brand')));
      expect(bloco, Rect.fromLTWH(0, 0, largura, 88));
      expect(tester.takeException(), isNull);
    }

    await _resize(tester, 768);
    conferir(72);
    await _resize(tester, 1440);
    conferir(256);
    await tester.tap(find.byTooltip('Recolher menu'));
    await tester.pumpAndSettle();
    conferir(72);
  });

  testWidgets('professor sidebar can collapse and expand repeatedly', (
    tester,
  ) async {
    await _loginAs(tester, 'PROFESSOR');
    await _resize(tester, 1440);

    for (var i = 0; i < 3; i++) {
      expect(find.text('Revisões'), findsOneWidget);
      await tester.tap(find.byTooltip('Recolher menu'));
      await tester.pumpAndSettle();
      expect(find.text('Revisões'), findsNothing);
      expect(find.byTooltip('Revisões'), findsOneWidget);
      await tester.tap(find.byTooltip('Expandir menu'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('professor shortcuts open the reviews screen', (tester) async {
    await _loginAs(tester, 'PROFESSOR');
    await _resize(tester, 1440);

    await tester.tap(find.text('Ver todas').first);
    await tester.pumpAndSettle();
    expect(find.byType(Tab), findsNWidgets(3));

    // voltar do sistema leva ao Início
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Aprovações recentes'), findsOneWidget);
  });

  for (final (perfil, itens) in [
    ('ALUNO', ['Início', 'Pacientes', 'Atendimentos', 'Perfil']),
    ('PROFESSOR', ['Início', 'Revisões', 'Pacientes', 'Perfil']),
    ('RECEPCAO', ['Início', 'Pacientes', 'Perfil']),
    ('ADMIN', ['Início', 'Painel', 'Fichas', 'Perfil']),
  ]) {
    for (final largura in [360.0, 768.0, 1440.0]) {
      testWidgets('$perfil navega por todo o menu em $largura', (tester) async {
        await _loginAs(tester, perfil);
        await _resize(tester, largura);

        final menu = largura < 600
            ? find.byType(AppBottomNav)
            : find.byType(AppSidebar);
        expect(menu, findsOneWidget);
        expect(find.byType(Drawer), findsNothing);
        Finder item(String nome) => find.descendant(
          of: menu,
          matching: largura == 768 ? find.byTooltip(nome) : find.text(nome),
        );

        for (final nome in itens) {
          await tester.tap(item(nome));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: nome);
          expect(find.byTooltip('Voltar'), findsNothing, reason: nome);
        }
        // o último é o Perfil: único lugar do conteúdo com "Sair"
        expect(find.text('Sair da conta'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Sair da conta'), findsNothing);
      });
    }
  }

  testWidgets('a student form survives changing menu and screen size', (
    tester,
  ) async {
    await _loginAs(tester, 'ALUNO');
    await _resize(tester, 1440);
    final menu = find.byType(AppSidebar);
    Future<void> abrir(String nome) async {
      await tester.tap(find.descendant(of: menu, matching: find.text(nome)));
      await tester.pumpAndSettle();
    }

    await abrir('Pacientes');
    await tester.tap(find.text('Cadastrar paciente'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Maria');
    await abrir('Perfil');
    await abrir('Pacientes');
    expect(find.text('Maria'), findsOneWidget);
    await _resize(tester, 360);
    expect(find.text('Maria'), findsOneWidget);
    await _resize(tester, 1440);

    await abrir('Pacientes');
    await tester.tap(find.widgetWithText(FilledButton, 'Sair do formulário'));
    await tester.pumpAndSettle();
    expect(find.byType(BuscarPacienteView), findsOneWidget);
  });

  testWidgets('routes an aluno to the student area', (tester) async {
    await _loginAs(tester, 'ALUNO');
    expect(find.text('Acesso rápido'), findsOneWidget);
    expect(find.text('Meus atendimentos'), findsOneWidget);
    expect(find.text('Buscar paciente'), findsOneWidget);
  });

  testWidgets('routes reception to patient management', (tester) async {
    await _loginAs(tester, 'RECEPCAO');
    expect(find.text('Recepção · Gestão de pacientes'), findsOneWidget);
    expect(find.text('Cadastrar paciente'), findsOneWidget);
    expect(find.text('Buscar pacientes'), findsOneWidget);
  });

  testWidgets('reception search does not expose clinical records', (
    tester,
  ) async {
    await _loginAs(tester, 'RECEPCAO');
    await tester.tap(find.text('Buscar pacientes'));
    await tester.pumpAndSettle();

    expect(find.text('Permissões da Recepção'), findsOneWidget);
    expect(
      find.text(
        'A recepção pode cadastrar e editar pacientes. A exclusão fica disponível para cadastros sem atendimentos vinculados.',
      ),
      findsOneWidget,
    );
    expect(find.text('Nenhum paciente encontrado'), findsOneWidget);
  });

  testWidgets('routes admin to the summary and users, then to the panel', (
    tester,
  ) async {
    await _loginAs(tester, 'ADMIN');
    expect(
      find.text('Coordenação · Clínica-escola de Odontologia'),
      findsOneWidget,
    );
    expect(find.text('Resumo da clínica'), findsOneWidget);
    expect(find.text('Adicionar'), findsOneWidget);
    expect(find.text('0 contas cadastradas'), findsOneWidget);
    await tester.tap(find.byTooltip('Painel'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhum aluno ativo no momento.'), findsOneWidget);
  });

  testWidgets('the student can open patient search and registration', (
    tester,
  ) async {
    await _loginAs(tester, 'ALUNO');
    await tester.ensureVisible(find.text('Buscar paciente'));
    await tester.tap(find.text('Buscar paciente'));
    await tester.pumpAndSettle();
    expect(find.byType(BuscarPacienteView), findsOneWidget);
    expect(find.text('Nenhum paciente encontrado'), findsOneWidget);

    await tester.tap(find.text('Cadastrar novo paciente'));
    await tester.pumpAndSettle();
    expect(find.text('Dados pessoais'), findsOneWidget);
    expect(find.text('Nome completo *'), findsOneWidget);
    expect(find.text('Data de nascimento *'), findsOneWidget);
  });
}

/// Depois do login, para testar a área interna e não a tela de login.
Future<void> _resize(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 935);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpAndSettle();
}

Future<void> _loginAs(WidgetTester tester, String perfil) async {
  await tester.pumpWidget(_app(perfil));
  await tester.enterText(
    find.byType(TextFormField).at(0),
    'usuario@uninassau.edu.br',
  );
  await tester.enterText(find.byType(TextFormField).at(1), 'senha');
  final submitButton = find.widgetWithText(FilledButton, 'Entrar');
  await tester.ensureVisible(submitButton);
  await tester.tap(submitButton);
  await tester.pumpAndSettle();
}

Widget _app(String perfil) {
  final tokenStore = AuthTokenStore();
  final dio = Dio(BaseOptions(baseUrl: 'https://test.invalid/api/v1'))
    ..httpClientAdapter = _LoginAdapter(perfil);
  final repository = AutenticacaoRepository(
    apiClient: ApiClient(
      dio: dio,
      tokenProvider: () async => tokenStore.accessToken,
    ),
    tokenStore: tokenStore,
  );
  return MyApp(
    authRepository: repository,
    patientRepository: PacienteRepository(apiClient: repository.apiClient),
    atendimentoRepository: AtendimentoRepository(
      apiClient: repository.apiClient,
    ),
    semiologiaRepository: SemiologiaRepository(apiClient: repository.apiClient),
    professorRepository: ProfessorRepository(apiClient: repository.apiClient),
  );
}

class _LoginAdapter implements HttpClientAdapter {
  _LoginAdapter(this.perfil);

  final String perfil;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final json = switch ((options.method, options.path)) {
      ('POST', 'auth/login') =>
        '{"access_token":"jwt-token","token_type":"bearer","usuario":{"id":4,"nome":"Joana Silva","email":"usuario@uninassau.edu.br","matricula":"OD2026A","perfil":"$perfil"}}',
      ('GET', 'pacientes') => '[]',
      ('GET', 'fichas') => '[]',
      ('GET', 'usuarios') => '[]',
      ('GET', 'dashboard/coordenacao') => '{"alunos":[],"professores":[]}',
      _ =>
        '{"id":4,"nome":"Joana Silva","email":"usuario@uninassau.edu.br","matricula":"OD2026A","perfil":"$perfil"}',
    };
    return ResponseBody.fromString(
      json,
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
