import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/core/network/api_client.dart';
import 'package:ondonto_uninassau/core/network/auth_token_store.dart';
import 'package:ondonto_uninassau/core/theme/app_theme.dart';
import 'package:ondonto_uninassau/main.dart';
import 'package:ondonto_uninassau/models/documento_model.dart';
import 'package:ondonto_uninassau/services/arquivos/arquivos_dispositivo.dart';
import 'package:ondonto_uninassau/services/repositories/atendimento_repository.dart';
import 'package:ondonto_uninassau/services/repositories/autenticacao_repository.dart';
import 'package:ondonto_uninassau/services/repositories/documento_repository.dart';
import 'package:ondonto_uninassau/services/repositories/paciente_repository.dart';
import 'package:ondonto_uninassau/services/repositories/professor_repository.dart';
import 'package:ondonto_uninassau/services/repositories/semiologia_repository.dart';
import 'package:ondonto_uninassau/ui/components/components.dart';
import 'package:ondonto_uninassau/view_models/autenticacao_view_model.dart';
import 'package:ondonto_uninassau/view_models/documentos_view_model.dart';
import 'package:ondonto_uninassau/views/atendimentos/semiologia/formulario_semiologia_view.dart';
import 'package:ondonto_uninassau/views/pacientes/documentos/documentos_prontuario.dart';
import 'package:ondonto_uninassau/views/pacientes/prontuario/prontuario_view.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// PNG de 1×1 pixel.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGA'
  'hKmMIQAAAABJRU5ErkJggg==',
);

const _listar = 'GET prontuarios/111/documentos';
const _enviar = 'POST prontuarios/111/documentos';
const _rotaDesconhecida = (404, {'detail': 'Recurso não encontrado.'});

/// - 8: foto da ficha em rascunho (atendimento 6), enviada pela aluna;
/// - 7: radiografia da ficha aprovada (atendimento 4), enviada pela aluna;
/// - 5: laudo enviado por outra pessoa, sem atendimento;
/// - 3: tipo que o app não conhece.
final _documentos = [
  {
    'id': 8,
    'tipo': 'EXAME',
    'titulo': 'Foto intraoral',
    'nome_arquivo': 'foto.jpg',
    'atendimento_id': 6,
    'enviado_por': 'Joana Silva',
    'enviado_por_id': 4,
  },
  {
    'id': 7,
    'tipo': 'EXAME',
    'titulo': 'Radiografia panorâmica',
    'nome_arquivo': 'panoramica.png',
    'mime_type': 'image/png',
    'tamanho': 2400000,
    'data_documento': '2026-11-20',
    'atendimento_id': 4,
    'enviado_por': 'Joana Silva',
    'enviado_por_id': 4,
    'enviado_em': '2026-12-01T10:00:00',
  },
  {
    'id': 5,
    'tipo': 'DOCUMENTO',
    'titulo': 'Laudo do médico',
    'nome_arquivo': 'laudo.pdf',
    'enviado_por': 'Ana Souza',
    'enviado_por_id': 9,
    'observacao': 'Liberado para extração',
  },
  {'id': 3, 'tipo': 'RESSONANCIA', 'nome_arquivo': 'outro.pdf'},
  {'id': 'x', 'nome_arquivo': 'ruim.pdf'},
];

Map<String, Object?> _atendimento(
  int id,
  String especialidade,
  String status,
) => {
  'id': id,
  'especialidade_id': 1,
  'especialidade_nome': especialidade,
  'aluno_id': 4,
  'aluno_nome': 'Joana Silva',
  'iniciado_em': '2026-11-20T09:00:00',
  'ficha_id': 100 + id,
  'status': status,
};

class _Arquivos extends ArquivosDispositivo {
  _Arquivos();

  ArquivoEscolhido? escolhido = ArquivoEscolhido(
    nome: 'raio-x.png',
    bytes: Uint8List.fromList([1, 2, 3, 4]),
  );
  final Map<String, Uint8List> salvos = {};

  @override
  Future<ArquivoEscolhido?> escolher() async => escolhido;

  @override
  Future<bool> salvar(Uint8List bytes, String nomeArquivo) async {
    salvos[nomeArquivo] = bytes;
    return true;
  }
}

