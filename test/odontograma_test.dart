import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/core/constants/api_constants.dart';
import 'package:ondonto_uninassau/core/network/api_client.dart';
import 'package:ondonto_uninassau/core/theme/app_theme.dart';
import 'package:ondonto_uninassau/models/odontograma_model.dart';
import 'package:ondonto_uninassau/services/repositories/odontograma_repository.dart';
import 'package:ondonto_uninassau/view_models/odontograma_view_model.dart';
import 'package:ondonto_uninassau/views/odontograma/widgets/mapa_dentes.dart';

void main() {
  group('MapaDentes', () {
    test('cobre os 52 dentes da numeração FDI (permanentes e decíduos)', () {
      expect(MapaDentes.dentes, [
        for (final (quadrante, total) in [
          (1, 8),
          (2, 8),
          (3, 8),
          (4, 8),
          (5, 5),
          (6, 5),
          (7, 5),
          (8, 5),
        ])
          for (var i = 1; i <= total; i++) quadrante * 10 + i,
      ]);
    });

    test('faces por arcada e posição no desenho', () {
      expect(MapaDentes.facesForTooth(11), [
        FaceDente.vestibular,
        FaceDente.palatina,
        FaceDente.mesial,
        FaceDente.distal,
        FaceDente.incisal,
        FaceDente.denteInteiro,
      ]);
      expect(MapaDentes.facesForTooth(36), [
        FaceDente.lingual,
        FaceDente.vestibular,
        FaceDente.mesial,
        FaceDente.distal,
        FaceDente.oclusal,
        FaceDente.denteInteiro,
      ]);
      // vestibular é a face de fora; mesial aponta para o meio da boca
      expect(MapaDentes.facePosition(11, FaceDente.vestibular).dy, isNegative);
      expect(MapaDentes.facePosition(41, FaceDente.vestibular).dy, isPositive);
      expect(MapaDentes.facePosition(11, FaceDente.mesial).dx, isPositive);
      expect(MapaDentes.facePosition(21, FaceDente.mesial).dx, isNegative);
      expect(MapaDentes.facePosition(84, FaceDente.mesial).dx, isPositive);
    });

    test('cada condição tem cor própria e aparece no escuro', () {
      for (final cores in [AppConditionColors.light, AppConditionColors.dark]) {
        expect(cores.colors, hasLength(14));
        expect(cores.colors.values.toSet(), hasLength(14));
      }
      final fundo = AppTheme.darkSurface.computeLuminance();
      for (final cor in AppConditionColors.dark.colors.values) {
        expect(
          (cor.computeLuminance() + .05) / (fundo + .05),
          greaterThanOrEqualTo(3),
          reason: '$cor',
        );
      }
    });

    test('descreve dente decíduo e permanente', () {
      expect(MapaDentes.describe(16), 'Dente 16 · permanente');
      expect(MapaDentes.describe(55), 'Dente 55 · decíduo');
    });
  });

  group('OdontogramaViewModel', () {
    late _Adapter adapter;
    late OdontogramaViewModel model;

    setUp(() {
      adapter = _Adapter();
      final dio = Dio(BaseOptions(baseUrl: ApiConstants.baseUrl))
        ..httpClientAdapter = adapter;
      model = OdontogramaViewModel(
        repository: OdontogramaRepository(apiClient: ApiClient(dio: dio)),
      );
    });

    test('carrega registros e catálogo e agrupa por dente', () async {
      await model.load(prontuarioId: 8, atendimentoId: 3);

      expect(model.errorMessage, isNull);
      expect(model.condicoes.single.nome, 'Cárie');
      expect(model.registrosPorDente.keys, [16]);
      model.selectTooth(16);
      expect(model.selectedToothRegistros.single.face, FaceDente.oclusal);
      expect(model.condicaoNome(1), 'Cárie');
    });

    test('cria, edita e exclui registros nas rotas do contrato', () async {
      await model.load(prontuarioId: 8, atendimentoId: 3);
      const input = OdontogramaRegistroInput(
        numeroDente: 16,
        face: FaceDente.mesial,
        condicaoId: 1,
        observacao: 'Profunda',
      );

      expect(await model.save(input), isNull);
      final post = adapter.requests.firstWhere((r) => r.method == 'POST');
      expect(post.path, 'atendimentos/3/odontograma/registros');
      expect(post.data, {
        'numero_dente': 16,
        'face': 'MESIAL',
        'condicao_id': 1,
        'observacao': 'Profunda',
      });

      final existing = model.registros.first;
      expect(await model.save(input, registro: existing), isNull);
      final put = adapter.requests.firstWhere((r) => r.method == 'PUT');
      expect(put.path, 'atendimentos/3/odontograma/registros/${existing.id}');

      expect(await model.remove(existing), isNull);
      final delete = adapter.requests.firstWhere((r) => r.method == 'DELETE');
      expect(
        delete.path,
        'atendimentos/3/odontograma/registros/${existing.id}',
      );
    });

    test('sem atendimento ativo não permite alterar', () async {
      await model.load(prontuarioId: 8);
      expect(
        await model.save(
          const OdontogramaRegistroInput(
            numeroDente: 11,
            face: FaceDente.incisal,
            condicaoId: 1,
          ),
        ),
        isNotNull,
      );
      expect(adapter.requests.where((r) => r.method == 'POST'), isEmpty);
    });
  });
}

class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  static const _registro =
      '{"id":7,"odontograma_id":1,"atendimento_id":3,"numero_dente":16,'
      '"face":"OCLUSAL","condicao_id":1,"observacao":"Cavidade",'
      '"registrado_por":4,"registrado_em":"2026-11-14T10:00:00"}';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (options.method == 'DELETE') {
      return ResponseBody.fromString('', 204);
    }
    final body = switch ((options.method, options.path)) {
      ('GET', 'prontuarios/8/odontograma') => jsonEncode({
        'id': 1,
        'prontuario_id': 8,
        'registros': [jsonDecode(_registro)],
      }),
      ('GET', 'condicoes-odontologicas') =>
        '[{"id":1,"codigo":"CARIE","nome":"Cárie","ativo":true}]',
      _ => _registro,
    };
    return ResponseBody.fromString(
      body,
      options.method == 'POST' ? 201 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
