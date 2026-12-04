import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_errors.dart';
import '../../models/documento_model.dart';

/// O servidor ainda não tem a rota de documentos (`404` ou `405`).
class DocumentosIndisponiveis implements Exception {
  const DocumentosIndisponiveis();
}

/// Dados de um anexo novo.
class NovoDocumento {
  const NovoDocumento({
    required this.nomeArquivo,
    required this.bytes,
    required this.tipo,
    required this.titulo,
    this.observacao,
    this.dataDocumento,
    this.atendimentoId,
    this.assinadoPor,
  });

  final String nomeArquivo;
  final Uint8List bytes;
  final TipoDocumento tipo;
  final String titulo;
  final String? observacao;
  final DateTime? dataDocumento;
  final int? atendimentoId;
  final String? assinadoPor;
}

class DocumentoRepository {
  const DocumentoRepository({required this.apiClient});

  final ApiClient apiClient;

  /// Arquivos grandes em rede lenta: mais tempo que o padrão.
  static const _tempoArquivo = Duration(minutes: 3);

  /// Documentos do prontuário e a situação do termo. Itens fora do formato
  /// são ignorados.
  Future<DocumentosProntuario> listar(int prontuarioId) async {
    final Object? data;
    try {
      data = (await apiClient.dio.get<Object?>(
        'prontuarios/$prontuarioId/documentos',
      )).data;
    } catch (error) {
      throw rotaInexistente(error) ? const DocumentosIndisponiveis() : error;
    }
    final itens = data is Map ? data['documentos'] : data;
    final documentos = [
      for (final item in itens is List ? itens : const [])
        ?DocumentoModel.tentar(item),
    ]..sort((a, b) => b.id.compareTo(a.id));
    return DocumentosProntuario(
      documentos: documentos,
      termo: TermoConsentimentoModel.deResposta(
        data is Map ? data['termo_consentimento'] : null,
        documentos,
      ),
    );
  }

  Future<DocumentoModel?> enviar(
    int prontuarioId,
    NovoDocumento novo, {
    void Function(double progresso)? onProgresso,
  }) async {
    final mime = mimeDaExtensao(novo.nomeArquivo);
    final form = FormData.fromMap({
      'arquivo': MultipartFile.fromBytes(
        novo.bytes,
        filename: novo.nomeArquivo,
        contentType: mime == null ? null : DioMediaType.parse(mime),
      ),
      'tipo': novo.tipo.apiValue,
      'titulo': novo.titulo,
      if (novo.observacao case final texto? when texto.isNotEmpty)
        'observacao': texto,
      if (novo.dataDocumento case final data?) 'data_documento': _dia(data),
      if (novo.atendimentoId case final id?) 'atendimento_id': '$id',
      if (novo.assinadoPor case final nome? when nome.isNotEmpty)
        'assinado_por': nome,
    });
    try {
      final response = await apiClient.dio.post<Object?>(
        'prontuarios/$prontuarioId/documentos',
        data: form,
        options: Options(
          sendTimeout: _tempoArquivo,
          receiveTimeout: _tempoArquivo,
        ),
        onSendProgress: onProgresso == null
            ? null
            : (enviado, total) {
                if (total > 0) onProgresso(enviado / total);
              },
      );
      return DocumentoModel.tentar(response.data);
    } catch (error) {
      throw rotaInexistente(error) ? const DocumentosIndisponiveis() : error;
    }
  }

  Future<Uint8List> baixar(int documentoId) async {
    try {
      final response = await apiClient.dio.get<List<int>>(
        'documentos/$documentoId/arquivo',
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: _tempoArquivo,
        ),
      );
      return Uint8List.fromList(response.data ?? const []);
    } catch (error) {
      throw rotaInexistente(error) ? const DocumentosIndisponiveis() : error;
    }
  }

  /// Exclusão lógica: o arquivo some da lista, mas fica guardado.
  Future<void> remover(int documentoId, {required String motivo}) async {
    try {
      await apiClient.dio.delete<void>(
        'documentos/$documentoId',
        data: {'motivo': motivo},
      );
    } catch (error) {
      throw rotaInexistente(error) ? const DocumentosIndisponiveis() : error;
    }
  }

  static String _dia(DateTime data) =>
      '${data.year.toString().padLeft(4, '0')}-'
      '${data.month.toString().padLeft(2, '0')}-'
      '${data.day.toString().padLeft(2, '0')}';

  static String mensagem(Object error, {required String fallback}) {
    if (error is DocumentosIndisponiveis) {
      return 'O servidor ainda não guarda documentos do prontuário.';
    }
    if (error is DioException) {
      switch (error.response?.statusCode) {
        case 413:
          return 'O arquivo passa do limite de '
              '${formatarTamanho(tamanhoMaximoDocumento)} do servidor.';
        case 415:
          return serverDetail(error) ??
              'Formato não aceito. Use PDF, JPG ou PNG.';
      }
    }
    return apiErrorMessage(error, fallback: fallback);
  }
}