class _Api implements HttpClientAdapter {
  _Api([this.perfil = 'ALUNO']);

  final String perfil;
  final List<String> chamadas = [];
  final Map<String, Object?> corpos = {};
  (int, Object?) lista = (200, {'documentos': _documentos});
  final Map<String, (int, Object?)> respostas = {};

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
      'perfil': perfil,
      'ativo': true,
    };
    final chave = '${options.method} ${options.path}';
    chamadas.add(chave);
    corpos[chave] = options.data;
    if (chave == 'GET documentos/7/arquivo' ||
        chave == 'GET documentos/5/arquivo') {
      return ResponseBody.fromBytes(
        chave.contains('/7/') ? _png : [37, 80],
        200,
      );
    }
    Map<String, Object?> ficha(int id, String status) => {
      'id': id,
      'atendimento_id': id - 100,
      'status': status,
      'versao': 1,
    };
    final (codigo, corpo) =
        respostas[chave] ??
        switch (chave) {
          'POST auth/login' => (
            200,
            {'access_token': 'jwt', 'token_type': 'bearer', 'usuario': usuario},
          ),
          'GET usuarios/me' => (200, usuario),
          'GET pacientes' => (200, [_paciente]),
          'GET atendimentos/meus' || 'GET fichas' => (200, <Object>[]),
          'GET especialidades' => (
            200,
            [
              {'id': 1, 'nome': 'Semiologia', 'ativa': true, 'ativo': true},
            ],
          ),
          'GET fichas/106' => (200, ficha(106, 'RASCUNHO')),
          'GET fichas/104' => (200, ficha(104, 'APROVADA')),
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
              'atendimentos': [
                _atendimento(6, 'Semiologia', 'RASCUNHO'),
                _atendimento(4, 'Semiologia', 'APROVADA'),
              ],
            },
          ),
          _listar => lista,
          _enviar => (201, {'id': 9, 'nome_arquivo': 'raio-x.png'}),
          'DELETE documentos/8' => (204, null),
          _ when chave.startsWith('GET ') => (404, {'detail': 'não mapeado'}),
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

const _paciente = {
  'id': 11,
  'prontuario_id': 111,
  'nome_completo': 'Bruno Lima',
  'cpf': '12345678901',
  'rg': '1234567',
  'data_nascimento': '1990-05-10',
};

