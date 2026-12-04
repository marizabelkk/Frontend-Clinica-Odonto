import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/core/network/api_client.dart';
import 'package:ondonto_uninassau/core/network/api_errors.dart';
import 'package:ondonto_uninassau/core/theme/app_theme.dart';
import 'package:ondonto_uninassau/models/odontograma_model.dart';
import 'package:ondonto_uninassau/services/repositories/odontograma_repository.dart';
import 'package:ondonto_uninassau/view_models/odontograma_view_model.dart';
import 'package:ondonto_uninassau/view_models/tema_view_model.dart';
import 'package:ondonto_uninassau/views/odontograma/odontograma_view.dart';
import 'package:provider/provider.dart';

/// Prontuário 111, atendimento aberto 50:
/// - 1: cárie aprovada no dente 11 (atendimento 40), sem mudança;
/// - 2: cárie aprovada no 21, com remoção pedida (6) neste atendimento;
/// - 3: cárie no 12, trocada por restauração (4) já aprovada;
/// - 5: marca nova no 16, editada de mesial para oclusal;
/// - 8: condição no 26 removida (7) com aprovação;
/// - 9: marca no 18 apagada neste atendimento (só no histórico).
const _registros = [
  {
    'id': 1,
    'atendimento_id': 40,
    'numero_dente': 11,
    'face': 'VESTIBULAR',
    'condicao_id': 2,
    'situacao': 'APROVADA',
  },
  {
    'id': 2,
    'atendimento_id': 40,
    'numero_dente': 21,
    'face': 'MESIAL',
    'condicao_id': 2,
    'situacao': 'APROVADA',
  },
  {
    'id': 3,
    'atendimento_id': 30,
    'numero_dente': 12,
    'face': 'DISTAL',
    'condicao_id': 2,
    'situacao': 'APROVADA',
  },
  {
    'id': 4,
    'atendimento_id': 40,
    'numero_dente': 12,
    'face': 'DISTAL',
    'condicao_id': 7,
    'situacao': 'APROVADA',
    'substitui_id': 3,
    'motivo': 'Foi restaurado',
  },
  {
    'id': 5,
    'atendimento_id': 50,
    'numero_dente': 16,
    'face': 'OCLUSAL',
    'condicao_id': 2,
    'situacao': 'RASCUNHO',
  },
  {
    'id': 6,
    'atendimento_id': 50,
    'numero_dente': 21,
    'face': 'MESIAL',
    'condicao_id': 2,
    'situacao': 'RASCUNHO',
    'tipo': 'REMOCAO',
    'substitui_id': 2,
    'motivo': 'Restaurada em outra clínica',
  },
  {
    'id': 7,
    'atendimento_id': 40,
    'numero_dente': 26,
    'face': 'OCLUSAL',
    'condicao_id': 2,
    'situacao': 'APROVADA',
    'tipo': 'REMOCAO',
    'substitui_id': 8,
    'motivo': 'Diagnóstico revisto',
  },
  {
    'id': 8,
    'atendimento_id': 30,
    'numero_dente': 26,
    'face': 'OCLUSAL',
    'condicao_id': 2,
    'situacao': 'APROVADA',
  },
];

Map<String, Object?> _estado(int dente, String face, int condicao) => {
  'numero_dente': dente,
  'face': face,
  'condicao_id': condicao,
};

final _eventos = [
  {
    'registro_id': 5,
    'atendimento_id': 50,
    'acao': 'CRIADA',
    'depois': _estado(16, 'MESIAL', 2),
    'usuario_nome': 'Joana Silva',
    'criado_em': '2026-12-01T10:00:00',
  },
  {
    'registro_id': 5,
    'atendimento_id': 50,
    'acao': 'EDITADA',
    'antes': _estado(16, 'MESIAL', 2),
    'depois': _estado(16, 'OCLUSAL', 2),
    'usuario_nome': 'Joana Silva',
    'criado_em': '2026-12-01T10:05:00',
  },
  {
    'registro_id': 9,
    'atendimento_id': 50,
    'acao': 'CRIADA',
    'depois': _estado(18, 'DISTAL', 7),
  },
  {
    'registro_id': 9,
    'atendimento_id': 50,
    'acao': 'EXCLUIDA',
    'antes': _estado(18, 'DISTAL', 7),
  },
  // fora do formato: ignorados
  {
    'registro_id': 'x',
    'atendimento_id': 50,
    'acao': 'CRIADA',
    'depois': _estado(11, 'MESIAL', 2),
  },
  {'registro_id': 10, 'atendimento_id': 50, 'acao': 'CRIADA'},
  'texto',
];

