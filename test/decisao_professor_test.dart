import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/core/network/api_client.dart';
import 'package:ondonto_uninassau/core/network/auth_token_store.dart';
import 'package:ondonto_uninassau/core/utils/historico_ficha.dart';
import 'package:ondonto_uninassau/main.dart';
import 'package:ondonto_uninassau/models/decisao_ficha_model.dart';
import 'package:ondonto_uninassau/services/repositories/atendimento_repository.dart';
import 'package:ondonto_uninassau/services/repositories/autenticacao_repository.dart';
import 'package:ondonto_uninassau/services/repositories/paciente_repository.dart';
import 'package:ondonto_uninassau/services/repositories/professor_repository.dart';
import 'package:ondonto_uninassau/services/repositories/semiologia_repository.dart';
import 'package:ondonto_uninassau/view_models/tema_view_model.dart';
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

  Future<void> semErros(WidgetTester tester) async {
    final tema = tester
        .element(find.byType(Scaffold).first)
        .read<TemaViewModel>();
    for (var i = 0; i < 2; i++) {
      expect(tester.takeException(), isNull);
      tema.toggle();
      await tester.pumpAndSettle();
    }
  }

  void textoGrande(WidgetTester tester) {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Future<void> prontuario(WidgetTester tester) async {
    Navigator.of(tester.element(find.byType(Scaffold).last)).push<void>(
      MaterialPageRoute(builder: (_) => const ProntuarioView(pacienteId: 11)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> abrirFicha(WidgetTester tester, String tipo) async {
    await prontuario(tester);
    await tocar(tester, find.text(tipo).last);
    expect(find.byType(FormularioSemiologiaView), findsOneWidget);
  }

  test(
    'cada observação fica junto da sua decisão, da mais antiga à mais nova',
    () {
      final itens = montarHistorico(
        _historico.map(HistoricoFichaModel.fromJson).toList(),
        _decisoes.map(DecisaoRegistradaModel.fromJson).toList(),
      );
      expect(
        [for (final i in itens) (i.titulo, i.autor, i.observacao)],
        [
          ('Ficha criada', 'Joana Silva', null),
          ('Enviada para aprovação', 'Joana Silva', null),
          ('Correção solicitada', _bento, 'Detalhar a queixa'),
          ('Reenviada após correção', 'Joana Silva', null),
          ('Correção solicitada', _bento, 'Rever a HDA'),
          ('Reenviada após correção', 'Joana Silva', null),
          ('Ficha aprovada', _carla, null),
        ],
      );
    },
  );

  test('sem o histórico, as decisões continuam visíveis', () {
    final itens = montarHistorico(
      const [],
      _decisoes.map(DecisaoRegistradaModel.fromJson).toList(),
    );
    expect(itens.map((i) => i.autor), [_bento, _bento, _carla]);
  });

  test('a data manda na ordem e decisão solta fica no seu dia', () {
    DateTime dia(int d) => DateTime(2026, 11, d);
    final itens = montarHistorico(
      [
        HistoricoFichaModel(statusNovo: 'APROVADA', criadoEm: dia(9)),
        HistoricoFichaModel(
          statusNovo: 'AGUARDANDO_APROVACAO',
          statusAnterior: 'CORRECAO_SOLICITADA',
          criadoEm: dia(5),
        ),
        HistoricoFichaModel(statusNovo: 'RASCUNHO', criadoEm: dia(1)),
      ],
      [
        DecisaoRegistradaModel(
          decisao: 'CORRECAO_SOLICITADA',
          observacao: 'solta',
          criadoEm: dia(3),
        ),
      ],
    );
    expect(
      [for (final i in itens) (i.titulo, i.observacao)],
      [
        ('Ficha criada', null),
        ('Correção solicitada', 'solta'),
        ('Reenviada após correção', null),
        ('Ficha aprovada', null),
      ],
    );
  });

  test('observação vai para o professor e o horário certos', () {
    final hora = DateTime(2026, 11, 30, 20);
    HistoricoFichaModel mudanca(int id, int minutos) => HistoricoFichaModel(
      statusNovo: 'CORRECAO_SOLICITADA',
      usuarioId: id,
      criadoEm: hora.add(Duration(minutes: minutos)),
    );
    DecisaoRegistradaModel decisao(int id, int minutos, String obs) =>
        DecisaoRegistradaModel(
          decisao: 'CORRECAO_SOLICITADA',
          professorId: id,
          observacao: obs,
          criadoEm: hora.add(Duration(minutes: minutos, seconds: 1)),
        );
    final itens = montarHistorico(
      [mudanca(1, 0), mudanca(2, 0), mudanca(1, 30)],
      [decisao(1, 30, 'c'), decisao(2, 0, 'b'), decisao(1, 0, 'a')],
    );
    expect(itens.map((i) => i.observacao), ['a', 'b', 'c']);
  });

  test('histórico conta cancelamento, reabertura e nova aprovação', () {
    var minuto = 0;
    HistoricoFichaModel h(
      String? anterior,
      String novo,
      String evento,
      String nome, [
      String perfil = 'PROFESSOR',
    ]) => HistoricoFichaModel.fromJson({
      'status_anterior': anterior,
      'status_novo': novo,
      'evento': evento,
      'usuario_nome': nome,
      'usuario_perfil': perfil,
      'criado_em': '2026-11-30T10:${(minuto++).toString().padLeft(2, '0')}:00',
    });
    const r = 'RASCUNHO', ag = 'AGUARDANDO_APROVACAO';
    const c = 'CORRECAO_SOLICITADA', ap = 'APROVADA';
    final itens = montarHistorico(
      [
        h(null, r, 'CRIADA', 'Joana', 'ALUNO'),
        h(r, ag, 'ENVIADA', 'Joana', 'ALUNO'),
        h(ag, r, 'ENVIO_CANCELADO', 'Joana', 'ALUNO'),
        h(r, ag, 'ENVIADA', 'Joana', 'ALUNO'),
        h(ag, ap, 'APROVADA', _carla),
        h(ap, c, 'REABERTA', 'Fernanda', 'ADMIN'),
        h(c, ag, 'REENVIADA', 'Joana', 'ALUNO'),
        h(ag, c, 'ENVIO_CANCELADO', 'Joana', 'ALUNO'),
        h(c, ag, 'REENVIADA', 'Joana', 'ALUNO'),
        h(ag, ap, 'APROVADA', _bento),
      ],
      [
        DecisaoRegistradaModel.fromJson({
          'decisao': c,
          'reabertura': true,
          'professor_nome': 'Fernanda',
          'professor_perfil': 'ADMIN',
          'observacao': 'motivo',
          'criado_em': '2026-11-30T10:05:00',
        }),
      ],
    );
    expect(
      [for (final i in itens) (i.titulo, i.autor, i.observacao)],
      [
        ('Ficha criada', 'Joana', null),
        ('Enviada para aprovação', 'Joana', null),
        ('Envio cancelado', 'Joana', null),
        ('Enviada para aprovação', 'Joana', null),
        ('Ficha aprovada', _carla, null),
        ('Reaberta para correção', 'Fernanda (Coordenação)', 'motivo'),
        ('Reenviada após correção', 'Joana', null),
        ('Envio cancelado', 'Joana', null),
        ('Reenviada após correção', 'Joana', null),
        ('Ficha aprovada novamente', _bento, null),
      ],
    );
  });

  test('ficha reaberta diz quem reabriu', () {
    final decisao = DecisaoRegistradaModel.daFicha({
      'ultima_decisao': {
        'decisao': 'CORRECAO_SOLICITADA',
        'professor_nome': 'Fernanda',
      },
      'reabertura': {
        'atual': true,
        'reaberta_por': 'Fernanda',
        'reaberta_perfil': 'ADMIN',
      },
    })!;
    expect(decisao.resumo, 'Reaberta por Fernanda (Coordenação)');
    expect(decisao.porQuem, 'Reaberta por Fernanda (Coordenação)');
    expect(
      tituloObservacao(decisao),
      'Ficha reaberta por Fernanda (Coordenação)',
    );
    expect(ReaberturaModel.tentar(null), isNull);
  });

  test('muitos passos na mesma hora mantêm a ordem do servidor', () {
    final hora = DateTime(2026, 11, 12, 10, 33);
    final itens = montarHistorico([
      for (var i = 0; i < 50; i++)
        HistoricoFichaModel(
          statusNovo: 'RASCUNHO',
          usuarioNome: '$i',
          criadoEm: hora,
        ),
    ], const []);
    expect(itens.map((i) => i.autor), [for (var i = 0; i < 50; i++) '$i']);
  });

  test('API sem o nome do professor: só o status', () {
    expect(DecisaoRegistradaModel.tentar(null), isNull);
    final decisao = DecisaoRegistradaModel.tentar({'decisao': 'APROVADA'})!;
    expect(decisao.resumo, 'Aprovada');
    expect(decisao.porQuem, isNull);
    expect(tituloObservacao(decisao), 'Observação do professor');
  });

  for (final (perfil, dono, ve) in [
    ('ALUNO', 4, true),
    ('ALUNO', 9, false),
    ('PROFESSOR', 9, true),
    ('ADMIN', 9, true),
  ]) {
    testWidgets('$perfil, ficha do aluno $dono → histórico: $ve', (
      tester,
    ) async {
      final api = _Api(perfil, dono: dono);
      await entrar(tester, api, 390);
      await abrirFicha(tester, 'Cirurgia');
      expect(find.textContaining('Aprovada por $_carla · '), findsOneWidget);
      final quando = ve ? findsOneWidget : findsNothing;
      expect(find.text('Histórico da ficha'), quando);
      expect(api.pediuHistorico, isFalse);
      if (!ve) return;
      await tocar(tester, find.text('Ver histórico'));
      expect(find.text('Rever a HDA'), findsOneWidget);
      expect(find.textContaining('$_bento · '), findsNWidgets(2));
      expect(find.text('Do mais antigo ao mais recente'), findsOneWidget);
      double y(String t) => tester.getTopLeft(find.text(t)).dy;
      expect(y('1. Ficha criada'), lessThan(y('7. Ficha aprovada')));
      expect(y('7. Ficha aprovada'), lessThan(y('Situação atual')));
      await semErros(tester);
    });
  }

  testWidgets('falha no histórico avisa e tenta de novo', (tester) async {
    final api = _Api('ALUNO')..falharHistorico = true;
    await entrar(tester, api, 390);
    await abrirFicha(tester, 'Cirurgia');
    await tocar(tester, find.text('Ver histórico'));
    expect(find.text('Não foi possível carregar o histórico'), findsOneWidget);
    api.falharHistorico = false;
    await tocar(tester, find.text('Tentar novamente'));
    expect(find.text('Rever a HDA'), findsOneWidget);
  });

  testWidgets('correção: o aviso diz de quem é a observação', (tester) async {
    await entrar(tester, _Api('ALUNO'), 390);
    await abrirFicha(tester, 'Prótese');
    expect(
      find.descendant(
        of: find.byType(FormularioSemiologiaView),
        matching: find.text('Observação de $_bento'),
      ),
      findsOneWidget,
    );
  });

  for (final largura in [360.0, 768.0, 1024.0, 1440.0]) {
    final tabela = largura >= 1440;

    testWidgets('prontuário mostra quem decidiu em $largura', (tester) async {
      textoGrande(tester);
      await entrar(tester, _Api('PROFESSOR'), largura);
      await prontuario(tester);
      expect(
        find.textContaining('Aprovada por $_carla', skipOffstage: false),
        findsWidgets,
      );
      await semErros(tester);
    });

    testWidgets('aluno vê quem decidiu nas listas em $largura', (tester) async {
      textoGrande(tester);
      await entrar(tester, _Api('ALUNO'), largura);
      await semErros(tester);
      await menu(tester, 'Atendimentos');
      expect(
        find.textContaining(tabela ? 'Por $_carla' : 'Aprovada por $_carla'),
        findsOneWidget,
      );
      expect(find.text('Observação de $_bento'), findsOneWidget);
      await semErros(tester);
    });

    testWidgets('professor vê quem decidiu em Revisões em $largura', (
      tester,
    ) async {
      textoGrande(tester);
      await entrar(tester, _Api('PROFESSOR'), largura);
      await menu(tester, 'Revisões');
      for (final (aba, nome) in [
        ('Aprovadas', _carla),
        ('Correção solicitada', _bento),
      ]) {
        await tocar(
          tester,
          find
              .descendant(
                of: find.byType(TabBar).last,
                matching: find.textContaining(aba),
              )
              .first,
        );
        expect(find.textContaining('or $nome'), findsWidgets);
        await semErros(tester);
      }
    });
  }
}

const _bento = 'Bento Alves de Albuquerque Cavalcanti';
const _carla = 'Carla Souza';

Map<String, Object?> _decisao(String tipo, String nome, [String? obs]) => {
  'decisao': tipo,
  'professor_nome': nome,
  'observacao': obs,
  'criado_em': '2026-11-30T23:10:00',
};

final _decisoes = [
  _decisao('CORRECAO_SOLICITADA', _bento, 'Detalhar a queixa'),
  _decisao('CORRECAO_SOLICITADA', _bento, 'Rever a HDA'),
  _decisao('APROVADA', _carla),
];

final _historico = [
  for (final (status, nome) in [
    ('RASCUNHO', 'Joana Silva'),
    ('AGUARDANDO_APROVACAO', 'Joana Silva'),
    ('CORRECAO_SOLICITADA', _bento),
    ('AGUARDANDO_APROVACAO', 'Joana Silva'),
    ('CORRECAO_SOLICITADA', _bento),
    ('AGUARDANDO_APROVACAO', 'Joana Silva'),
    ('APROVADA', _carla),
  ])
    {
      'status_novo': status,
      'usuario_nome': nome,
      'criado_em': '2026-11-30T23:10:00',
    },
];

const _paciente = {
  'id': 11,
  'prontuario_id': 111,
  'nome_completo': 'Bruno Lima',
  'cpf': '12345678901',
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
  _Api(this.perfil, {this.dono = 4});

  final String perfil;
  final int dono;
  bool falharHistorico = false, pediuHistorico = false;

  static Map<String, Object?> _ultima(String status) => status == 'APROVADA'
      ? _decisao(status, _carla)
      : _decisao(status, _bento);

  Map<String, Object?> _atendimento(int id, String tipo, String status) => {
    'id': id,
    'prontuario_id': 111,
    'paciente_id': 11,
    'paciente_nome': 'Bruno Lima',
    'especialidade_id': id,
    'especialidade_nome': tipo,
    'aluno_id': dono,
    'aluno_nome': 'Joana Silva',
    'iniciado_em': '2026-11-30T23:10:00',
    'ficha_id': 100 + id,
    'status': status,
    'observacao_correcao': status == 'APROVADA' ? null : 'Rever a HDA',
    'ultima_decisao': _ultima(status),
  };

  Map<String, Object?> _ficha(int id, String status) => {
    'id': id,
    'atendimento_id': id - 100,
    'tipo': 'SEMIOLOGIA',
    'status': status,
    'versao': 1,
    'paciente': _paciente,
    'aluno': {'id': dono, 'nome': 'Joana Silva', 'matricula': 'OD1'},
    'enviada_em': '2026-11-30T23:10:00',
    'ultima_decisao': _ultima(status),
  };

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
    final historico = chave.endsWith('/historico');
    pediuHistorico |= historico;
    final atendimentos = [
      _atendimento(3, 'Prótese', 'CORRECAO_SOLICITADA'),
      _atendimento(4, 'Cirurgia', 'APROVADA'),
    ];
    final status = options.queryParameters['status'];
    final (codigo, Object corpo) = switch (chave) {
      'POST auth/login' => (
        200,
        {'access_token': 'jwt', 'token_type': 'bearer', 'usuario': usuario},
      ),
      'GET usuarios/me' => (200, usuario),
      'GET usuarios' || 'GET especialidades' => (200, <Object>[]),
      _ when historico && falharHistorico => (500, {'detail': 'erro'}),
      _ when historico => (200, _historico),
      'GET fichas/104/aprovacoes' => (200, _decisoes),
      'GET pacientes' => (200, [_paciente]),
      'GET pacientes/11' => (200, _paciente),
      'GET atendimentos/meus' || 'GET atendimentos' => (200, atendimentos),
      'GET fichas' => (
        200,
        [
          if (status == 'APROVADA' || status == 'CORRECAO_SOLICITADA')
            _ficha(104, status as String),
        ],
      ),
      'GET fichas/103' => (200, _ficha(103, 'CORRECAO_SOLICITADA')),
      'GET fichas/104' => (200, _ficha(104, 'APROVADA')),
      'GET pacientes/11/prontuario' => (
        200,
        {
          'id': 111,
          'paciente_id': 11,
          'criado_em': '2026-11-30T23:10:00',
          'paciente': _paciente,
          'condicoes_medicas': <Object>[],
          'alergias': <Object>[],
          'medicamentos': <Object>[],
          'atendimentos': atendimentos,
        },
      ),
      _ when chave.endsWith('/sinais-vitais') => (200, <Object>[]),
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
