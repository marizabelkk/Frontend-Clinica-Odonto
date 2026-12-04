import 'dart:async';
import 'dart:convert';
import 'dart:io';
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
import 'package:ondonto_uninassau/ui/shell/app_sidebar.dart';
import 'package:ondonto_uninassau/ui/components/components.dart';
import 'package:ondonto_uninassau/view_models/professor_view_model.dart';
import 'package:ondonto_uninassau/view_models/tema_view_model.dart';
import 'package:ondonto_uninassau/views/professor/lista_revisoes_view.dart';
import 'package:ondonto_uninassau/views/pacientes/buscar_paciente_view.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Percorre todas as telas da área do professor com respostas REAIS da API
/// (capturadas em `fixtures/professor_api.json`: 1 ficha pendente, 1 devolvida,
/// 1 aprovada, 3 atendimentos e 1 paciente).
void main() {
  final api =
      jsonDecode(File('test/fixtures/professor_api.json').readAsStringSync())
          as Map<String, dynamic>;

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> entrar(WidgetTester tester, _FakeApi adapter) async {
    await tester.pumpWidget(_app(adapter));
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'prof@uninassau.edu.br',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'senha');
    final entrar = find.widgetWithText(FilledButton, 'Entrar');
    await tester.ensureVisible(entrar);
    await tester.tap(entrar);
    await tester.pumpAndSettle();
    // só depois do login: estes testes são da área do professor no desktop
    tester.view.physicalSize = const Size(1910, 935);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpAndSettle();
  }

  Future<void> menu(WidgetTester tester, String item) async {
    await tester.tap(
      find.descendant(of: find.byType(AppSidebar), matching: find.text(item)),
    );
    await tester.pumpAndSettle();
  }

  final pendente = (api['fichas_pendentes'] as List).first as Map;
  final nomePaciente =
      (api['pacientes'] as List).first['nome_completo'] as String;

  testWidgets('início mostra os indicadores e as listas com dados da API', (
    tester,
  ) async {
    await entrar(tester, _FakeApi(api));

    expect(tester.takeException(), isNull);
    // número e seção
    expect(find.text('Aguardando aprovação'), findsNWidgets(2));
    expect(find.text('Correção solicitada'), findsNWidgets(3));
    expect(find.textContaining('👋'), findsNothing);
    expect(find.text('Busca rápida de paciente'), findsNothing);
    expect(find.text('Ações rápidas'), findsNothing);
    expect(find.text('Aprovações recentes'), findsOneWidget);
    // a ficha pendente aparece com paciente e aluno
    expect(find.text(nomePaciente), findsWidgets);
    expect(find.text(pendente['aluno']['nome'] as String), findsWidgets);
    expect(find.text('Revisar'), findsOneWidget);
  });

  testWidgets('menu: Revisões reúne as fichas em três abas, sem rascunhos', (
    tester,
  ) async {
    await entrar(tester, _FakeApi(api));

    await menu(tester, 'Revisões');
    expect(find.byType(Tab), findsNWidgets(3));
    expect(find.text('Rascunho'), findsNothing);
    expect(find.text(nomePaciente), findsWidgets);

    await tester.tap(find.widgetWithText(Tab, 'Correção solicitada'));
    await tester.pumpAndSettle();
    expect(find.text(nomePaciente), findsOneWidget);

    await tester.tap(find.widgetWithText(Tab, 'Aprovadas'));
    await tester.pumpAndSettle();
    expect(find.text(nomePaciente), findsOneWidget);

    await menu(tester, 'Início');
    expect(find.text('Aprovações recentes'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (rg, esperado) in [
    ('123456789', 'RG 12.345.678-9'),
    ('1234567 SSP/PB', 'RG 1234567 SSP/PB'),
  ]) {
    testWidgets('a revisão mostra o RG $rg como $esperado', (tester) async {
      final ficha = api['ficha'] as Map<String, dynamic>;
      final paciente = {...ficha['paciente'] as Map<String, dynamic>, 'rg': rg};
      await entrar(
        tester,
        _FakeApi({
          ...api,
          'ficha': {...ficha, 'paciente': paciente},
        }),
      );
      await tester.tap(find.text('Revisar'));
      await tester.pumpAndSettle();
      expect(find.textContaining(esperado), findsOneWidget);
    });
  }

  testWidgets('o texto da revisão continua lá ao trocar de menu', (
    tester,
  ) async {
    await entrar(tester, _FakeApi(api));
    await tester.tap(find.text('Revisar'));
    await tester.pumpAndSettle();
    final campo = find.byType(TextField).last;
    await tester.ensureVisible(campo);
    await tester.enterText(campo, 'Rever o diagnóstico');

    // abre outra ficha em outro destino
    await menu(tester, 'Revisões');
    await tester.tap(find.widgetWithText(Tab, 'Aprovadas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(nomePaciente).first);
    await tester.pumpAndSettle();

    await menu(tester, 'Início');
    expect(find.text('Rever o diagnóstico'), findsOneWidget);
    expect(find.text('Solicitar correção'), findsOneWidget);

    // tocar no menu atual pede confirmação antes de descartar
    await menu(tester, 'Início');
    expect(find.text('Sair do formulário?'), findsOneWidget);
    await tester.tap(find.text('Continuar editando'));
    await tester.pumpAndSettle();
    expect(find.text('Rever o diagnóstico'), findsOneWidget);
  });

  testWidgets('abrir uma ficha pendente mostra a revisão com a semiologia', (
    tester,
  ) async {
    final adapter = _FakeApi(api);
    await entrar(tester, adapter);

    await tester.tap(find.text('Revisar'));
    await tester.pumpAndSettle();

    expect(adapter.pedidos, contains('GET fichas/${pendente['id']}'));
    expect(find.text('Queixa principal'), findsWidgets);
    expect(find.text('Dor'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('aprovar a ficha envia a decisão e recarrega as pendências', (
    tester,
  ) async {
    final adapter = _FakeApi(api);
    await entrar(tester, adapter);
    await tester.tap(find.text('Revisar'));
    await tester.pumpAndSettle();

    final aprovar = find.text('Aprovar');
    await tester.ensureVisible(aprovar);
    await tester.tap(aprovar);
    await tester.pumpAndSettle();
    expect(find.text('Aprovar ficha?'), findsOneWidget);
    expect(
      adapter.corpos.keys.where((k) => k.endsWith('/aprovacoes')),
      isEmpty,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Aprovar').last);
    await tester.pumpAndSettle();

    expect(find.text('Ficha aprovada.'), findsOneWidget);
    expect(
      find.text('Aprovações recentes'),
      findsOneWidget,
    ); // voltou ao início
    expect(
      adapter.corpos['POST fichas/${pendente['id']}/aprovacoes'],
      containsPair('decisao', 'APROVADA'),
    );
    expect(tester.takeException(), isNull);
  });

  for (final largura in [360.0, 768.0, 1024.0, 1440.0]) {
    testWidgets('revisar ficha cabe em $largura, claro e escuro, a 130%', (
      tester,
    ) async {
      final adapter = _FakeApi(api);
      await entrar(tester, adapter);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.tap(find.text('Revisar'));
      await tester.pumpAndSettle();
      tester.view.physicalSize = Size(largura, 900);
      await tester.pumpAndSettle();
      final tema = tester
          .element(find.textContaining('Revisar ficha').first)
          .read<TemaViewModel>();
      Future<void> conferir() async {
        for (var i = 0; i < 2; i++) {
          expect(tester.takeException(), isNull);
          tema.toggle();
          await tester.pumpAndSettle();
        }
      }

      await conferir();
      expect(find.byType(AppStatusChip), findsOneWidget);
      expect(find.text('Cancelar'), findsNothing);
      for (final aba in [
        'Odontograma',
        'Histórico da ficha',
        'Ficha preenchida',
      ]) {
        final alvo = find.widgetWithText(Tab, aba);
        await tester.ensureVisible(alvo);
        await tester.tap(alvo);
        await tester.pumpAndSettle();
        await conferir();
      }

      // ir para uma seção fechada abre a seção
      final ultima = find.text('8. Observações gerais');
      await tester.ensureVisible(ultima);
      await tester.tap(ultima);
      await tester.pumpAndSettle();
      final irPara = find.byTooltip('Ir para seção');
      await tester.ensureVisible(irPara);
      await tester.tap(irPara);
      await tester.pumpAndSettle();
      await tester.tap(find.text('8. Observações gerais').last);
      await tester.pumpAndSettle();
      expect(find.text('8. Observações gerais').hitTestable(), findsOneWidget);

      // sem comentário, a correção não é enviada
      await tester.tap(find.text('Solicitar correção'));
      await tester.pumpAndSettle();
      if (largura < 1400) {
        await conferir();
        await tester.ensureVisible(find.text('Enviar para correção'));
        await tester.tap(find.text('Enviar para correção'));
        await tester.pumpAndSettle();
      }
      expect(
        find.text('Escreva o que o aluno precisa corrigir.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      expect(
        adapter.corpos.keys.where((k) => k.endsWith('/aprovacoes')),
        isEmpty,
      );
      final campo = tester.widget<TextField>(find.byType(TextField).last);
      expect(campo.maxLength, 1000);
    });
  }

  for (final largura in [360.0, 1440.0]) {
    testWidgets('odontograma da ficha na revisão em $largura', (tester) async {
      final semantica = tester.ensureSemantics();
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final ficha = api['ficha'] as Map<String, dynamic>;
      final atual = ficha['atendimento_id'];
      Map<String, Object?> marca(
        int id,
        Object? atendimento,
        int dente,
        int condicao,
        String em,
        String situacao,
      ) => {
        'id': id,
        'atendimento_id': atendimento,
        'numero_dente': dente,
        'face': 'OCLUSAL',
        'condicao_id': condicao,
        'observacao': id == 4 ? 'Resina' : null,
        'registrado_em': em,
        'situacao': situacao,
      };
      final adapter = _FakeApi(api)
        ..marcas = [
          marca(1, 90, 16, 1, '2026-10-01T10:00:00', 'APROVADA'),
          marca(2, 91, 17, 1, '2026-10-02T10:00:00', 'EM_REVISAO'),
          marca(3, atual, 26, 1, '2026-12-01T10:00:00', 'EM_REVISAO'),
          marca(4, atual, 16, 2, '2026-12-02T10:00:00', 'EM_REVISAO'),
        ];
      Future<void> tocar(Finder alvo) async {
        await tester.ensureVisible(alvo);
        await tester.pumpAndSettle();
        await tester.tap(alvo);
        await tester.pumpAndSettle();
      }

      await entrar(tester, adapter);
      await tocar(find.text('Revisar').first);
      tester.view.physicalSize = Size(largura, 900);
      await tester.pumpAndSettle();
      await tocar(find.widgetWithText(Tab, 'Odontograma'));
      final tema = tester
          .element(find.text('Nesta ficha'))
          .read<TemaViewModel>();
      for (var i = 0; i < 2; i++) {
        expect(tester.takeException(), isNull);
        tema.toggle();
        await tester.pumpAndSettle();
      }
      // a correção foi pedida em 01/12 às 22:56
      expect(find.text('Dente 26, oclusal: Cárie'), findsOneWidget);
      expect(find.text('Nova nesta ficha'), findsOneWidget);
      expect(find.text('Nova após a correção'), findsOneWidget);
      expect(
        find.text('Dente 16, oclusal. Antes: cárie. Agora: restauração.'),
        findsOneWidget,
      );
      expect(find.text('Observação: Resina'), findsOneWidget);
      expect(find.textContaining('Dente 17'), findsNothing);

      Finder rotulo(String texto) => find.bySemanticsLabel(texto);
      expect(
        rotulo('Dente 16, 2 condições, com marca desta ficha'),
        findsOneWidget,
      );
      expect(rotulo('Dente 17, 1 condição'), findsOneWidget);
      expect(find.byIcon(Icons.star), findsNWidgets(3)); // 2 dentes e legenda
      await tocar(find.text('Só esta ficha'));
      expect(rotulo('Dente 16, 1 condição'), findsOneWidget);
      expect(rotulo('Dente 17, sem condições'), findsOneWidget);
      expect(find.byIcon(Icons.star), findsNothing);
      await tocar(find.text('Só aprovado'));
      expect(rotulo('Dente 16, 1 condição'), findsOneWidget);
      expect(rotulo('Dente 26, sem condições'), findsOneWidget);
      await tocar(find.byKey(const Key('dente-16')));
      expect(find.text('Atendimento 90 · Já aprovada'), findsOneWidget);
      await tocar(find.text('Destacar esta ficha'));
      expect(find.text('Atendimento $atual · Desta ficha'), findsOneWidget);
      expect(find.byTooltip('Editar condição'), findsNothing);
      expect(tester.takeException(), isNull);
      semantica.dispose();
    });
  }

  testWidgets('odontograma da ficha: erro, tentar de novo e sem marcas', (
    tester,
  ) async {
    final adapter = _FakeApi(api);
    await entrar(tester, adapter);
    await tester.tap(find.text('Revisar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Tab, 'Odontograma'));
    await tester.pumpAndSettle();
    expect(
      find.text('Não foi possível carregar o odontograma'),
      findsOneWidget,
    );
    adapter.marcas = [];
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(
      find.text('Esta ficha não tem marcas no odontograma.'),
      findsOneWidget,
    );
  });

  for (final (perfil, largura) in [
    ('PROFESSOR', 1440.0),
    ('PROFESSOR', 390.0),
    ('ADMIN', 1440.0),
    ('ADMIN', 360.0),
  ]) {
    testWidgets('$perfil reabre ficha aprovada em $largura', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final id = (api['ficha'] as Map)['id'];
      final aprovada = {
        ...api['ficha'] as Map<String, dynamic>,
        'status': 'APROVADA',
        'reabertura': {
          'atual': false,
          'aprovada_por': 'Carla Souza',
          'aprovada_em': '2026-12-01T10:00:00',
          'reaberta_por': 'Fernanda Teste',
          'reaberta_perfil': 'ADMIN',
          'reaberta_em': '2026-12-02T10:00:00',
          'reenviada_por': 'Aluno Teste',
          'reenviada_em': '2026-12-03T10:00:00',
        },
      };
      final adapter = _FakeApi({
        ...api,
        'ficha': aprovada,
        'fichas_aprovadas': [aprovada],
      })..perfil = perfil;
      await entrar(tester, adapter);
      Future<void> tocar(Finder alvo) async {
        await tester.ensureVisible(alvo);
        await tester.pumpAndSettle();
        await tester.tap(alvo);
        await tester.pumpAndSettle();
      }

      final admin = perfil == 'ADMIN';
      await menu(tester, admin ? 'Fichas' : 'Revisões');
      if (admin) {
        final busca = find.byType(TextField).first;
        await tester.enterText(busca, 'ninguém com este nome');
        await tester.pumpAndSettle();
        expect(find.text('Nenhuma ficha encontrada.'), findsOneWidget);
        await tester.enterText(busca, 'aluno teste');
        await tester.pumpAndSettle();
      } else {
        await tocar(find.widgetWithText(Tab, 'Aprovadas'));
      }
      await tocar(find.text('Visualizar').first);
      tester.view.physicalSize = Size(largura, 900);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Aprovar'), findsNothing);
      expect(
        find.textContaining('Aprovada originalmente por: Carla Souza · '),
        findsOneWidget,
      );
      expect(
        find.textContaining('Reaberta por: Fernanda Teste (Coordenação) · '),
        findsOneWidget,
      );
      expect(find.textContaining('Reenviada por: Aluno Teste'), findsOneWidget);

      final chamada = 'PATCH fichas/$id/reabrir';
      await tocar(find.text('Reabrir para correção'));
      expect(tester.takeException(), isNull);
      await tocar(find.text('Reabrir ficha'));
      expect(find.text('Escreva o motivo da reabertura.'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, ' Trocou o dente ');
      await tocar(find.text('Reabrir ficha'));
      await tocar(find.text('Cancelar'));
      expect(adapter.pedidos, isNot(contains(chamada)));

      adapter.reabrirConflita = true;
      await tocar(find.text('Reabrir ficha'));
      await tocar(find.widgetWithText(FilledButton, 'Reabrir'));
      expect(find.text('Ela já foi reaberta.'), findsOneWidget);

      adapter.reabrirConflita = false;
      await tocar(find.text('Reabrir ficha'));
      await tocar(find.widgetWithText(FilledButton, 'Reabrir'));
      expect(adapter.corpos[chamada], {'motivo': 'Trocou o dente'});
      expect(find.text('Ficha reaberta para correção.'), findsOneWidget);
      expect(find.text('Revisar ficha'), findsNothing);
      expect(tester.takeException(), isNull);
      expect(adapter.statusPedidos.last, isNotNull);
      if (admin) expect(adapter.statusPedidos.toSet(), {'APROVADA'});
    });
  }

  group('anular ficha', () {
    final aprovada = {
      ...api['ficha'] as Map<String, dynamic>,
      'status': 'APROVADA',
    };
    final anulada = {
      ...api['ficha'] as Map<String, dynamic>,
      'status': 'ANULADA',
      'anulacao': {
        'motivo': 'Ficha feita no paciente errado.',
        'anulada_por': 'Fernanda Teste',
        'anulada_perfil': 'ADMIN',
        'anulada_em': '2026-12-03T10:00:00',
        'status_anterior': 'APROVADA',
      },
    };

    Future<void> tocar(WidgetTester tester, Finder alvo) async {
      await tester.ensureVisible(alvo);
      await tester.pumpAndSettle();
      await tester.tap(alvo);
      await tester.pumpAndSettle();
    }

    for (final largura in [1440.0, 360.0]) {
      testWidgets('a Coordenação anula com motivo em $largura', (tester) async {
        final id = aprovada['id'];
        final adapter = _FakeApi({
          ...api,
          'ficha': aprovada,
          'fichas_aprovadas': [aprovada],
        })..perfil = 'ADMIN';
        await entrar(tester, adapter);
        await menu(tester, 'Fichas');
        await tocar(tester, find.text('Visualizar').first);
        tester.view.physicalSize = Size(largura, 900);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final chamada = 'PATCH fichas/$id/anular';
        final confirmar = find.widgetWithText(FilledButton, 'Anular ficha');
        await tocar(
          tester,
          find.widgetWithText(OutlinedButton, 'Anular ficha'),
        );
        await tocar(tester, confirmar);
        expect(
          find.text('Explique o motivo com pelo menos 10 caracteres.'),
          findsOneWidget,
        );
        await tester.enterText(
          find.byType(TextField).last,
          ' Ficha feita no paciente errado. ',
        );
        await tocar(tester, confirmar);
        await tocar(tester, find.text('Cancelar'));
        expect(adapter.pedidos, isNot(contains(chamada)));

        // rota ainda inexistente no servidor
        adapter.anularResposta = (404, {'detail': 'Recurso não encontrado.'});
        await tocar(tester, confirmar);
        await tocar(tester, find.widgetWithText(FilledButton, 'Anular'));
        expect(
          find.text('O servidor ainda não permite anular fichas.'),
          findsOneWidget,
        );

        adapter.anularResposta = (409, {'detail': 'A ficha já foi anulada.'});
        await tocar(tester, confirmar);
        await tocar(tester, find.widgetWithText(FilledButton, 'Anular'));
        expect(find.text('A ficha já foi anulada.'), findsOneWidget);

        adapter.anularResposta = (200, const {'status': 'ANULADA'});
        await tocar(tester, confirmar);
        await tocar(tester, find.widgetWithText(FilledButton, 'Anular'));
        expect(adapter.corpos[chamada], {
          'motivo': 'Ficha feita no paciente errado.',
        });
        expect(find.text('Ficha anulada.'), findsOneWidget);
        expect(find.text('Revisar ficha'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('o professor não anula', (tester) async {
      final adapter = _FakeApi({
        ...api,
        'ficha': aprovada,
        'fichas_aprovadas': [aprovada],
      });
      await entrar(tester, adapter);
      await menu(tester, 'Revisões');
      await tocar(tester, find.widgetWithText(Tab, 'Aprovadas'));
      await tocar(tester, find.text('Visualizar').first);
      expect(find.text('Reabrir para correção'), findsOneWidget);
      expect(find.text('Anular ficha'), findsNothing);
    });

    testWidgets('anuladas: lista, aviso com motivo e autor, sem ações', (
      tester,
    ) async {
      final adapter = _FakeApi({
        ...api,
        'ficha': anulada,
        'fichas_aprovadas': <Object>[],
        // um servidor que ignore o filtro não mistura as aprovadas
        'fichas_anuladas': [anulada, aprovada],
      })..perfil = 'ADMIN';
      await entrar(tester, adapter);
      await menu(tester, 'Fichas');
      await tocar(tester, find.text('Anuladas'));
      expect(adapter.statusPedidos.last, 'ANULADA');
      expect(find.text('Fichas anuladas'), findsWidgets);
      expect(find.text('Anulada em'), findsOneWidget);
      expect(find.text('Por Fernanda Teste (Coordenação)'), findsOneWidget);
      expect(find.text('Visualizar'), findsOneWidget);

      await tocar(tester, find.text('Visualizar'));
      expect(find.text('Ficha anulada'), findsOneWidget);
      expect(
        find.textContaining('Motivo: Ficha feita no paciente errado.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Anulada por: Fernanda Teste (Coordenação) · '),
        findsOneWidget,
      );
      expect(
        find.textContaining('Status antes da anulação: Aprovada'),
        findsOneWidget,
      );
      expect(find.text('Reabrir para correção'), findsNothing);
      expect(find.text('Anular ficha'), findsNothing);
      expect(find.text('Aprovar'), findsNothing);
    });

    testWidgets('servidor sem o status: a lista de anuladas avisa', (
      tester,
    ) async {
      final adapter = _FakeApi({...api, 'fichas_aprovadas': <Object>[]})
        ..perfil = 'ADMIN'
        ..anuladasRecusadas = true;
      await entrar(tester, adapter);
      await menu(tester, 'Fichas');
      await tocar(tester, find.text('Anuladas'));
      expect(find.text('Ainda não disponível'), findsOneWidget);
      expect(find.byType(AppErrorState), findsNothing);
      await tocar(tester, find.text('Aprovadas'));
      expect(find.text('Ainda não disponível'), findsNothing);
    });
  });

  for (final ativo in [false, true, null]) {
    testWidgets('aluno com conta ativo=$ativo na ficha aprovada', (
      tester,
    ) async {
      final ficha = api['ficha'] as Map<String, dynamic>;
      final aluno = {...ficha['aluno'] as Map<String, dynamic>};
      if (ativo != null) aluno['ativo'] = ativo;
      final aprovada = {...ficha, 'status': 'APROVADA', 'aluno': aluno};
      final adapter = _FakeApi({
        ...api,
        'ficha': aprovada,
        'fichas_aprovadas': [aprovada],
      });
      await entrar(tester, adapter);
      Future<void> tocar(Finder alvo) async {
        await tester.ensureVisible(alvo);
        await tester.pumpAndSettle();
        await tester.tap(alvo);
        await tester.pumpAndSettle();
      }

      final inativo = ativo == false;
      final marca = inativo ? findsWidgets : findsNothing;
      await menu(tester, 'Revisões');
      await tocar(find.widgetWithText(Tab, 'Aprovadas'));
      expect(find.textContaining('Aluno Teste (inativo)'), marca);
      await tocar(find.text('Visualizar').first);
      // quem fez continua identificado, com a situação da conta
      expect(find.text('Aluno Teste (inativo)'), marca);
      expect(
        find.widgetWithText(AppNotice, 'Aluno inativo'),
        inativo ? findsOneWidget : findsNothing,
      );
      expect(find.textContaining('fica parada em correção'), marca);

      await tocar(find.widgetWithText(Tab, 'Histórico da ficha'));
      expect(find.widgetWithText(AppIdChip, 'Aluno inativo'), marca);
      expect(find.textContaining('Aluno Teste'), findsWidgets);

      await tocar(find.text('Reabrir para correção'));
      expect(
        find.widgetWithText(AppNotice, 'Aluno inativo'),
        inativo ? findsNWidgets(2) : findsNothing,
      );
      await tester.enterText(find.byType(TextField).last, 'Trocou o dente');
      await tocar(find.text('Reabrir ficha'));
      expect(
        find.textContaining('o aluno está com a conta inativa'),
        inativo ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('no celular, aprovar fecha o painel e volta à lista', (
    tester,
  ) async {
    final adapter = _FakeApi(api);
    await entrar(tester, adapter);
    await tester.tap(find.text('Revisar'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aprovar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Aprovar').last);
    await tester.pumpAndSettle();
    expect(find.text('Aprovar ficha?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Aprovar').last);
    await tester.pumpAndSettle();
    expect(find.text('Ficha aprovada.'), findsOneWidget);
    expect(find.text('Revisar ficha'), findsNothing);
    expect(find.text('Aprovar ficha'), findsNothing);
    expect(adapter.corpos['POST fichas/${pendente['id']}/aprovacoes'], {
      'decisao': 'APROVADA',
      'observacao': null,
    });
  });

  testWidgets('falha ao enviar a decisão mantém a tela e o comentário', (
    tester,
  ) async {
    final adapter = _FakeApi(api);
    await entrar(tester, adapter);
    await tester.tap(find.text('Revisar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Rever');
    adapter.falhar = true;
    await tester.tap(find.text('Solicitar correção'));
    await tester.pumpAndSettle();
    expect(find.text('Rever'), findsOneWidget);
    expect(find.text('Solicitar correção'), findsOneWidget);
    expect(find.byType(AppNotice), findsOneWidget);
  });

  testWidgets('ficha já decidida abre só para leitura', (tester) async {
    final adapter = _FakeApi({
      ...api,
      'ficha': {...api['ficha'] as Map<String, dynamic>, 'status': 'APROVADA'},
    });
    await entrar(tester, adapter);
    await tester.tap(find.text('Revisar'));
    await tester.pumpAndSettle();
    for (final largura in [1440.0, 390.0]) {
      tester.view.physicalSize = Size(largura, 900);
      await tester.pumpAndSettle();
      expect(find.text('Última decisão'), findsOneWidget);
      expect(find.text('Aprovar'), findsNothing);
      expect(find.text('Solicitar correção'), findsNothing);
      expect(find.byType(TextField), findsNothing);
    }
  });

  testWidgets('falha ao abrir outra ficha não apaga os detalhes da aberta', (
    tester,
  ) async {
    final adapter = _FakeApi(api);
    await entrar(tester, adapter);
    await tester.tap(find.text('Revisar'));
    await tester.pumpAndSettle();
    final model = tester
        .element(find.textContaining('Revisar ficha').first)
        .read<ProfessorViewModel>();
    final detalhes = model.details;
    expect(detalhes, isNotNull);
    adapter.fichaFalha = true;
    unawaited(model.loadFicha(999));
    await tester.pumpAndSettle();
    expect(model.details, same(detalhes));
  });

  testWidgets('Pacientes abre a busca e o prontuário do paciente', (
    tester,
  ) async {
    await entrar(tester, _FakeApi(api));
    await menu(tester, 'Pacientes');

    expect(find.byType(BuscarPacienteView), findsOneWidget);
    expect(find.text(nomePaciente), findsWidgets);

    await tester.tap(find.text(nomePaciente).first);
    await tester.pumpAndSettle();
    expect(find.text(nomePaciente), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('falha da API mostra aviso e não quebra a tela inicial', (
    tester,
  ) async {
    await entrar(tester, _FakeApi(api, falhar: true));

    expect(tester.takeException(), isNull);
    expect(find.text('Aprovações recentes'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsWidgets);
  });

  test('tempo pendente', () {
    final agora = DateTime(2026, 1, 10, 12);
    String? ha(Duration d) => tempoPendente(agora.subtract(d), agora);
    expect(ha(const Duration(minutes: 5)), 'Enviada agora há pouco');
    expect(ha(const Duration(hours: 1)), 'Pendente há 1 hora');
    expect(ha(const Duration(hours: 5)), 'Pendente há 5 horas');
    expect(ha(const Duration(days: 1)), 'Pendente há 1 dia');
    expect(ha(const Duration(days: 3)), 'Pendente há 3 dias');
    expect(tempoPendente(null, agora), isNull);
  });

  Map<String, Object?> ficha(int n, {String tipo = 'SEMIOLOGIA'}) => {
    ...pendente.cast<String, Object?>(),
    'id': 100 + n,
    'tipo': tipo,
    'enviada_em': DateTime.utc(
      2026,
      1,
      1,
    ).add(Duration(hours: n)).toIso8601String().replaceFirst('Z', ''),
    'paciente': {'id': n, 'nome_completo': 'Paciente $n', 'cpf': '52998224725'},
  };

  Future<void> abrirMenu(WidgetTester tester, String item) async {
    final dica = find.byTooltip(item);
    await tester.tap(
      dica.evaluate().isEmpty ? find.text(item).last : dica.last,
    );
    await tester.pumpAndSettle();
  }

  for (final largura in [360.0, 768.0, 1024.0, 1440.0]) {
    testWidgets('Professor cabe em $largura, claro e escuro, a 130%', (
      tester,
    ) async {
      final adapter = _FakeApi(api)
        ..pendentes = [for (var i = 1; i <= 7; i++) ficha(i)];
      await entrar(tester, adapter);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = Size(largura, 900);
      await tester.pumpAndSettle();
      final tema = tester
          .element(find.text('Olá, Professor!'))
          .read<TemaViewModel>();
      Future<void> conferir() async {
        for (var i = 0; i < 2; i++) {
          expect(tester.takeException(), isNull);
          tema.toggle();
          await tester.pumpAndSettle();
        }
      }

      await conferir();
      await tester.scrollUntilVisible(
        find.text('Informações clínicas confidenciais'),
        300,
        scrollable: find
            .descendant(
              of: find.byType(RefreshIndicator),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await abrirMenu(tester, 'Revisões');
      for (final aba in [
        'Aguardando aprovação',
        'Correção solicitada',
        'Aprovadas',
      ]) {
        final alvo = find.widgetWithText(Tab, aba);
        await tester.ensureVisible(alvo);
        await tester.tap(alvo);
        await tester.pumpAndSettle();
        expect(find.byType(AppStatusChip), findsWidgets);
        expect(
          find.text('Aluno responsável'),
          largura >= 1440 ? findsOneWidget : findsNothing,
        );
        await conferir();
      }
      // rascunho nunca é pedido
      expect(adapter.statusPedidos.toSet(), {
        'AGUARDANDO_APROVACAO',
        'APROVADA',
        'CORRECAO_SOLICITADA',
      });
    });
  }

  testWidgets('listas do Início mostram o status com a cor', (tester) async {
    await entrar(tester, _FakeApi(api));
    for (final largura in [1440.0, 390.0]) {
      tester.view.physicalSize = Size(largura, 2400);
      await tester.pumpAndSettle();
      for (final (titulo, status) in [
        ('Correção solicitada', FichaStatus.correcao),
        ('Aprovações recentes', FichaStatus.aprovada),
      ]) {
        final chip = find.descendant(
          of: find.widgetWithText(AppCard, titulo).last,
          matching: find.byType(AppStatusChip),
        );
        expect(tester.widget<AppStatusChip>(chip).status, status);
        final item = tester.getRect(
          find.ancestor(of: chip, matching: find.byType(AppListItem)),
        );
        // no computador, à direita do nome
        if (largura == 1440) {
          expect(tester.getCenter(chip).dx, greaterThan(item.center.dx));
        }
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('números abrem a lista certa; Início mostra as 5 mais recentes', (
    tester,
  ) async {
    final adapter = _FakeApi(api)
      ..pendentes = [for (var i = 1; i <= 7; i++) ficha(i)];
    await entrar(tester, adapter);
    AppKpiCard numero(String nome) =>
        tester.widget(find.widgetWithText(AppKpiCard, nome));
    expect(numero('Aguardando aprovação').value, '7');
    expect(numero('Correção solicitada').value, '1');
    expect(numero('Pacientes cadastrados').value, '1');
    expect(find.text('Revisar'), findsNWidgets(5));
    expect(find.text('Paciente 7'), findsOneWidget);
    expect(find.text('Paciente 2'), findsNothing);

    for (final (nome, status) in [
      ('Correção solicitada', FichaStatus.correcao),
      ('Aprovadas no mês', FichaStatus.aprovada),
      ('Aguardando aprovação', FichaStatus.aguardando),
    ]) {
      await tester.tap(find.widgetWithText(AppKpiCard, nome));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ListaRevisoesView>(find.byType(ListaRevisoesView)).status,
        status,
      );
      await menu(tester, 'Início');
    }
    await tester.tap(find.byType(AppSearchField));
    await tester.pumpAndSettle();
    expect(find.byType(BuscarPacienteView), findsOneWidget);
  });

  testWidgets('Revisões: filtro, ordem e mostrar mais', (tester) async {
    final adapter = _FakeApi(api)
      ..pendentes = [
        for (var i = 1; i <= 55; i++)
          ficha(i, tipo: i == 3 ? 'Cirurgia' : 'SEMIOLOGIA'),
      ];
    await entrar(tester, adapter);
    await menu(tester, 'Revisões');
    final lista = find.byType(ListaRevisoesView);
    Finder naLista(String texto) => find.descendant(
      of: lista,
      matching: find.text(texto, skipOffstage: false),
    );
    expect(naLista('Paciente 1'), findsOneWidget);
    expect(naLista('Paciente 55'), findsNothing);

    await tester.tap(find.text('Cirurgia (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Paciente 3'), findsOneWidget);
    expect(find.text('Paciente 1'), findsNothing);
    await tester.tap(find.text('Todas (55)'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Ordenar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mais recentes primeiro'));
    await tester.pumpAndSettle();
    expect(naLista('Paciente 55'), findsOneWidget);
    expect(naLista('Paciente 1'), findsNothing);

    await tester.ensureVisible(naLista('Mostrar mais'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mostrar mais'));
    await tester.pumpAndSettle();
    expect(naLista('Paciente 1'), findsOneWidget);
    expect(naLista('Mostrar mais'), findsNothing);
  });

  testWidgets('falha ao abrir a ficha avisa e mantém a lista', (tester) async {
    final adapter = _FakeApi(api)..fichaFalha = true;
    await entrar(tester, adapter);
    for (final tela in ['Início', 'Revisões']) {
      await menu(tester, tela);
      await tester.tap(find.text('Revisar'));
      await tester.pumpAndSettle();
      // só no aviso, não como erro da lista
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.byType(AppErrorState), findsNothing);
      expect(find.text('Revisar'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Revisões: erro permite tentar de novo em cada aba', (
    tester,
  ) async {
    final adapter = _FakeApi(api, falhar: true);
    await entrar(tester, adapter);
    await menu(tester, 'Revisões');
    for (final aba in ['Aguardando aprovação', 'Aprovadas']) {
      adapter.falhar = true;
      await tester.tap(find.widgetWithText(Tab, aba));
      await tester.pumpAndSettle();
      adapter.falhar = false;
      await tester.tap(find.text('Tentar novamente'));
      await tester.pumpAndSettle();
      expect(find.text(nomePaciente), findsOneWidget);
    }
  });

  testWidgets('Sair encerra a sessão e volta ao login', (tester) async {
    await entrar(tester, _FakeApi(api));
    tester.view.reset(); // o login é testado em tela pequena
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sair'));
    await tester.pumpAndSettle();
    expect(find.text('Sair da conta?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sair'));
    await tester.pumpAndSettle();
    expect(find.text('E-mail institucional'), findsOneWidget);
  });
}

Widget _app(_FakeApi adapter) {
  final tokenStore = AuthTokenStore();
  final repository = AutenticacaoRepository(
    apiClient: ApiClient(
      dio: Dio(BaseOptions(baseUrl: 'https://test.invalid/api/v1'))
        ..httpClientAdapter = adapter,
      tokenProvider: () async => tokenStore.accessToken,
    ),
    tokenStore: tokenStore,
  );
  final client = repository.apiClient;
  return MyApp(
    authRepository: repository,
    patientRepository: PacienteRepository(apiClient: client),
    atendimentoRepository: AtendimentoRepository(apiClient: client),
    semiologiaRepository: SemiologiaRepository(apiClient: client),
    professorRepository: ProfessorRepository(apiClient: client),
  );
}

/// API falsa que serve as respostas reais capturadas do backend Flask.
class _FakeApi implements HttpClientAdapter {
  _FakeApi(this.api, {this.falhar = false});

  final Map<String, dynamic> api;
  bool falhar;
  bool fichaFalha = false, reabrirConflita = false;

  /// Resposta de `PATCH fichas/{id}/anular`: código e corpo.
  (int, Object) anularResposta = (200, const {'status': 'ANULADA'});

  /// O servidor ainda não conhece o status `ANULADA` no filtro.
  bool anuladasRecusadas = false;
  String perfil = 'PROFESSOR';
  List<Object?>? pendentes;

  /// Sem marcas definidas, o odontograma falha.
  List<Object?>? marcas;
  final List<String?> statusPedidos = [];
  final List<String> pedidos = [];
  final Map<String, Object?> corpos = {};

  static const _professor = {
    'id': 2,
    'nome': 'Professor Teste',
    'email': 'prof@uninassau.edu.br',
    'perfil': 'PROFESSOR',
    'ativo': true,
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final chave = '${options.method} ${options.path}';
    pedidos.add(chave);
    if (options.data != null) corpos[chave] = options.data;
    final status = options.queryParameters['status'];
    final ficha = api['ficha'] as Map<String, dynamic>;

    Object? corpo;
    var codigo = 200;
    if (chave == 'POST auth/login') {
      corpo = {
        'access_token': 'jwt',
        'token_type': 'bearer',
        'expires_in': 3600,
        'usuario': {..._professor, 'perfil': perfil},
      };
    } else if (chave == 'GET usuarios/me') {
      corpo = {..._professor, 'perfil': perfil};
    } else if (falhar || (fichaFalha && chave.startsWith('GET fichas/'))) {
      codigo = 500;
      corpo = {'detail': 'erro'};
    } else if (chave == 'GET fichas' &&
        status == 'ANULADA' &&
        anuladasRecusadas) {
      statusPedidos.add(status as String?);
      codigo = 422;
      corpo = {'detail': 'status inválido'};
    } else if (chave == 'GET fichas') {
      statusPedidos.add(status as String?);
      corpo = switch (status) {
        'AGUARDANDO_APROVACAO' => pendentes ?? api['fichas_pendentes'],
        'APROVADA' => api['fichas_aprovadas'],
        'CORRECAO_SOLICITADA' => api['fichas_devolvidas'],
        'ANULADA' => api['fichas_anuladas'] ?? <Object>[],
        _ => <Object>[],
      };
    } else if (chave == 'GET fichas/${ficha['id']}') {
      corpo = ficha;
    } else if (marcas != null && chave.endsWith('/odontograma')) {
      corpo = {'registros': marcas};
    } else if (chave == 'GET condicoes-odontologicas') {
      corpo = [
        {'id': 1, 'codigo': 'CARIE', 'nome': 'Cárie', 'ativo': true},
        {
          'id': 2,
          'codigo': 'RESTAURACAO',
          'nome': 'Restauração',
          'ativo': true,
        },
      ];
    } else if (chave == 'GET usuarios') {
      corpo = <Object>[];
    } else if (chave.endsWith('/anular')) {
      (codigo, corpo) = anularResposta;
    } else if (chave.endsWith('/reabrir')) {
      codigo = reabrirConflita ? 409 : 200;
      corpo = reabrirConflita
          ? {'detail': 'Ela já foi reaberta.'}
          : {'id': ficha['id'], 'status': 'CORRECAO_SOLICITADA'};
    } else if (chave.endsWith('/historico')) {
      corpo = api['historico'];
    } else if (chave.endsWith('/aprovacoes') && options.method == 'GET') {
      corpo = api['decisoes'];
    } else if (chave.endsWith('/aprovacoes')) {
      corpo = {
        'message': 'Decisão registrada com sucesso.',
        'novo_status': 'APROVADA',
      };
    } else if (chave.endsWith('/sinais-vitais')) {
      corpo = api['sinais_vitais'];
    } else if (chave == 'GET atendimentos') {
      corpo = api['atendimentos'];
    } else if (chave == 'GET pacientes') {
      corpo = api['pacientes'];
    } else if (chave.endsWith('/prontuario')) {
      corpo = api['prontuario'];
    } else if (chave == 'GET pacientes/${api['paciente_id']}') {
      corpo = (api['pacientes'] as List).first;
    } else {
      codigo = 404;
      corpo = {'detail': 'não mapeado no teste: $chave'};
    }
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
