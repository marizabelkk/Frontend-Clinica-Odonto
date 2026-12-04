import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/core/network/api_client.dart';
import 'package:ondonto_uninassau/core/network/auth_token_store.dart';
import 'package:ondonto_uninassau/main.dart';
import 'package:ondonto_uninassau/models/documento_model.dart';
import 'package:ondonto_uninassau/models/paciente_model.dart';
import 'package:ondonto_uninassau/services/arquivos/arquivos_dispositivo.dart';
import 'package:ondonto_uninassau/services/relatorio/termo_consentimento_pdf.dart';
import 'package:ondonto_uninassau/services/repositories/atendimento_repository.dart';
import 'package:ondonto_uninassau/services/repositories/autenticacao_repository.dart';
import 'package:ondonto_uninassau/services/repositories/documento_repository.dart';
import 'package:ondonto_uninassau/services/repositories/paciente_repository.dart';
import 'package:ondonto_uninassau/services/repositories/professor_repository.dart';
import 'package:ondonto_uninassau/services/repositories/semiologia_repository.dart';
import 'package:ondonto_uninassau/ui/components/components.dart';
import 'package:ondonto_uninassau/view_models/documentos_view_model.dart';
import 'package:ondonto_uninassau/views/pacientes/prontuario/prontuario_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// PNG de 1×1 pixel.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGA'
  'hKmMIQAAAABJRU5ErkJggg==',
);

const _listar = 'GET prontuarios/111/documentos';
const _enviar = 'POST prontuarios/111/documentos';
const _rotaDesconhecida = (404, {'detail': 'Recurso não encontrado.'});

final _documentos = [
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

class _Arquivos extends ArquivosDispositivo {
  _Arquivos();

  ArquivoEscolhido? escolhido = ArquivoEscolhido(
    nome: 'termo.pdf',
    bytes: Uint8List.fromList(utf8.encode('%PDF-1.4 termo')),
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

  /// Resposta da lista; muda depois de anexar o termo.
  (int, Object?) lista = (200, {'documentos': _documentos});
  final Map<String, (int, Object?)> respostas = {};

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
          'GET especialidades' => (200, <Object>[]),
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
                {
                  'id': 4,
                  'especialidade_nome': 'Prótese',
                  'iniciado_em': '2026-11-20T09:00:00',
                  'status': 'APROVADA',
                  'aluno_nome': 'Joana Silva',
                },
              ],
            },
          ),
          _listar => lista,
          _enviar => (201, {'id': 9, 'nome_arquivo': 'termo.pdf'}),
          'DELETE documentos/7' => (204, null),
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

