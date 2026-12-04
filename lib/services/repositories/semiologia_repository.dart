import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_errors.dart';
import '../../models/decisao_ficha_model.dart';
import '../../models/ficha_semiologia_model.dart';

class SemiologiaRepository {
  const SemiologiaRepository({required this.apiClient});

  final ApiClient apiClient;

  Future<FichaSemiologiaModel> getFicha(int fichaId) async {
    final response = await apiClient.dio.get<Map<String, dynamic>>(
      'fichas/$fichaId',
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException('A API retornou uma ficha vazia.');
    }
    return FichaSemiologiaModel.fromJson(data);
  }

  /// Só o aluno dono da ficha, o professor e a Coordenação.
  Future<List<DecisaoRegistradaModel>> listDecisoes(int fichaId) =>
      _list('fichas/$fichaId/aprovacoes', DecisaoRegistradaModel.fromJson);

  /// Mesma permissão de [listDecisoes].
  Future<List<HistoricoFichaModel>> listHistorico(int fichaId) =>
      _list('fichas/$fichaId/historico', HistoricoFichaModel.fromJson);

  Future<List<T>> _list<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final response = await apiClient.dio.get<List<dynamic>>(path);
    return [
      for (final item in response.data ?? const <dynamic>[])
        fromJson(Map<String, dynamic>.from(item as Map)),
    ];
  }

  Future<FichaSemiologiaModel> createFicha(int atendimentoId) async {
    final response = await apiClient.dio.post<Map<String, dynamic>>(
      'atendimentos/$atendimentoId/fichas/semiologia',
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException(
        'A API retornou uma resposta vazia ao criar a ficha.',
      );
    }
    return FichaSemiologiaModel.fromJson(data);
  }

  Future<void> saveDraft({
    required int fichaId,
    required SemiologiaDraftModel draft,
  }) async {
    await apiClient.dio.patch<void>('fichas/$fichaId', data: draft.toJson());
  }

  Future<void> deleteDraft(int fichaId) async {
    await apiClient.dio.delete<void>('fichas/$fichaId');
  }

  Future<StatusFicha> submit(int fichaId) async {
    final response = await apiClient.dio.patch<Map<String, dynamic>>(
      'fichas/$fichaId/submeter',
    );
    final status = response.data?['status'];
    if (status is! String) {
      throw const FormatException(
        'A API não retornou o status após a submissão da ficha.',
      );
    }
    return StatusFicha.fromApi(status);
  }

  /// Devolve o status para onde a ficha voltou.
  Future<StatusFicha> cancelarEnvio(int fichaId) async {
    final response = await apiClient.dio.patch<Map<String, dynamic>>(
      'fichas/$fichaId/cancelar-envio',
    );
    final status = response.data?['status'];
    if (status is! String) {
      throw const FormatException(
        'A API não retornou o status após cancelar o envio.',
      );
    }
    return StatusFicha.fromApi(status);
  }

  static String userMessageFor(Object error) {
    if (error is FormatException) {
      return 'O sistema respondeu de um jeito inesperado. Tente novamente.';
    }
    if (error is DioException) {
      final code = error.response?.statusCode;
      if (code == 401) return 'Sua sessão expirou. Entre novamente.';
      if (code == 403) return 'Você não tem permissão para alterar esta ficha.';
      if (code == 404) return 'A ficha não foi encontrada.';
      if (code == 422) {
        return 'O sistema não aceitou os dados enviados. Revise a ficha.';
      }
      if (code == 409) {
        return serverDetail(error) ??
            'A ficha não pode ser alterada no estado atual.';
      }
      if (code != null && code >= 500) {
        return 'O serviço está indisponível no momento. Tente novamente mais tarde.';
      }
      if (semConexao(error)) {
        return 'Não foi possível conectar. Verifique sua internet e tente novamente.';
      }
    }
    return 'Não foi possível salvar ou enviar a ficha.';
  }
}