ApiClient _cliente(_Api api, [AuthTokenStore? tokenStore]) => ApiClient(
  dio: Dio(BaseOptions(baseUrl: 'https://test.invalid/api/v1'))
    ..httpClientAdapter = api,
  tokenProvider: () async => tokenStore?.accessToken,
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('modelos', () {
    test('documento: tipo desconhecido, título e itens estranhos', () {
      final itens = [for (final j in _documentos) ?DocumentoModel.tentar(j)];
      expect(itens.map((d) => d.id), [8, 7, 5, 3]);
      expect(itens[1].imagem, isTrue);
      expect(itens[2].pdf, isTrue);
      expect(itens[3].tipo, TipoDocumento.desconhecido);
      expect(itens[3].titulo, 'outro.pdf');
    });

    test('formato e tamanho do arquivo', () {
      expect(formatarTamanho(820 * 1024), '820 KB');
      expect(formatarTamanho(2400000), '2,3 MB');
      expect(problemaDoArquivo('exame.PDF', 10), isNull);
      expect(problemaDoArquivo('foto.heic', 10), contains('Formato'));
      expect(problemaDoArquivo('vazio.png', 0), 'O arquivo está vazio.');
      expect(
        problemaDoArquivo('grande.jpg', tamanhoMaximoDocumento + 1),
        contains('O limite é 10,0 MB'),
      );
    });
  });

  group('DocumentoRepository', () {
    test('lista de objeto ou direto, mais novos primeiro', () async {
      final api = _Api();
      final repo = DocumentoRepository(apiClient: _cliente(api));
      expect((await repo.listar(111)).map((d) => d.id), [8, 7, 5, 3]);
      api.lista = (200, _documentos.take(1).toList());
      expect(await repo.listar(111), hasLength(1));
    });

    test(
      'rota desconhecida vira indisponível; registro faltando, erro',
      () async {
        final api = _Api()..lista = _rotaDesconhecida;
        final repo = DocumentoRepository(apiClient: _cliente(api));
        await expectLater(
          repo.listar(111),
          throwsA(isA<DocumentosIndisponiveis>()),
        );
        api.lista = (404, {'detail': 'Prontuário não encontrado.'});
        await expectLater(repo.listar(111), throwsA(isA<DioException>()));
        api.respostas['DELETE documentos/1'] = (405, null);
        await expectLater(
          repo.remover(1, motivo: 'x'),
          throwsA(isA<DocumentosIndisponiveis>()),
        );
      },
    );

    test('envia em multipart com os campos do contrato', () async {
      final api = _Api();
      await DocumentoRepository(apiClient: _cliente(api)).enviar(
        111,
        NovoDocumento(
          nomeArquivo: 'exame.pdf',
          bytes: Uint8List.fromList([1, 2, 3]),
          tipo: TipoDocumento.exame,
          titulo: 'Hemograma',
          dataDocumento: DateTime(2026, 12, 3),
          atendimentoId: 6,
          observacao: '',
        ),
      );
      final form = api.corpos[_enviar]! as FormData;
      expect(Map.fromEntries(form.fields), {
        'tipo': 'EXAME',
        'titulo': 'Hemograma',
        'data_documento': '2026-12-03',
        'atendimento_id': '6',
      });
      final arquivo = form.files.single;
      expect(arquivo.key, 'arquivo');
      expect(arquivo.value.filename, 'exame.pdf');
      expect(arquivo.value.contentType.toString(), 'application/pdf');
    });

    test('mensagens de limite, formato e rota', () {
      DioException erro(int codigo) => DioException(
        requestOptions: RequestOptions(),
        response: Response(
          requestOptions: RequestOptions(),
          statusCode: codigo,
        ),
      );
      expect(
        DocumentoRepository.mensagem(erro(413), fallback: ''),
        contains('10,0 MB'),
      );
      expect(
        DocumentoRepository.mensagem(erro(415), fallback: ''),
        contains('PDF, JPG ou PNG'),
      );
      expect(
        DocumentoRepository.mensagem(
          const DocumentosIndisponiveis(),
          fallback: '',
        ),
        contains('ainda não guarda'),
      );
    });
  });

  group('DocumentosViewModel', () {
    DocumentosViewModel modelo(_Api api) => DocumentosViewModel(
      repository: DocumentoRepository(apiClient: _cliente(api)),
    );

    test('separa os anexos de cada atendimento', () async {
      final model = modelo(_Api());
      await model.load(111);
      expect(model.doAtendimento(6).map((d) => d.id), [8]);
      expect(model.doAtendimento(4).map((d) => d.id), [7]);
      expect(model.doAtendimento(99), isEmpty);
    });

    test('arquivo grande nem chega a ser enviado', () async {
      final api = _Api();
      final model = modelo(api);
      await model.load(111);
      final erro = await model.enviar(
        NovoDocumento(
          nomeArquivo: 'grande.png',
          bytes: Uint8List(tamanhoMaximoDocumento + 1),
          tipo: TipoDocumento.exame,
          titulo: 'Grande',
        ),
      );
      expect(erro, contains('O limite é'));
      expect(api.chamadas, isNot(contains(_enviar)));
    });

    test('sem a rota de envio, passa a indisponível', () async {
      final api = _Api()..respostas[_enviar] = _rotaDesconhecida;
      final model = modelo(api);
      await model.load(111);
      final erro = await model.enviar(
        NovoDocumento(
          nomeArquivo: 'a.pdf',
          bytes: Uint8List(3),
          tipo: TipoDocumento.exame,
          titulo: 'A',
        ),
      );
      expect(erro, contains('ainda não guarda'));
      expect(model.indisponivel, isTrue);
      expect(model.enviando, isFalse);
    });
  });

  group('telas', () {
    Future<void> tocar(WidgetTester tester, Finder alvo) async {
      await tester.ensureVisible(alvo);
      await tester.pumpAndSettle();
      await tester.tap(alvo);
      await tester.pumpAndSettle();
    }

    Finder naTela(Finder alvo) =>
        find.descendant(of: find.byType(ProntuarioView), matching: alvo);

    Finder naFicha(Finder alvo) => find.descendant(
      of: find.byType(FormularioSemiologiaView),
      matching: alvo,
    );

    Future<void> abrir(
      WidgetTester tester,
      _Api api,
      _Arquivos arquivos, {
      double largura = 1440,
    }) async {
      final tokenStore = AuthTokenStore();
      final client = _cliente(api, tokenStore);
      await tester.pumpWidget(
        MyApp(
          authRepository: AutenticacaoRepository(
            apiClient: client,
            tokenStore: tokenStore,
          ),
          patientRepository: PacienteRepository(apiClient: client),
          atendimentoRepository: AtendimentoRepository(apiClient: client),
          semiologiaRepository: SemiologiaRepository(apiClient: client),
          professorRepository: ProfessorRepository(apiClient: client),
          arquivos: arquivos,
        ),
      );
      await tester.enterText(find.byType(TextFormField).at(0), 'a@x.br');
      await tester.enterText(find.byType(TextFormField).at(1), 'senha');
      await tocar(tester, find.widgetWithText(FilledButton, 'Entrar'));
      tester.view.physicalSize = Size(largura, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpAndSettle();
      final dica = find.byTooltip('Pacientes');
      await tester.tap(
        dica.evaluate().isEmpty ? find.text('Pacientes').last : dica.last,
      );
      await tester.pumpAndSettle();
      await tocar(tester, find.text('Bruno Lima'));
    }

    Future<void> aba(WidgetTester tester, String nome) => tocar(
      tester,
      naTela(
        find.descendant(
          of: find.byType(AppTabBar),
          matching: find.textContaining(RegExp(nome.replaceAll(' ', r'\s'))),
        ),
      ),
    );

    Finder menuDe(String titulo) => find.descendant(
      of: find.widgetWithText(AppListItem, titulo).last,
      matching: find.byType(AppMoreMenu),
    );

    final dialogo = find.byType(AlertDialog);

    testWidgets('Resumo: os mais recentes, anexar e ver todos', (tester) async {
      final api = _Api();
      await abrir(tester, api, _Arquivos());
      final cartao = find.ancestor(
        of: find.text('Documentos e exames'),
        matching: find.byType(AppCard),
      );
      for (final titulo in [
        'Foto intraoral',
        'Radiografia panorâmica',
        'Laudo do médico',
      ]) {
        expect(
          find.descendant(of: cartao, matching: find.text(titulo)),
          findsOneWidget,
        );
      }
      // só os 3 mais recentes no Resumo
      expect(
        find.descendant(of: cartao, matching: find.text('outro.pdf')),
        findsNothing,
      );
      expect(naTela(find.text('Ver todos (4)')), findsOneWidget);
      expect(
        naTela(find.text('Termo de consentimento pendente')),
        findsNothing,
      );
      expect(naTela(find.text('Gerar termo para assinar')), findsNothing);

      await tocar(tester, find.byKey(const Key('resumo-anexar')));
      expect(find.text('Anexar documento'), findsWidgets);
      await tocar(tester, find.text('Cancelar'));

      await tocar(tester, naTela(find.text('Ver todos (4)')));
      expect(find.byKey(const Key('documento-anexar')), findsOneWidget);
      expect(naTela(find.text('Outros')), findsOneWidget);
    });

    testWidgets('aba: lista agrupada, abrir imagem e salvar PDF', (
      tester,
    ) async {
      final arquivos = _Arquivos();
      await abrir(tester, _Api(), arquivos);
      await aba(tester, 'Documentos');
      for (final grupo in ['Exames', 'Documentos', 'Outros']) {
        expect(naTela(find.text(grupo)), findsWidgets);
      }
      expect(
        naTela(
          find.text(
            'Exame · de 20/11/2026 · Atendimento 4 · panoramica.png · 2,3 MB',
          ),
        ),
        findsOneWidget,
      );
      expect(
        naTela(find.textContaining('Liberado para extração')),
        findsOneWidget,
      );

      await tocar(tester, naTela(find.text('Radiografia panorâmica')));
      expect(find.byType(Image), findsWidgets);
      await tocar(tester, find.byTooltip('Salvar no dispositivo'));
      expect(arquivos.salvos.keys, contains('panoramica.png'));
      await tocar(tester, find.byTooltip('Fechar'));

      await tocar(tester, naTela(find.text('Laudo do médico')));
      expect(arquivos.salvos['laudo.pdf'], [37, 80]);
      expect(find.text('Arquivo salvo.'), findsOneWidget);
    });

    testWidgets('aba: anexar ligado a um atendimento; arquivo grande barra', (
      tester,
    ) async {
      final api = _Api();
      final arquivos = _Arquivos()
        ..escolhido = ArquivoEscolhido(
          nome: 'grande.jpg',
          bytes: Uint8List(tamanhoMaximoDocumento + 1),
        );
      await abrir(tester, api, arquivos);
      await aba(tester, 'Documentos');
      await tocar(tester, find.byKey(const Key('documento-anexar')));
      await tocar(tester, find.byKey(const Key('documento-escolher')));
      expect(find.textContaining('O limite é 10,0 MB'), findsOneWidget);
      expect(find.text('grande'), findsOneWidget);
      await tocar(tester, find.text('Enviar'));
      expect(api.chamadas, isNot(contains(_enviar)));

      arquivos.escolhido = ArquivoEscolhido(nome: 'raio-x.png', bytes: _png);
      await tocar(tester, find.byKey(const Key('documento-escolher')));
      // o título acompanha o arquivo enquanto ninguém o muda
      expect(find.text('raio-x'), findsOneWidget);
      await tocar(tester, find.byKey(const Key('documento-atendimento')));
      await tocar(
        tester,
        find.text('Atendimento 6 · Semiologia · 20/11/2026').last,
      );
      await tocar(tester, find.text('Enviar'));
      final campos = Map.fromEntries((api.corpos[_enviar]! as FormData).fields);
      expect(campos, {
        'tipo': 'EXAME',
        'titulo': 'raio-x',
        'atendimento_id': '6',
      });
      expect(dialogo, findsNothing);
      expect(find.text('Documento anexado ao prontuário.'), findsOneWidget);
    });

    group('aba: a que atendimento o anexo pode ser ligado', () {
      Map<String, Object?> prontuario(List<Map<String, Object?>> lista) => {
        'id': 111,
        'paciente_id': 11,
        'criado_em': '2026-11-30T23:10:00',
        'paciente': _paciente,
        'condicoes_medicas': <Object>[],
        'alergias': <Object>[],
        'medicamentos': <Object>[],
        'atendimentos': lista,
      };
      final variados = [
        _atendimento(6, 'Semiologia', 'RASCUNHO'),
        _atendimento(4, 'Semiologia', 'APROVADA'),
        // de outro aluno
        {..._atendimento(12, 'Semiologia', 'RASCUNHO'), 'aluno_id': 9},
        // de outro aluno, mas a correção foi transferida para a Joana
        {
          ..._atendimento(13, 'Semiologia', 'CORRECAO_SOLICITADA'),
          'aluno_id': 9,
          'responsavel_correcao_id': 4,
        },
        // a Joana é a autora, mas a correção está com outro aluno
        {
          ..._atendimento(14, 'Semiologia', 'CORRECAO_SOLICITADA'),
          'responsavel_correcao': {'id': 9, 'nome': 'Caio'},
        },
      ];

      Future<void> abrirLista(WidgetTester tester, _Api api) async {
        api.respostas['GET pacientes/11/prontuario'] = (
          200,
          prontuario(variados),
        );
        await abrir(tester, api, _Arquivos());
        await aba(tester, 'Documentos');
        await tocar(tester, find.byKey(const Key('documento-anexar')));
      }

      Finder opcao(int id) => find.descendant(
        of: find.byWidgetPredicate((w) => w is DropdownMenuItem<int?>),
        matching: find.textContaining('Atendimento $id ·'),
      );

      testWidgets('o aluno vê só as próprias fichas editáveis', (tester) async {
        await abrirLista(tester, _Api());
        expect(
          find.text('Só aparecem as suas fichas em rascunho ou em correção.'),
          findsOneWidget,
        );
        await tocar(tester, find.byKey(const Key('documento-atendimento')));
        expect(opcao(6), findsWidgets);
        expect(opcao(13), findsWidgets);
        expect(opcao(4), findsNothing);
        expect(opcao(12), findsNothing);
        expect(opcao(14), findsNothing);
      });

      testWidgets('a Responsável Técnica vê todos os que enxerga', (
        tester,
      ) async {
        await abrirLista(tester, _Api('RESPONSAVEL_TECNICA'));
        expect(find.textContaining('Só aparecem as suas fichas'), findsNothing);
        await tocar(tester, find.byKey(const Key('documento-atendimento')));
        // de qualquer aluno e já aprovados; rascunhos ela não vê no prontuário
        for (final id in [4, 13, 14]) {
          expect(opcao(id), findsWidgets, reason: 'Atendimento $id');
        }
        expect(opcao(6), findsNothing);
        expect(opcao(12), findsNothing);
      });

      testWidgets('sem ficha editável, o aluno anexa só no prontuário', (
        tester,
      ) async {
        final api = _Api()
          ..respostas['GET pacientes/11/prontuario'] = (
            200,
            prontuario([_atendimento(4, 'Semiologia', 'APROVADA')]),
          );
        await abrir(tester, api, _Arquivos());
        await aba(tester, 'Documentos');
        await tocar(tester, find.byKey(const Key('documento-anexar')));
        expect(find.byKey(const Key('documento-atendimento')), findsNothing);
        expect(
          find.textContaining('Fica só no prontuário. Para ligar'),
          findsOneWidget,
        );
        await tocar(tester, find.byKey(const Key('documento-escolher')));
        await tocar(tester, find.text('Enviar'));
        final campos = Map.fromEntries(
          (api.corpos[_enviar]! as FormData).fields,
        );
        expect(campos.containsKey('atendimento_id'), isFalse);
      });
    });

    testWidgets('remove o próprio só enquanto a ficha não foi enviada', (
      tester,
    ) async {
      final api = _Api();
      await abrir(tester, api, _Arquivos());
      await aba(tester, 'Documentos');
      await tocar(tester, naTela(menuDe('Foto intraoral')));
      await tocar(tester, find.text('Remover').last);
      expect(find.text('Remover documento?'), findsOneWidget);
      await tocar(tester, find.widgetWithText(FilledButton, 'Remover'));
      expect(api.chamadas, isNot(contains('DELETE documentos/8')));
      await tester.enterText(
        find.descendant(of: dialogo, matching: find.byType(TextField)),
        'Foto do paciente errado',
      );
      await tocar(tester, find.widgetWithText(FilledButton, 'Remover'));
      expect(api.corpos['DELETE documentos/8'], {
        'motivo': 'Foto do paciente errado',
      });
      expect(find.text('Documento removido do prontuário.'), findsOneWidget);

      // da ficha aprovada, não
      await tocar(tester, naTela(menuDe('Radiografia panorâmica')));
      expect(find.text('Salvar no dispositivo'), findsOneWidget);
      expect(find.text('Remover'), findsNothing);
    });

    testWidgets('a Responsável Técnica remove o de qualquer pessoa', (
      tester,
    ) async {
      await abrir(tester, _Api('RESPONSAVEL_TECNICA'), _Arquivos());
      await aba(tester, 'Documentos');
      await tocar(tester, naTela(menuDe('Laudo do médico')));
      expect(find.text('Remover'), findsOneWidget);
    });

    testWidgets('ficha em rascunho: anexa ligado ao atendimento', (
      tester,
    ) async {
      final api = _Api();
      await abrir(tester, api, _Arquivos());
      await aba(tester, 'Atendimentos');
      await tocar(tester, naTela(find.byTooltip('Editar ficha')));
      expect(find.byType(FormularioSemiologiaView), findsOneWidget);
      final secao = naFicha(find.textContaining('Documentos e exames')).first;
      await tester.ensureVisible(secao);
      await tester.pumpAndSettle();
      // só o desta ficha
      expect(naFicha(find.text('Foto intraoral')), findsOneWidget);
      expect(naFicha(find.text('Radiografia panorâmica')), findsNothing);

      await tocar(tester, find.byKey(const Key('ficha-anexar')));
      expect(
        find.textContaining('Fica ligado a este atendimento (Atendimento 6)'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('documento-atendimento')), findsNothing);
      await tocar(tester, find.byKey(const Key('documento-tipo')));
      expect(find.text('Termo de consentimento'), findsNothing);
      await tocar(tester, find.text('Documento').last);
      await tocar(tester, find.byKey(const Key('documento-escolher')));
      await tocar(tester, find.text('Enviar'));
      expect(Map.fromEntries((api.corpos[_enviar]! as FormData).fields), {
        'tipo': 'DOCUMENTO',
        'titulo': 'raio-x',
        'atendimento_id': '6',
      });
      expect(dialogo, findsNothing);
      expect(api.total(_listar), greaterThanOrEqualTo(2));

      await tocar(tester, find.text('Ver todos do paciente (4)'));
      expect(find.text('Documentos do paciente'), findsOneWidget);
      expect(find.text('Laudo do médico'), findsWidgets);
    });

    testWidgets('ficha aprovada: só leitura', (tester) async {
      await abrir(tester, _Api(), _Arquivos());
      await aba(tester, 'Atendimentos');
      await tocar(
        tester,
        naTela(find.widgetWithText(AppListItem, 'Semiologia').last),
      );
      expect(find.byType(FormularioSemiologiaView), findsOneWidget);
      final secao = naFicha(find.textContaining('Documentos e exames')).first;
      await tester.ensureVisible(secao);
      await tester.pumpAndSettle();
      expect(naFicha(find.text('Radiografia panorâmica')), findsOneWidget);
      expect(naFicha(find.text('Foto intraoral')), findsNothing);
      expect(find.byKey(const Key('ficha-anexar')), findsNothing);
      await tocar(tester, naFicha(menuDe('Radiografia panorâmica')));
      expect(find.text('Remover'), findsNothing);
    });

    testWidgets('revisão do professor: modelo próprio, sem anexar', (
      tester,
    ) async {
      final api = _Api('PROFESSOR');
      final client = _cliente(api);
      final sessao = DocumentosViewModel(
        repository: DocumentoRepository(apiClient: client),
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: sessao),
            ChangeNotifierProvider(
              create: (_) => AutenticacaoViewModel(
                repository: AutenticacaoRepository(
                  apiClient: client,
                  tokenStore: AuthTokenStore(),
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: DocumentosDaFicha(
                prontuarioId: 111,
                atendimentoId: 4,
                editavel: false,
                modeloProprio: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Radiografia panorâmica'), findsOneWidget);
      expect(find.text('Foto intraoral'), findsNothing);
      expect(find.byKey(const Key('ficha-anexar')), findsNothing);
      expect(sessao.mostra(111), isFalse);
    });

    for (final largura in [360.0, 1440.0]) {
      testWidgets('sem a rota no servidor ($largura)', (tester) async {
        final api = _Api()..lista = _rotaDesconhecida;
        await abrir(tester, api, _Arquivos(), largura: largura);
        expect(
          naTela(
            find.text(
              'O servidor ainda não guarda documentos e exames do prontuário.',
            ),
          ),
          findsOneWidget,
        );
        expect(find.byKey(const Key('resumo-anexar')), findsNothing);
        await aba(tester, 'Documentos');
        expect(naTela(find.text('Ainda não disponível')), findsOneWidget);
        expect(find.byKey(const Key('documento-anexar')), findsNothing);

        await aba(tester, 'Atendimentos');
        await tocar(tester, naTela(find.byTooltip('Editar ficha')));
        final aviso = naFicha(
          find.textContaining('A ficha funciona normalmente sem eles'),
        );
        await tester.ensureVisible(aviso);
        expect(aviso, findsOneWidget);
        expect(find.byKey(const Key('ficha-anexar')), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