const _historico = 'GET prontuarios/111/odontograma/historico';
const _substituir = 'POST atendimentos/50/odontograma/registros/1/substituir';
const _remover = 'POST atendimentos/50/odontograma/registros/1/remover';
const _rotaDesconhecida = (404, {'detail': 'Recurso não encontrado.'});

class _Api implements HttpClientAdapter {
  final Map<String, (int, Object?)> respostas = {
    _historico: (200, {'eventos': _eventos}),
  };
  final List<String> chamadas = [];
  final Map<String, Object?> corpos = {};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final chave = '${options.method} ${options.path}';
    chamadas.add(chave);
    corpos[chave] = options.data;
    final (codigo, corpo) =
        respostas[chave] ??
        switch (chave) {
          'GET prontuarios/111/odontograma' => (200, {'registros': _registros}),
          'GET condicoes-odontologicas' => (
            200,
            [
              {'id': 2, 'codigo': 'CARIE', 'nome': 'Cárie', 'ativo': true},
              {
                'id': 7,
                'codigo': 'RESTAURACAO',
                'nome': 'Restauração',
                'ativo': true,
              },
            ],
          ),
          _substituir || _remover => (
            201,
            {
              'id': 20,
              'atendimento_id': 50,
              'numero_dente': 11,
              'face': 'VESTIBULAR',
              'condicao_id': 7,
              'substitui_id': 1,
            },
          ),
          'DELETE atendimentos/50/odontograma/registros/6' => (204, null),
          final outra => (500, {'detail': 'não mapeado: $outra'}),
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

OdontogramaRepository _repositorio(_Api api) => OdontogramaRepository(
  apiClient: ApiClient(
    dio: Dio(BaseOptions(baseUrl: 'https://test.invalid/api/v1'))
      ..httpClientAdapter = api,
  ),
);

DioException _erro(int codigo, Object? corpo) => DioException(
  requestOptions: RequestOptions(),
  response: Response(
    requestOptions: RequestOptions(),
    statusCode: codigo,
    data: corpo,
  ),
);

void main() {
  group('rotaInexistente', () {
    test('só a rota desconhecida do servidor, não o recurso faltando', () {
      expect(
        rotaInexistente(_erro(404, {'detail': 'Recurso não encontrado.'})),
        isTrue,
      );
      expect(rotaInexistente(_erro(404, null)), isTrue);
      expect(rotaInexistente(_erro(405, {'detail': 'Método'})), isTrue);
      expect(
        rotaInexistente(_erro(404, {'detail': 'Ficha não encontrada.'})),
        isFalse,
      );
      expect(rotaInexistente(_erro(500, null)), isFalse);
      expect(rotaInexistente(StateError('x')), isFalse);
    });
  });

  group('modelos', () {
    test('registro sem os campos novos é uma marca comum', () {
      final r = OdontogramaRegistroModel.fromJson(
        Map<String, dynamic>.from(_registros.first),
      );
      expect(r.tipo, TipoRegistro.marca);
      expect(r.mudaAprovada, isFalse);
      expect(r.motivo, isNull);
      final remocao = OdontogramaRegistroModel.fromJson(
        Map<String, dynamic>.from(_registros[5]),
      );
      expect(remocao.tipo, TipoRegistro.remocao);
      expect(remocao.substituiId, 2);
      expect(remocao.motivo, 'Restaurada em outra clínica');
    });

    test('evento: ação desconhecida vira "Alteração"', () {
      final e = EventoOdontogramaModel.tentar({
        'registro_id': 1,
        'atendimento_id': 2,
        'acao': 'MESCLADA',
        'depois': _estado(11, 'MESIAL', 2),
      })!;
      expect(e.acao, AcaoOdontograma.desconhecida);
      expect(e.acao.label, 'Alteração');
      expect(e.numeroDente, 11);
      expect(
        EventoOdontogramaModel.tentar({
          'registro_id': 1,
          'atendimento_id': 2,
          'depois': _estado(11, 'NENHUMA', 2),
        }),
        isNull,
      );
    });
  });

  group('OdontogramaRepository', () {
    test('histórico aceita lista ou objeto e ignora itens estranhos', () async {
      final api = _Api();
      final repo = _repositorio(api);
      expect(await repo.listHistorico(111), hasLength(4));
      api.respostas[_historico] = (200, _eventos.take(2).toList());
      expect(await repo.listHistorico(111), hasLength(2));
    });

    test('rota que não existe vira recurso indisponível', () async {
      final api = _Api()..respostas[_historico] = _rotaDesconhecida;
      final repo = _repositorio(api);
      await expectLater(
        repo.listHistorico(111),
        throwsA(isA<OdontogramaRecursoIndisponivel>()),
      );
      api.respostas[_historico] = (
        404,
        {'detail': 'Prontuário não encontrado.'},
      );
      await expectLater(repo.listHistorico(111), throwsA(isA<DioException>()));
      api.respostas[_remover] = (405, {'detail': 'Método'});
      await expectLater(
        repo.removerAprovada(atendimentoId: 50, registroId: 1, motivo: 'x'),
        throwsA(isA<OdontogramaRecursoIndisponivel>()),
      );
    });
  });

  group('OdontogramaViewModel', () {
    late _Api api;
    late OdontogramaViewModel model;

    setUp(() {
      api = _Api();
      model = OdontogramaViewModel(repository: _repositorio(api));
    });

    Set<int> ids(Iterable<OdontogramaRegistroModel> r) => {
      for (final x in r) x.id,
    };

    test('o mapa mostra só o que vale agora', () async {
      await model.load(prontuarioId: 111, atendimentoId: 50);
      expect(ids(model.vigentes), {1, 2, 4, 5});
      expect(model.registrosPorDente.keys.toSet(), {11, 21, 12, 16});
      model.selectTooth(21);
      expect(ids(model.selectedToothRegistros), {2, 6});
      model.selectTooth(26);
      expect(model.selectedToothRegistros, isEmpty);
    });

    test('quem pode ser alterado e o que está pendente', () async {
      await model.load(prontuarioId: 111, atendimentoId: 50);
      final r = model.registro;
      expect(model.mudancaPendente(r(2)!)?.id, 6);
      expect(model.mudancaPendente(r(1)!), isNull);
      expect(model.podeMudarAprovada(r(1)!, 50), isTrue);
      expect(model.podeMudarAprovada(r(4)!, 50), isTrue);
      expect(model.podeMudarAprovada(r(2)!, 50), isFalse, reason: 'pendente');
      expect(model.podeMudarAprovada(r(5)!, 50), isFalse, reason: 'rascunho');
      expect(model.podeMudarAprovada(r(1)!, 40), isFalse, reason: 'mesmo');
      expect(model.podeMudarAprovada(r(1)!, null), isFalse);
    });

    test('histórico: versão original, por dente e por atendimento', () async {
      await model.load(prontuarioId: 111, atendimentoId: 50);
      expect(model.historicoDisponivel, isTrue);
      expect(model.estadoOriginal(model.registro(5)!)?.face, FaceDente.mesial);
      expect(model.estadoOriginal(model.registro(1)!), isNull);
      expect(model.eventosDoDente(16).first.acao, AcaoOdontograma.editada);
      expect(
        model.eventosDoAtendimento(50).map((e) => e.acao),
        contains(AcaoOdontograma.excluida),
      );
    });

    test('sem histórico no servidor, o mapa carrega igual', () async {
      api.respostas[_historico] = _rotaDesconhecida;
      await model.load(prontuarioId: 111, atendimentoId: 50);
      expect(model.errorMessage, isNull);
      expect(model.historicoDisponivel, isFalse);
      expect(model.historico, isEmpty);
      expect(ids(model.vigentes), {1, 2, 4, 5});
    });

    test('altera e remove nas rotas novas, com o motivo', () async {
      await model.load(prontuarioId: 111, atendimentoId: 50);
      const input = OdontogramaRegistroInput(
        numeroDente: 11,
        face: FaceDente.vestibular,
        condicaoId: 7,
      );
      final aprovada = model.registro(1)!;
      expect(
        await model.alterarAprovada(aprovada, input, motivo: 'Foi restaurado'),
        isNull,
      );
      expect(api.corpos[_substituir], {
        ...input.toJson(),
        'motivo': 'Foi restaurado',
      });
      expect(
        await model.removerAprovada(aprovada, motivo: 'Diagnóstico revisto'),
        isNull,
      );
      expect(api.corpos[_remover], {'motivo': 'Diagnóstico revisto'});
    });

    test('sem a rota, explica o caminho e esconde a opção', () async {
      api.respostas[_remover] = _rotaDesconhecida;
      await model.load(prontuarioId: 111, atendimentoId: 50);
      final aprovada = model.registro(1)!;
      final erro = await model.removerAprovada(
        aprovada,
        motivo: 'Motivo longo',
      );
      expect(erro, contains('ainda não permite'));
      expect(model.mudancaAprovadaDisponivel, isFalse);
      expect(model.podeMudarAprovada(aprovada, 50), isFalse);
      // Ao abrir de novo, tenta outra vez.
      await model.load(prontuarioId: 111, atendimentoId: 50);
      expect(model.mudancaAprovadaDisponivel, isTrue);
    });
  });

  group('telas', () {
    Future<OdontogramaViewModel> abrir(
      WidgetTester tester,
      _Api api, {
      Widget? tela,
    }) async {
      tester.view.physicalSize = const Size(1440, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final model = OdontogramaViewModel(repository: _repositorio(api));
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: model),
            ChangeNotifierProvider(create: (_) => TemaViewModel()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home:
                tela ??
                const OdontogramaView(
                  prontuarioId: 111,
                  atendimentoId: 50,
                  canEdit: true,
                  pacienteNome: 'Bruno Lima',
                ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return model;
    }

    Future<void> tocar(WidgetTester tester, Finder alvo) async {
      await tester.ensureVisible(alvo);
      await tester.pumpAndSettle();
      await tester.tap(alvo);
      await tester.pumpAndSettle();
    }

    Finder dente(int numero) => find.byKey(Key('dente-$numero'));
    final motivo = find.byKey(const Key('odontograma-motivo'));

    testWidgets('alterar condição aprovada pede motivo e mudança', (
      tester,
    ) async {
      final api = _Api();
      await abrir(tester, api);
      await tocar(tester, dente(11));
      await tocar(tester, find.byTooltip('Alterar condição aprovada'));
      expect(find.text('Alterar condição aprovada · dente 11'), findsOneWidget);
      await tester.enterText(motivo, 'Restaurada na clínica');
      await tocar(tester, find.text('Salvar'));
      expect(
        find.text('Nada mudou em relação à condição aprovada.'),
        findsOneWidget,
      );
      await tocar(tester, find.byKey(const Key('odontograma-condicao')));
      await tester.tap(find.text('Restauração').last);
      await tester.pumpAndSettle();
      await tester.enterText(motivo, 'curto');
      await tocar(tester, find.text('Salvar'));
      expect(api.chamadas, isNot(contains(_substituir)));
      await tester.enterText(motivo, 'Restaurada na clínica');
      await tocar(tester, find.text('Salvar'));
      expect(api.corpos[_substituir], containsPair('condicao_id', 7));
      expect(
        api.corpos[_substituir],
        containsPair('motivo', 'Restaurada na clínica'),
      );
      expect(
        find.text('Alteração enviada com a ficha para revisão.'),
        findsOneWidget,
      );
    });

    testWidgets('remover condição aprovada e desfazer pedido', (tester) async {
      final api = _Api();
      await abrir(tester, api);
      await tocar(tester, dente(11));
      await tocar(tester, find.byTooltip('Remover condição aprovada'));
      await tocar(tester, find.text('Pedir remoção'));
      expect(api.chamadas, isNot(contains(_remover)));
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'Diagnóstico revisto',
      );
      await tocar(tester, find.text('Pedir remoção'));
      expect(api.corpos[_remover], {'motivo': 'Diagnóstico revisto'});
      expect(
        find.text('Remoção enviada com a ficha para revisão.'),
        findsOneWidget,
      );

      // Dente 21: remoção já pedida, só dá para desfazer.
      await tocar(tester, dente(21));
      expect(find.text('Remover: Cárie'), findsOneWidget);
      expect(find.text('Remoção pedida, aguardando revisão'), findsOneWidget);
      expect(find.text('Motivo: Restaurada em outra clínica'), findsOneWidget);
      expect(find.byTooltip('Alterar condição aprovada'), findsNothing);
      await tocar(tester, find.byTooltip('Desfazer mudança'));
      expect(find.text('Desfazer a mudança?'), findsOneWidget);
      await tocar(tester, find.text('Desfazer'));
      expect(
        api.chamadas,
        contains('DELETE atendimentos/50/odontograma/registros/6'),
      );
      expect(find.text('Mudança desfeita.'), findsOneWidget);
    });

    testWidgets('sem a rota no servidor, avisa e some a opção', (tester) async {
      final api = _Api()..respostas[_remover] = _rotaDesconhecida;
      await abrir(tester, api);
      await tocar(tester, dente(11));
      await tocar(tester, find.byTooltip('Remover condição aprovada'));
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'Diagnóstico revisto',
      );
      await tocar(tester, find.text('Pedir remoção'));
      expect(find.textContaining('ainda não permite alterar'), findsOneWidget);
      await tocar(tester, find.text('Cancelar'));
      expect(find.byTooltip('Remover condição aprovada'), findsNothing);
      expect(find.byTooltip('Alterar condição aprovada'), findsNothing);
    });

    testWidgets('histórico do dente: editada, apagada e substituída', (
      tester,
    ) async {
      await abrir(tester, _Api());
      await tocar(tester, dente(16));
      expect(find.text('Histórico deste dente'), findsOneWidget);
      expect(find.text('Editada: Face mesial → oclusal'), findsWidgets);
      await tocar(tester, find.byTooltip('Ver versões'));
      expect(find.text('Versões da marca · dente 16'), findsOneWidget);
      expect(find.textContaining('Joana Silva'), findsWidgets);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      await tocar(tester, dente(18));
      expect(find.textContaining('Apagada: Dente 18, distal'), findsOneWidget);

      // A cárie trocada por restauração não aparece mais no mapa.
      await tocar(tester, dente(12));
      expect(find.text('Restauração'), findsWidgets);
      expect(
        find.text('Altera a condição aprovada: Cárie → Restauração'),
        findsOneWidget,
      );
    });

    testWidgets('sem histórico no servidor, avisa sem quebrar', (tester) async {
      final api = _Api()..respostas[_historico] = _rotaDesconhecida;
      await abrir(tester, api);
      await tocar(tester, dente(16));
      expect(
        find.text(
          'O histórico de versões ainda não está disponível no servidor.',
        ),
        findsOneWidget,
      );
      expect(find.byTooltip('Ver versões'), findsNothing);
    });

    for (final comHistorico in [true, false]) {
      testWidgets('revisão mostra as mudanças (histórico: $comHistorico)', (
        tester,
      ) async {
        final api = _Api();
        if (!comHistorico) api.respostas[_historico] = _rotaDesconhecida;
        await abrir(
          tester,
          api,
          tela: const Scaffold(
            body: SingleChildScrollView(
              child: OdontogramaDaFicha(prontuarioId: 111, atendimentoId: 50),
            ),
          ),
        );
        expect(find.text('Dente 16, oclusal: Cárie'), findsOneWidget);
        expect(find.text('Mudanças em condições aprovadas'), findsOneWidget);
        expect(find.text('Remover: Dente 21, mesial: Cárie'), findsOneWidget);
        expect(
          find.text('Motivo: Restaurada em outra clínica'),
          findsOneWidget,
        );
        expect(find.text('Remove condição aprovada'), findsOneWidget);
        const aviso =
            'O histórico de versões ainda não está disponível no servidor: '
            'marcas editadas ou apagadas pelo aluno não aparecem como '
            'mudança.';
        if (comHistorico) {
          expect(
            find.text('Editada nesta ficha: Face mesial → oclusal'),
            findsOneWidget,
          );
          expect(find.text('Apagadas nesta ficha'), findsOneWidget);
          expect(find.textContaining('Apagada: Dente 18'), findsOneWidget);
          expect(find.text(aviso), findsNothing);
        } else {
          expect(find.textContaining('Editada nesta ficha'), findsNothing);
          expect(find.text('Apagadas nesta ficha'), findsNothing);
          expect(find.text(aviso), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      });
    }
  });
}
