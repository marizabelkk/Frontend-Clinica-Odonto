import '../../core/network/api_client.dart';
import '../../core/network/api_errors.dart';
import '../../models/odontograma_model.dart';

/// O servidor ainda não tem o recurso (`404` ou `405` na rota nova).
class OdontogramaRecursoIndisponivel implements Exception {
  const OdontogramaRecursoIndisponivel();
}

class OdontogramaRepository {
  const OdontogramaRepository({required this.apiClient});

  final ApiClient apiClient;

  /// Todos os registros do prontuário (inclui atendimentos anteriores).
  Future<List<OdontogramaRegistroModel>> listByProntuario(
    int prontuarioId,
  ) async {
    final response = await apiClient.dio.get<Map<String, dynamic>>(
      'prontuarios/$prontuarioId/odontograma',
    );
    final registros = response.data?['registros'] as List<dynamic>? ?? const [];
    return registros
        .map(
          (item) =>
              OdontogramaRegistroModel.fromJson(item as Map<String, dynamic>),
        )
        .toList(growable: false);
  }

  Future<List<CondicaoOdontologicaModel>> listCondicoes() async {
    final response = await apiClient.dio.get<List<dynamic>>(
      'condicoes-odontologicas',
    );
    return (response.data ?? const [])
        .map(
          (item) =>
              CondicaoOdontologicaModel.fromJson(item as Map<String, dynamic>),
        )
        .toList(growable: false);
  }

  Future<OdontogramaRegistroModel> create({
    required int atendimentoId,
    required OdontogramaRegistroInput input,
  }) async {
    final response = await apiClient.dio.post<Map<String, dynamic>>(
      'atendimentos/$atendimentoId/odontograma/registros',
      data: input.toJson(),
    );
    return OdontogramaRegistroModel.fromJson(response.data!);
  }

  Future<OdontogramaRegistroModel> update({
    required int atendimentoId,
    required int registroId,
    required OdontogramaRegistroInput input,
  }) async {
    final response = await apiClient.dio.put<Map<String, dynamic>>(
      'atendimentos/$atendimentoId/odontograma/registros/$registroId',
      data: input.toJson(),
    );
    return OdontogramaRegistroModel.fromJson(response.data!);
  }

  /// Versões das marcas do prontuário, da mais antiga para a mais nova.
  /// [OdontogramaRecursoIndisponivel] quando o servidor não tem a rota.
  /// Itens fora do formato são ignorados.
  Future<List<EventoOdontogramaModel>> listHistorico(int prontuarioId) async {
    final Object? data;
    try {
      data = (await apiClient.dio.get<Object?>(
        'prontuarios/$prontuarioId/odontograma/historico',
      )).data;
    } catch (error) {
      throw rotaInexistente(error)
          ? const OdontogramaRecursoIndisponivel()
          : error;
    }
    final itens = data is Map ? data['eventos'] : data;
    return [
      for (final item in itens is List ? itens : const [])
        ?EventoOdontogramaModel.tentar(item),
    ];
  }

  /// Altera uma condição já aprovada ([registroId], de outro atendimento)
  /// dentro do atendimento [atendimentoId]. Vale quando a ficha for aprovada.
  Future<OdontogramaRegistroModel> alterarAprovada({
    required int atendimentoId,
    required int registroId,
    required OdontogramaRegistroInput input,
    required String motivo,
  }) => _mudarAprovada(
    'atendimentos/$atendimentoId/odontograma/registros/$registroId/substituir',
    {...input.toJson(), 'motivo': motivo},
  );

  /// Pede a remoção de uma condição já aprovada. Vale quando a ficha for
  /// aprovada.
  Future<OdontogramaRegistroModel> removerAprovada({
    required int atendimentoId,
    required int registroId,
    required String motivo,
  }) => _mudarAprovada(
    'atendimentos/$atendimentoId/odontograma/registros/$registroId/remover',
    {'motivo': motivo},
  );

  Future<OdontogramaRegistroModel> _mudarAprovada(
    String rota,
    Map<String, dynamic> corpo,
  ) async {
    try {
      final response = await apiClient.dio.post<Map<String, dynamic>>(
        rota,
        data: corpo,
      );
      return OdontogramaRegistroModel.fromJson(response.data!);
    } catch (error) {
      throw rotaInexistente(error)
          ? const OdontogramaRecursoIndisponivel()
          : error;
    }
  }

  Future<void> delete({
    required int atendimentoId,
    required int registroId,
  }) async {
    await apiClient.dio.delete<void>(
      'atendimentos/$atendimentoId/odontograma/registros/$registroId',
    );
  }
}
