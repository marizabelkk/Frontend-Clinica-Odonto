import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/core/network/api_client.dart';
import 'package:ondonto_uninassau/core/network/auth_token_store.dart';
import 'package:ondonto_uninassau/main.dart';
import 'package:ondonto_uninassau/core/utils/api_date.dart';
import 'package:ondonto_uninassau/models/dashboard_coordenacao_model.dart';
import 'package:ondonto_uninassau/services/relatorio/relatorio_clinica_pdf.dart';
import 'package:ondonto_uninassau/services/repositories/atendimento_repository.dart';
import 'package:ondonto_uninassau/services/repositories/autenticacao_repository.dart';
import 'package:ondonto_uninassau/services/repositories/dashboard_repository.dart';
import 'package:ondonto_uninassau/services/repositories/paciente_repository.dart';
import 'package:ondonto_uninassau/services/repositories/professor_repository.dart';
import 'package:ondonto_uninassau/services/repositories/semiologia_repository.dart';
import 'package:ondonto_uninassau/ui/components/components.dart';
import 'package:ondonto_uninassau/ui/shell/app_sidebar.dart';
import 'package:ondonto_uninassau/view_models/dashboard_coordenacao_view_model.dart';
import 'package:ondonto_uninassau/view_models/tema_view_model.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<_Api> entrar(
    WidgetTester tester, {
    double largura = 1440,
    _Api? api,
    CompartilhadorPdf compartilhador = const _CompartilhadorFalso(),
  }) async {
    api ??= _Api();
    await tester.pumpWidget(_app(api, compartilhador));
    await _loginAsAdmin(tester);
    tester.view.physicalSize = Size(largura, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();
    return api;
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> abrirPainel(WidgetTester tester) =>
      tocar(tester, find.text('Ver painel'));

  /// Só na lista de alunos ou professores (os destaques repetem nomes).
  Finder naLista(String texto) => find.descendant(
    of: find.byKey(const Key('painel-lista')),
    matching: find.text(texto),
  );

  double topo(WidgetTester tester, String texto) =>
      tester.getTopLeft(naLista(texto)).dy;

  test('somas, ordem e períodos', () {
    final dados = DashboardCoordenacaoModel.fromJson(_numeros);
    expect(dados.fichas.total, 15);
    expect(dados.fichas.correcaoSolicitada, 4);
    expect(dados.atendimentosTotal, 12);
    expect(dados.avaliacoesTotal, 9);
    expect(dados.alunosOrdenados.map((a) => a.nome), [
      'Bruno Lima',
      'Davi Rocha',
      'Ana Aluna',
      'Carla Dias',
    ]);
    expect(dados.professoresOrdenados.map((p) => p.nome), [
      'Rita Professora',
      'Paulo Professor',
    ]);
    expect(dados.desde, isNull);

    DateTime? desde(PeriodoPainel p, int mes) =>
        p.desde(DateTime(2026, mes, 17, 9));
    expect(desde(PeriodoPainel.mes, 12), DateTime(2026, 12));
    expect(desde(PeriodoPainel.semestre, 12), DateTime(2026, 7));
    expect(desde(PeriodoPainel.semestre, 7), DateTime(2026, 7));
    expect(desde(PeriodoPainel.semestre, 6), DateTime(2026));
    expect(desde(PeriodoPainel.ano, 12), DateTime(2026));
    expect(desde(PeriodoPainel.tudo, 6), isNull);
  });

  test('uma resposta atrasada não troca a mais nova', () async {
    final api = _RepositorioManual();
    final model = DashboardCoordenacaoViewModel(repository: api);
    final primeiro = model.load(PeriodoPainel.mes);
    final segundo = model.load(PeriodoPainel.mes);
    api.pedidos[1].complete(_comAlunos(2));
    await segundo;
    api.pedidos[0].completeError(Exception('atrasada'));
    await primeiro;
    expect(model.dashboard(PeriodoPainel.mes)!.alunos, hasLength(2));
    expect(model.erro(PeriodoPainel.mes), isNull);
  });

  testWidgets('o Início resume o mês e mostra os usuários', (tester) async {
    final api = await entrar(tester);
    final agora = DateTime.now();
    expect(
      api.desdes.last,
      DateTime(agora.year, agora.month).toUtc().toIso8601String(),
    );
    expect(find.text('15 fichas no período'), findsOneWidget);
    expect(
      find.textContaining(RegExp('^Período: [a-zç]+ de ${agora.year}\$')),
      findsOneWidget,
    );
    expect(find.text('Alunos ativos'), findsOneWidget);
    for (final nome in [
      'Rascunho',
      'Aguardando aprovação',
      'Correção solicitada',
      'Aprovadas',
      'Atendimentos',
      'Avaliações',
    ]) {
      expect(find.text(nome), findsOneWidget, reason: nome);
    }
    expect(find.text('Somente contas ativas'), findsOneWidget);
    expect(find.text('7 contas cadastradas'), findsOneWidget);
    expect(find.text('Todos · 7'), findsOneWidget);
    expect(find.text('Alunos · 6'), findsOneWidget);
  });

  testWidgets('mostra 5 contas, abre o resto e busca em todas', (tester) async {
    await entrar(tester);
    expect(find.byType(Switch), findsNWidgets(5));
    expect(find.text('Conta 6'), findsNothing);

    await tester.enterText(find.byType(TextField), 'conta 6');
    await tester.pumpAndSettle();
    expect(find.text('Conta 6'), findsOneWidget);
    expect(find.textContaining('Ver as'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Alunos · 6'));
    expect(find.text('Ver as 6 contas'), findsOneWidget);
    await tocar(tester, find.text('Todos · 7'));
    await tocar(tester, find.text('Ver as 7 contas'));
    expect(find.byType(Switch), findsNWidgets(7));
    expect(find.textContaining('Ver as'), findsNothing);
  });

  testWidgets('o resumo troca entre mensal, anual e todos os anos', (
    tester,
  ) async {
    final api = await entrar(tester);
    final agora = DateTime.now();
    final ano = DateTime(agora.year).toUtc().toIso8601String();
    await tocar(tester, find.text('Anual'));
    expect(api.desdes.last, ano);
    expect(find.text('Período: ano de ${agora.year}'), findsOneWidget);

    // a escolha vale ao atualizar e ao voltar; o Painel tem a sua
    await abrirPainel(tester);
    expect(find.text('Semestre'), findsOneWidget);
    expect(find.text('Este ano'), findsNothing);
    expect(
      api.desdes.last,
      DateTime(agora.year, agora.month).toUtc().toIso8601String(),
    );
    await tocar(tester, find.text('Início'));
    expect(api.desdes.last, ano);
    expect(find.text('Período: ano de ${agora.year}'), findsOneWidget);
    await tocar(tester, find.byTooltip('Atualizar'));
    expect(api.desdes.last, ano);

    api.numerosFalham = true;
    await tocar(tester, find.text('Todos os anos'));
    expect(api.desdes.last, isNull);
    expect(find.text('Período: todos os anos'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);
    api.numerosFalham = false;
    await tocar(tester, find.text('Mensal'));
    expect(find.textContaining(' de ${agora.year}'), findsOneWidget);
    expect(find.text('15 fichas no período'), findsOneWidget);
  });

  testWidgets('erro no resumo não esconde os usuários', (tester) async {
    final api = await entrar(tester, api: _Api()..numerosFalham = true);
    expect(find.text('Conta 1'), findsOneWidget);
    expect(find.textContaining('no período'), findsNothing);
    api.numerosFalham = false;
    await tocar(tester, find.text('Tentar novamente'));
    expect(find.text('15 fichas no período'), findsOneWidget);
  });

  testWidgets('erro nos usuários não esconde o resumo', (tester) async {
    final api = await entrar(tester, api: _Api()..usuariosFalham = true);
    expect(find.text('15 fichas no período'), findsOneWidget);
    expect(find.text('Conta 1'), findsNothing);
    expect(find.textContaining('contas cadastradas'), findsNothing);
    api.usuariosFalham = false;
    await tocar(tester, find.text('Tentar novamente'));
    expect(find.text('Conta 1'), findsOneWidget);
  });

  testWidgets('desativar uma conta atualiza o resumo', (tester) async {
    final api = await entrar(tester);
    final antes = api.desdes.length;
    await tocar(tester, find.byType(Switch).first);
    await tocar(tester, find.widgetWithText(FilledButton, 'Desativar'));
    expect(api.desdes.length, antes + 1);
  });

  testWidgets('Ver painel abre o Painel e o Início atualiza na volta', (
    tester,
  ) async {
    final api = await entrar(tester);
    await abrirPainel(tester);
    expect(find.text('Alunos · 4'), findsOneWidget);
    expect(find.byTooltip('Voltar'), findsNothing);
    expect(find.byIcon(Icons.chevron_right), findsNothing);
    final antes = api.desdes.length;
    await tocar(tester, find.text('Início'));
    expect(find.text('Resumo da clínica'), findsOneWidget);
    expect(api.desdes.length, antes + 1);
  });

  testWidgets('o Painel ordena e mostra quem não tem atividade', (
    tester,
  ) async {
    await entrar(tester, largura: 768);
    await abrirPainel(tester);
    expect(find.text('3 em correção'), findsOneWidget);
    expect(find.text('1 em correção'), findsOneWidget);
    expect(find.text('2 aguardando'), findsOneWidget);
    expect(find.text('8 fichas'), findsOneWidget);
    expect(find.text('Matrícula não informada'), findsOneWidget);
    expect(find.text('Sem atividade'), findsOneWidget);
    expect(find.text('Nenhum atendimento iniciado neste mês.'), findsOneWidget);
    expect(topo(tester, 'Bruno Lima'), lessThan(topo(tester, 'Davi Rocha')));
    expect(topo(tester, 'Davi Rocha'), lessThan(topo(tester, 'Ana Aluna')));
    expect(topo(tester, 'Ana Aluna'), lessThan(topo(tester, 'Carla Dias')));

    await tocar(tester, find.text('Professores · 2'));
    expect(
      topo(tester, 'Rita Professora'),
      lessThan(topo(tester, 'Paulo Professor')),
    );
    expect(find.textContaining('Última avaliação: '), findsOneWidget);
    expect(find.text('Nenhuma ficha avaliada neste mês.'), findsOneWidget);
    expect(naLista('Bruno Lima'), findsNothing);
  });

  testWidgets('cada período pede a sua data', (tester) async {
    final api = await entrar(tester);
    await abrirPainel(tester);
    final agora = DateTime.now();
    await tocar(tester, find.text('Semestre'));
    expect(
      api.desdes.last,
      DateTime(agora.year, agora.month <= 6 ? 1 : 7).toUtc().toIso8601String(),
    );
    expect(
      find.text('Nenhum atendimento iniciado neste semestre.'),
      findsOneWidget,
    );
    await tocar(tester, find.text('Tudo'));
    expect(api.desdes.last, isNull);
    expect(find.text('Nenhum atendimento iniciado.'), findsOneWidget);
  });

  testWidgets('servidor sem filtro: some o filtro e avisa o período', (
    tester,
  ) async {
    await entrar(tester, api: _Api()..comFiltro = false);
    expect(find.text('Período: todos os anos'), findsOneWidget);
    expect(find.byType(ChoiceChip).evaluate().length, 6); // só os perfis
    expect(find.text('Mensal'), findsNothing);
    await abrirPainel(tester);
    expect(find.text('Este mês'), findsNothing);
    expect(find.text('Personalizado'), findsNothing);
    expect(find.text('Período: todo o período'), findsOneWidget);
    expect(find.text('Nenhum atendimento iniciado.'), findsOneWidget);
  });

  test('período personalizado: rótulo, fim e pedido', () async {
    final jan = IntervaloPainel.meses(DateTime(2026), DateTime(2026, 10));
    expect(jan.rotulo, 'janeiro a outubro de 2026');
    expect(jan.fim, DateTime(2026, 10, 31));
    expect(jan.fimExclusivo, DateTime(2026, 11));
    expect(
      IntervaloPainel.meses(DateTime(2025, 10), DateTime(2026, 3)).rotulo,
      'outubro de 2025 a março de 2026',
    );
    expect(
      IntervaloPainel.meses(DateTime(2026, 10), DateTime(2026, 10)).rotulo,
      'outubro de 2026',
    );
    expect(
      IntervaloPainel(
        inicio: DateTime(2026, 10),
        fim: DateTime(2026, 11, 15, 18),
      ).rotulo,
      '01/10/2026 a 15/11/2026',
    );
    expect(
      () => IntervaloPainel(inicio: DateTime(2026, 2), fim: DateTime(2026)),
      throwsArgumentError,
    );

    final model = DashboardCoordenacaoViewModel(
      repository: _RepositorioManual(),
    );
    final hoje = DateTime(2026, 12, 4, 15);
    expect(model.intervalo(PeriodoPainel.personalizado, hoje), (null, null));
    unawaited(model.escolherPersonalizado(jan));
    expect(model.intervalo(PeriodoPainel.personalizado, hoje), (
      DateTime(2026),
      DateTime(2026, 11),
    ));
    // até hoje ou depois: a data final não muda nada e não vai
    unawaited(
      model.escolherPersonalizado(
        IntervaloPainel.meses(DateTime(2026, 10), DateTime(2026, 12)),
      ),
    );
    expect(model.intervalo(PeriodoPainel.personalizado, hoje), (
      DateTime(2026, 10),
      null,
    ));
  });

  test('destaques: empates, zeros e o que vem da API', () {
    final dados = DashboardCoordenacaoModel.fromJson(_numeros);
    expect(dados.alunoMaisAprovacoes!.nomesTexto, 'Bruno Lima');
    expect(dados.alunoMaisAprovacoes!.total, 3);
    expect(dados.alunoMaisAtendimentos!.total, 8);
    expect(dados.professorMaisAprovacoes!.nomesTexto, 'Rita Professora');
    expect(dados.atendimentosNoPeriodo, 12);
    expect(dados.atendimentosCompletos, isFalse);

    final empate = DestaqueModel.maior(
      ['Carla', 'ana', 'Bruno'],
      (nome) => nome == 'Carla' ? 1 : 2,
      (nome) => nome,
    );
    expect(empate!.nomesTexto, 'ana e Bruno');
    expect(DestaqueModel.maior(['Ana'], (_) => 0, (n) => n), isNull);

    final daApi = DashboardCoordenacaoModel.fromJson({
      ..._numeros,
      'estatisticas': {
        'usuarios_total': 50,
        'atendimentos_total': 40,
        'destaques': {
          'aluno_mais_fichas_aprovadas': [
            {'id': 7, 'nome': 'Eva Inativa', 'total': 9},
          ],
          'professor_mais_aprovacoes': 'formato errado',
        },
      },
    });
    expect(daApi.estatisticas.usuariosTotal, 50);
    expect(daApi.estatisticas.pacientesTotal, isNull);
    expect(daApi.atendimentosNoPeriodo, 40);
    expect(daApi.alunoMaisAprovacoes!.nomesTexto, 'Eva Inativa');
    // formato inesperado: calcula pela lista
    expect(daApi.professorMaisAprovacoes!.nomesTexto, 'Rita Professora');
  });

  testWidgets('o Painel mostra as estatísticas gerais', (tester) async {
    final api = await entrar(tester);
    await abrirPainel(tester);
    Finder caixa(String titulo) => find.ancestor(
      of: find.text(titulo),
      matching: find.byType(MergeSemantics),
    );
    String valores(String titulo) => tester
        .widgetList<Text>(
          find.descendant(of: caixa(titulo), matching: find.byType(Text)),
        )
        .map((t) => t.data)
        .join(' | ');

    expect(find.text('Estatísticas gerais'), findsOneWidget);
    expect(
      valores('Aluno com mais fichas aprovadas'),
      'Aluno com mais fichas aprovadas | Bruno Lima | 3 fichas aprovadas',
    );
    expect(
      valores('Aluno com mais atendimentos'),
      'Aluno com mais atendimentos | Bruno Lima | 8 atendimentos',
    );
    expect(
      valores('Professor que mais aprovou'),
      'Professor que mais aprovou | Rita Professora | 5 aprovações',
    );
    // sem os totais da API, o app conta as listas
    expect(valores('Usuários cadastrados'), contains('| 7 |'));
    expect(valores('Pacientes cadastrados'), contains('| 3 |'));
    expect(
      valores('Atendimentos no período'),
      contains('12 | Somente alunos com conta ativa'),
    );
    expect(find.textContaining('Destaques entre as contas ativas'), findsOne);

    api.estatisticas = {
      'usuarios_total': 50,
      'pacientes_total': 120,
      'atendimentos_total': 40,
      'destaques': {
        'aluno_mais_fichas_aprovadas': [
          {'id': 7, 'nome': 'Eva Inativa', 'total': 9},
          {'id': 2, 'nome': 'Bruno Lima', 'total': 9},
        ],
        'aluno_mais_atendimentos': [
          {'id': 2, 'nome': 'Bruno Lima', 'total': 8},
        ],
        'professor_mais_aprovacoes': [
          {'id': 9, 'nome': 'Rita Professora', 'total': 5},
        ],
      },
    };
    await tocar(tester, find.byTooltip('Atualizar'));
    expect(
      valores('Aluno com mais fichas aprovadas'),
      contains('Eva Inativa e Bruno Lima | 9 fichas aprovadas'),
    );
    expect(valores('Usuários cadastrados'), contains('| 50 |'));
    expect(valores('Pacientes cadastrados'), contains('| 120 |'));
    expect(
      valores('Atendimentos no período'),
      contains('40 | De todos os alunos'),
    );
    expect(
      find.textContaining('Destaques entre as contas ativas'),
      findsNothing,
    );
  });

  testWidgets('período personalizado por meses, com e sem a data final', (
    tester,
  ) async {
    final api = await entrar(tester);
    await abrirPainel(tester);
    final agora = DateTime.now();
    final antes = api.desdes.length;

    // desistir não muda nada
    await tocar(tester, find.text('Personalizado'));
    expect(find.text('Escolher período'), findsOneWidget);
    await tocar(tester, find.text('Cancelar'));
    expect(api.desdes.length, antes);
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Este mês'))
          .selected,
      isTrue,
    );

    // o mês final antes do inicial não é aceito
    final passado = agora.year - 1;
    Future<void> escolherAno(String campo, int de, int para) async {
      await tocar(tester, find.byKey(ValueKey('$campo-ano-$de')));
      await tocar(tester, find.text('$para').last);
    }

    await tocar(tester, find.text('Personalizado'));
    await escolherAno('Até', agora.year, passado);
    await tocar(tester, find.text('Aplicar'));
    expect(find.text('O mês final vem antes do inicial.'), findsOneWidget);

    // janeiro até o mês atual, no ano passado
    await escolherAno('De', agora.year, passado);
    await tocar(tester, find.text('Aplicar'));
    expect(find.text('Escolher período'), findsNothing);
    expect(api.desdes.last, DateTime(passado).toUtc().toIso8601String());
    expect(
      api.ates.last,
      DateTime(passado, agora.month + 1).toUtc().toIso8601String(),
    );
    final rotulo = IntervaloPainel.meses(
      DateTime(passado),
      DateTime(passado, agora.month),
    ).rotulo;
    expect(find.text('Período: $rotulo'), findsOneWidget);
    expect(find.text('Nenhum atendimento iniciado no período.'), findsOne);
    // o servidor ainda não aplica a data final: avisa
    expect(find.text('Data final ainda não aplicada'), findsOneWidget);
    expect(
      find.textContaining('vão de 01/01/$passado até hoje'),
      findsOneWidget,
    );

    api.comFim = true;
    await tocar(tester, find.byTooltip('Atualizar'));
    expect(find.text('Data final ainda não aplicada'), findsNothing);
    expect(find.text('Período: $rotulo'), findsOneWidget);
  });

  testWidgets('período personalizado por datas', (tester) async {
    final api = await entrar(tester);
    await abrirPainel(tester);
    final hoje = DateTime.now();
    await tocar(tester, find.text('Personalizado'));
    await tocar(tester, find.text('Por datas'));
    await tocar(tester, find.text('Aplicar'));
    expect(find.text('Escolha a data inicial e a final.'), findsOneWidget);
    for (final campo in ['Data inicial', 'Data final']) {
      await tocar(tester, find.text('$campo: escolher'));
      await tocar(tester, find.text('OK'));
    }
    await tocar(tester, find.text('Aplicar'));
    // termina hoje: a data final não vai
    expect(
      api.desdes.last,
      DateTime(hoje.year, hoje.month, hoje.day).toUtc().toIso8601String(),
    );
    expect(api.ates.last, isNull);
    expect(find.text('Período: ${formatarData(hoje)}'), findsOneWidget);
    expect(find.text('Data final ainda não aplicada'), findsNothing);
  });

  testWidgets('exporta o relatório em PDF com as partes escolhidas', (
    tester,
  ) async {
    final compartilhador = _CompartilhadorFalso.gravando();
    await entrar(tester, compartilhador: compartilhador);
    await abrirPainel(tester);

    await tocar(tester, find.byTooltip('Exportar relatório em PDF'));
    expect(find.text('Exportar relatório em PDF'), findsOneWidget);
    final periodo = nomeMes(DateTime.now());
    expect(find.text('Período: $periodo'), findsWidgets);

    // sem nenhuma parte, não gera
    for (final secao in SecaoRelatorio.values) {
      await tocar(tester, find.widgetWithText(CheckboxListTile, secao.label));
    }
    expect(find.text('Escolha ao menos uma parte.'), findsOneWidget);
    final gerar = find.widgetWithText(FilledButton, 'Gerar PDF');
    expect(tester.widget<FilledButton>(gerar).onPressed, isNull);

    await tocar(tester, find.widgetWithText(CheckboxListTile, 'Alunos'));
    // o PDF é montado de verdade
    await tocar(tester, gerar);
    final (bytes, nome) = compartilhador.arquivos.single;
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(nome, nomeArquivoRelatorio(periodo));
    expect(nome, startsWith('relatorio-clinica-'));
  });

  testWidgets('falha ao gerar o PDF avisa sem sair do Painel', (tester) async {
    await entrar(
      tester,
      compartilhador: const _CompartilhadorFalso(falha: true),
    );
    await abrirPainel(tester);
    await tocar(tester, find.byTooltip('Exportar relatório em PDF'));
    await tocar(tester, find.widgetWithText(FilledButton, 'Gerar PDF'));
    expect(find.text('Não foi possível gerar o relatório.'), findsOneWidget);
    expect(naLista('Bruno Lima'), findsOneWidget);
  });

  testWidgets('erro no Painel permite tentar de novo', (tester) async {
    final api = await entrar(tester);
    await abrirPainel(tester);
    api.numerosFalham = true;
    await tocar(tester, find.byTooltip('Atualizar'));
    expect(find.text('Bruno Lima'), findsNothing);
    expect(find.text('Estatísticas gerais'), findsNothing);
    api.numerosFalham = false;
    await tocar(tester, find.text('Tentar novamente'));
    expect(naLista('Bruno Lima'), findsOneWidget);
  });

  for (final largura in [360.0, 768.0, 1024.0, 1440.0, 1920.0]) {
    testWidgets('Início e Painel cabem em $largura, claro e escuro, a 130%', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await entrar(tester, largura: largura);
      final tema = tester
          .element(find.text('Resumo da clínica'))
          .read<TemaViewModel>();
      Future<void> conferir() async {
        for (var i = 0; i < 2; i++) {
          expect(tester.takeException(), isNull);
          tema.toggle();
          await tester.pumpAndSettle();
        }
      }

      await conferir();
      if (largura == 1920) {
        // centralizado à direita do menu
        final card = tester.getRect(
          find.ancestor(
            of: find.text('Resumo da clínica'),
            matching: find.byType(AppCard),
          ),
        );
        final menu = tester.getRect(find.byType(AppSidebar)).right;
        expect(card.width, 1280);
        expect(card.center.dx, closeTo((menu + largura) / 2, 1));
      }
      await abrirPainel(tester);
      await conferir();
      await tocar(tester, find.text('Professores · 2'));
      await conferir();
    });
  }
}

final _usuarios = [
  for (var i = 1; i <= 7; i++)
    {
      'id': i,
      'nome': 'Conta $i',
      'email': 'conta$i@uninassau.edu.br',
      'perfil': i == 7 ? 'PROFESSOR' : 'ALUNO',
      'ativo': true,
    },
];

Map<String, Object?> _aluno(
  int id,
  String nome, {
  int atendimentos = 0,
  Map<String, int> fichas = const {},
  String? matricula,
}) => {
  'id': id,
  'nome': nome,
  'matricula': matricula,
  'atendimentos_total': atendimentos,
  'atendimentos_em_andamento': atendimentos > 0 ? 1 : 0,
  'atendimentos_finalizados': atendimentos > 0 ? atendimentos - 1 : 0,
  'fichas': fichas,
  'ultimo_atendimento_em': atendimentos > 0 ? '2026-11-30T12:00:00' : null,
};

final _numeros = <String, dynamic>{
  'alunos': [
    _aluno(
      1,
      'Ana Aluna',
      matricula: 'OD2026A',
      atendimentos: 2,
      fichas: {'aguardando_aprovacao': 2, 'aprovada': 1},
    ),
    _aluno(
      2,
      'Bruno Lima',
      matricula: 'OD2026B',
      atendimentos: 8,
      fichas: {'correcao_solicitada': 3, 'rascunho': 2, 'aprovada': 3},
    ),
    _aluno(3, 'Carla Dias'),
    _aluno(
      4,
      'Davi Rocha',
      matricula: 'OD2026D',
      atendimentos: 2,
      fichas: {'correcao_solicitada': 1, 'aguardando_aprovacao': 3},
    ),
  ],
  'professores': [
    {'id': 8, 'nome': 'Paulo Professor'},
    {
      'id': 9,
      'nome': 'Rita Professora',
      'avaliacoes_total': 9,
      'fichas_aprovadas': 5,
      'correcoes_solicitadas': 4,
      'ultima_avaliacao_em': '2026-11-30T12:00:00',
    },
  ],
};

DashboardCoordenacaoModel _comAlunos(int total) =>
    DashboardCoordenacaoModel.fromJson({
      'alunos': [for (var i = 0; i < total; i++) _aluno(i, 'Aluno $i')],
      'desde': '2026-12-01T03:00:00',
    });

class _RepositorioManual implements DashboardRepository {
  final pedidos = <Completer<DashboardCoordenacaoModel>>[];

  @override
  ApiClient get apiClient => throw UnimplementedError();

  @override
  Future<DashboardCoordenacaoModel> getCoordenacao({
    DateTime? desde,
    DateTime? ate,
  }) {
    pedidos.add(Completer());
    return pedidos.last.future;
  }
}

Future<void> _loginAsAdmin(WidgetTester tester) async {
  await tester.enterText(
    find.byType(TextFormField).at(0),
    'coord@uninassau.edu.br',
  );
  await tester.enterText(find.byType(TextFormField).at(1), 'senha');
  final submit = find.widgetWithText(FilledButton, 'Entrar');
  await tester.ensureVisible(submit);
  await tester.tap(submit);
  await tester.pumpAndSettle();
}

Widget _app(_Api api, CompartilhadorPdf compartilhador) {
  final tokenStore = AuthTokenStore();
  final dio = Dio(BaseOptions(baseUrl: 'https://test.invalid/api/v1'))
    ..httpClientAdapter = api;
  final repository = AutenticacaoRepository(
    apiClient: ApiClient(
      dio: dio,
      tokenProvider: () async => tokenStore.accessToken,
    ),
    tokenStore: tokenStore,
  );
  final apiClient = repository.apiClient;
  return MyApp(
    authRepository: repository,
    patientRepository: PacienteRepository(apiClient: apiClient),
    atendimentoRepository: AtendimentoRepository(apiClient: apiClient),
    semiologiaRepository: SemiologiaRepository(apiClient: apiClient),
    professorRepository: ProfessorRepository(apiClient: apiClient),
    compartilhadorPdf: compartilhador,
  );
}

/// Guarda o PDF em vez de abrir o compartilhamento do sistema.
class _CompartilhadorFalso implements CompartilhadorPdf {
  const _CompartilhadorFalso({this.falha = false}) : arquivos = const [];

  _CompartilhadorFalso.gravando() : falha = false, arquivos = [];

  final bool falha;
  final List<(Uint8List, String)> arquivos;

  @override
  Future<void> compartilhar(Uint8List bytes, String nomeArquivo) async {
    if (falha) throw Exception('sem plugin');
    arquivos.add((bytes, nomeArquivo));
  }
}

class _Api implements HttpClientAdapter {
  bool numerosFalham = false, usuariosFalham = false, comFiltro = true;

  /// Se o servidor já aplica e devolve a data final.
  bool comFim = false;

  /// Bloco `estatisticas` da resposta; null = o servidor ainda não manda.
  Map<String, Object?>? estatisticas;

  /// Período de cada pedido de números; null = sem filtro.
  final desdes = <String?>[];
  final ates = <String?>[];

  static const _admin = {
    'id': 99,
    'nome': 'Fernanda Teste',
    'email': 'coord@uninassau.edu.br',
    'perfil': 'ADMIN',
    'ativo': true,
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final desde = options.queryParameters['desde'] as String?;
    final ate = options.queryParameters['ate'] as String?;
    if (options.path == 'dashboard/coordenacao') {
      desdes.add(desde);
      ates.add(ate);
    }
    final (int status, Object body) = switch ((options.method, options.path)) {
      ('POST', 'auth/login') => (
        200,
        {'access_token': 'jwt', 'token_type': 'bearer', 'usuario': _admin},
      ),
      ('GET', 'usuarios/me') => (200, _admin),
      ('GET', 'usuarios') =>
        usuariosFalham ? (500, {'detail': 'erro'}) : (200, _usuarios),
      ('PATCH', 'usuarios/1/status') => (
        200,
        {..._usuarios.first, ...options.data as Map},
      ),
      ('GET', 'dashboard/coordenacao') =>
        numerosFalham
            ? (500, {'detail': 'erro'})
            : (
                200,
                {
                  ..._numeros,
                  if (comFiltro) 'desde': ?desde,
                  if (comFim) 'ate': ?ate,
                  'estatisticas': ?estatisticas,
                },
              ),
      ('GET', 'pacientes') => (
        200,
        [
          for (var i = 1; i <= 3; i++)
            {'id': i, 'nome_completo': 'Paciente $i'},
        ],
      ),
      _ => (404, {'detail': 'não mapeado'}),
    };
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