DocumentoRepository _repositorio(_Api api) => DocumentoRepository(
  apiClient: ApiClient(
    dio: Dio(BaseOptions(baseUrl: 'https://test.invalid/api/v1'))
      ..httpClientAdapter = api,
  ),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('modelos', () {
    test('documento: tipo desconhecido, título e itens estranhos', () {
      final itens = [for (final j in _documentos) ?DocumentoModel.tentar(j)];
      expect(itens.map((d) => d.id), [7, 5, 3]);
      expect(itens[0].imagem, isTrue);
      expect(itens[1].pdf, isTrue);
      expect(itens[2].tipo, TipoDocumento.desconhecido);
      expect(itens[2].titulo, 'outro.pdf');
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

    test('termo: do bloco da API ou do documento mais recente', () {
      final docs = [
        for (final id in [2, 6])
          DocumentoModel(
            id: id,
            tipo: TipoDocumento.termoConsentimento,
            titulo: 'Termo',
            nomeArquivo: 't.pdf',
            assinadoPor: 'Assinante $id',
          ),
      ];
      final derivado = TermoConsentimentoModel.deResposta(null, docs);
      expect(derivado.situacao, SituacaoTermo.assinado);
      expect(derivado.documentoId, 6);
      expect(derivado.assinadoPor, 'Assinante 6');
      expect(
        TermoConsentimentoModel.deResposta(null, const []).situacao,
        SituacaoTermo.pendente,
      );
      final bloco = TermoConsentimentoModel.deResposta({
        'situacao': 'REVOGADO',
        'assinado_em': '2026-12-02T10:00:00',
      }, docs);
      expect(bloco.situacao, SituacaoTermo.revogado);
      // situação desconhecida: volta aos documentos
      expect(
        TermoConsentimentoModel.deResposta({'situacao': 'X'}, docs).situacao,
        SituacaoTermo.assinado,
      );
    });

    test('termo em PDF com os dados do paciente', () async {
      expect(formatarCpf('12345678901'), '123.456.789-01');
      expect(formatarCpf('123'), '123');
      expect(
        nomeArquivoTermo('Bruno Lima'),
        'termo-consentimento-bruno-lima.pdf',
      );
      expect(
        nomeArquivoTermo('Ândrea Conceição'),
        'termo-consentimento-andrea-conceicao.pdf',
      );
      expect(nomeArquivoTermo(null), 'termo-consentimento.pdf');
      final bytes = await gerarTermoConsentimento(
        PacienteModel.fromJson(Map<String, dynamic>.from(_paciente)),
        geradoEm: DateTime(2026, 12, 4),
      );
      expect(latin1.decode(bytes.sublist(0, 5)), '%PDF-');
    });
  });

  group('DocumentoRepository', () {
    test('lista de objeto ou direto, mais novos primeiro', () async {
      final api = _Api();
      final repo = _repositorio(api);
      final dados = await repo.listar(111);
      expect(dados.documentos.map((d) => d.id), [7, 5, 3]);
      expect(dados.termo.situacao, SituacaoTermo.pendente);
      api.lista = (200, _documentos.take(1).toList());
      expect((await repo.listar(111)).documentos, hasLength(1));
    });

    test(
      'rota desconhecida vira indisponível; registro faltando, erro',
      () async {
        final api = _Api()..lista = _rotaDesconhecida;
        final repo = _repositorio(api);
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
      await _repositorio(api).enviar(
        111,
        NovoDocumento(
          nomeArquivo: 'termo.pdf',
          bytes: Uint8List.fromList([1, 2, 3]),
          tipo: TipoDocumento.termoConsentimento,
          titulo: 'Termo de consentimento',
          dataDocumento: DateTime(2026, 12, 3),
          assinadoPor: 'Maria Lima (mãe)',
          observacao: '',
        ),
      );
      final form = api.corpos[_enviar]! as FormData;
      expect(Map.fromEntries(form.fields), {
        'tipo': 'TERMO_CONSENTIMENTO',
        'titulo': 'Termo de consentimento',
        'data_documento': '2026-12-03',
        'assinado_por': 'Maria Lima (mãe)',
      });
      final arquivo = form.files.single;
      expect(arquivo.key, 'arquivo');
      expect(arquivo.value.filename, 'termo.pdf');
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
    test('arquivo grande nem chega a ser enviado', () async {
      final api = _Api();
      final model = DocumentosViewModel(repository: _repositorio(api));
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
      final model = DocumentosViewModel(repository: _repositorio(api));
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

    Future<void> abrir(
      WidgetTester tester,
      _Api api,
      _Arquivos arquivos, {
      double largura = 1440,
    }) async {
      final tokenStore = AuthTokenStore();
      final client = ApiClient(
        dio: Dio(BaseOptions(baseUrl: 'https://test.invalid/api/v1'))
          ..httpClientAdapter = api,
        tokenProvider: () async => tokenStore.accessToken,
      );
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

    Future<void> abaDocumentos(WidgetTester tester) => tocar(
      tester,
      naTela(
        find.descendant(
          of: find.byType(AppTabBar),
          matching: find.text('Documentos'),
        ),
      ),
    );

    final dialogo = find.byType(AlertDialog);

    testWidgets('termo pendente: gerar, anexar e ver assinado', (tester) async {
      final api = _Api();
      final arquivos = _Arquivos();
      await abrir(tester, api, arquivos);
      expect(
        naTela(find.text('Termo de consentimento pendente')),
        findsOneWidget,
      );

      await tocar(tester, naTela(find.text('Gerar termo para assinar')));
      final termo = arquivos.salvos['termo-consentimento-bruno-lima.pdf']!;
      expect(latin1.decode(termo.sublist(0, 5)), '%PDF-');

      await tocar(tester, naTela(find.text('Anexar termo assinado')));
      expect(find.text('Anexar termo assinado'), findsWidgets);
      await tocar(tester, find.text('Enviar'));
      expect(find.text('Escolha o arquivo.'), findsOneWidget);
      await tocar(tester, find.byKey(const Key('documento-escolher')));
      expect(find.text('termo.pdf · 14 B'), findsOneWidget);
      await tocar(tester, find.text('Enviar'));
      expect(find.text('Informe quem assinou.'), findsOneWidget);
      expect(api.chamadas, isNot(contains(_enviar)));

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('documento-assinado-por')),
          matching: find.byType(TextField),
        ),
        'Maria Lima (mãe)',
      );
      api.lista = (
        200,
        {
          'documentos': [
            {
              'id': 9,
              'tipo': 'TERMO_CONSENTIMENTO',
              'titulo': 'Termo de consentimento',
              'nome_arquivo': 'termo.pdf',
              'assinado_por': 'Maria Lima (mãe)',
              'data_documento': '2026-12-03',
            },
          ],
        },
      );
      await tocar(tester, find.text('Enviar'));
      final form = api.corpos[_enviar]! as FormData;
      expect(
        Map.fromEntries(form.fields),
        containsPair('tipo', 'TERMO_CONSENTIMENTO'),
      );
      expect(dialogo, findsNothing);
      expect(find.text('Documento anexado ao prontuário.'), findsOneWidget);
      expect(
        naTela(find.text('Assinado em 03/12/2026 por Maria Lima (mãe)')),
        findsOneWidget,
      );
      expect(naTela(find.text('Ver termo assinado')), findsOneWidget);
    });

    testWidgets('lista agrupada, abrir imagem e salvar PDF', (tester) async {
      final arquivos = _Arquivos();
      await abrir(tester, _Api(), arquivos);
      await abaDocumentos(tester);
      for (final grupo in ['Exames', 'Documentos', 'Outros']) {
        expect(naTela(find.text(grupo)), findsWidgets);
      }
      expect(
        naTela(
          find.textContaining(
            'De 20/11/2026 · Atendimento 4 · panoramica.png · 2,3 MB',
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

    testWidgets('anexar exame ligado ao atendimento; arquivo grande barra', (
      tester,
    ) async {
      final api = _Api();
      final arquivos = _Arquivos()
        ..escolhido = ArquivoEscolhido(
          nome: 'grande.jpg',
          bytes: Uint8List(tamanhoMaximoDocumento + 1),
        );
      await abrir(tester, api, arquivos);
      await abaDocumentos(tester);
      await tocar(tester, find.byKey(const Key('documento-anexar')));
      expect(find.text('Anexar documento'), findsWidgets);
      await tocar(tester, find.byKey(const Key('documento-escolher')));
      expect(find.textContaining('O limite é 10,0 MB'), findsOneWidget);
      await tocar(tester, find.text('Enviar'));
      expect(api.chamadas, isNot(contains(_enviar)));

      arquivos.escolhido = ArquivoEscolhido(nome: 'raio-x.png', bytes: _png);
      await tocar(tester, find.byKey(const Key('documento-escolher')));
      // o título vem do nome do arquivo
      expect(find.text('raio-x'), findsOneWidget);
      await tocar(tester, find.byKey(const Key('documento-atendimento')));
      await tocar(
        tester,
        find.text('Atendimento 4 · Prótese · 20/11/2026').last,
      );
      await tocar(tester, find.text('Enviar'));
      final campos = Map.fromEntries((api.corpos[_enviar]! as FormData).fields);
      expect(campos, {
        'tipo': 'EXAME',
        'titulo': 'raio-x',
        'atendimento_id': '4',
      });
      expect(dialogo, findsNothing);
    });

    testWidgets('remove só o que enviou, com motivo', (tester) async {
      final api = _Api();
      await abrir(tester, api, _Arquivos());
      await abaDocumentos(tester);
      Finder menuDe(String titulo) => naTela(
        find.descendant(
          of: find.widgetWithText(AppListItem, titulo),
          matching: find.byType(AppMoreMenu),
        ),
      );
      await tocar(tester, menuDe('Radiografia panorâmica'));
      await tocar(tester, find.text('Remover').last);
      expect(find.text('Remover documento?'), findsOneWidget);
      await tocar(tester, find.widgetWithText(FilledButton, 'Remover'));
      expect(api.chamadas, isNot(contains('DELETE documentos/7')));
      await tester.enterText(
        find.descendant(of: dialogo, matching: find.byType(TextField)),
        'Arquivo do paciente errado',
      );
      await tocar(tester, find.widgetWithText(FilledButton, 'Remover'));
      expect(api.corpos['DELETE documentos/7'], {
        'motivo': 'Arquivo do paciente errado',
      });
      expect(find.text('Documento removido do prontuário.'), findsOneWidget);
      // o laudo foi enviado por outra pessoa
      await tocar(tester, menuDe('Laudo do médico'));
      expect(find.text('Salvar no dispositivo'), findsOneWidget);
      expect(find.text('Remover'), findsNothing);
    });

    testWidgets('a Responsável Técnica remove o de qualquer pessoa', (
      tester,
    ) async {
      await abrir(tester, _Api('RESPONSAVEL_TECNICA'), _Arquivos());
      await abaDocumentos(tester);
      await tocar(
        tester,
        naTela(
          find.descendant(
            of: find.widgetWithText(AppListItem, 'Laudo do médico'),
            matching: find.byType(AppMoreMenu),
          ),
        ),
      );
      expect(find.text('Remover'), findsOneWidget);
    });

    for (final largura in [360.0, 1440.0]) {
      testWidgets('sem a rota no servidor ($largura): termo em papel', (
        tester,
      ) async {
        final api = _Api()..lista = _rotaDesconhecida;
        final arquivos = _Arquivos();
        await abrir(tester, api, arquivos, largura: largura);
        expect(
          naTela(find.textContaining('O servidor ainda não guarda documentos')),
          findsOneWidget,
        );
        expect(naTela(find.text('Anexar termo assinado')), findsNothing);
        await tocar(tester, naTela(find.text('Gerar termo para assinar')));
        expect(arquivos.salvos, hasLength(1));
        await abaDocumentos(tester);
        expect(naTela(find.text('Ainda não disponível')), findsOneWidget);
        expect(find.byKey(const Key('documento-anexar')), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
