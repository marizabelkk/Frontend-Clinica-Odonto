import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_errors.dart';
import '../../models/atendimento_model.dart';
import '../../models/decisao_ficha_model.dart';
import '../../models/ficha_semiologia_model.dart';
import '../../models/paciente_model.dart';
import '../../models/professor_ficha_model.dart';

class ProfessorRepository {
  const ProfessorRepository({required this.apiClient});

  final ApiClient apiClient;

  Future<List<ProfessorFichaModel>> listPending() =>
      listByStatus(StatusFicha.aguardandoAprovacao);

  Future<List<ProfessorFichaModel>> listByStatus(StatusFicha status) => _list(
    'fichas',
    ProfessorFichaModel.fromJson,
    query: {'status': status.apiValue},
  );

  Future<List<PacienteModel>> listPatients() =>
      _list('pacientes', PacienteModel.fromJson);

  Future<List<DecisaoRegistradaModel>> listDecisions(int fichaId) =>
      _list('fichas/$fichaId/aprovacoes', DecisaoRegistradaModel.fromJson);

  Future<List<HistoricoFichaModel>> listHistory(int fichaId) =>
      _list('fichas/$fichaId/historico', HistoricoFichaModel.fromJson);

  Future<List<SinaisVitaisModel>> listVitalSigns(int atendimentoId) => _list(
    'atendimentos/$atendimentoId/sinais-vitais',
    SinaisVitaisModel.fromJson,
  );

  Future<List<T>> _list<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson, {
    Map<String, dynamic>? query,
  }) async {
    final response = await apiClient.dio.get<Object?>(
      path,
      queryParameters: query,
    );
    final data = response.data;
    if (data is! List) {
      throw const FormatException(
        'A API não retornou a lista no formato esperado.',
      );
    }
    return data
        .map((item) => fromJson(Map<String, dynamic>.from(item as Map)))
        .toList(growable: false);
  }

  Future<ProfessorFichaModel> getFicha(int id) async {
    final response = await apiClient.dio.get<Map<String, dynamic>>(
      'fichas/$id',
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException('A API retornou uma ficha vazia.');
    }
    return ProfessorFichaModel.fromJson(data);
  }

  Future<void> registerDecision({
    required int fichaId,
    required DecisaoProfessor decisao,
    String? observacao,
  }) async {
    final normalizedObservation = observacao?.trim();
    if (decisao == DecisaoProfessor.correcaoSolicitada &&
        (normalizedObservation == null || normalizedObservation.isEmpty)) {
      throw ArgumentError('Informe uma observação para solicitar correção.');
    }
    await apiClient.dio.post<void>(
      'fichas/$fichaId/aprovacoes',
      data: {
        'decisao': decisao.apiValue,
        // Ao aprovar, o comentário é opcional e também vai para o aluno.
        'observacao':
            normalizedObservation == null || normalizedObservation.isEmpty
            ? null
            : normalizedObservation,
      },
    );
  }

  /// Ficha aprovada com erro: volta para o aluno corrigir.
  Future<void> reabrir({required int fichaId, required String motivo}) =>
      apiClient.dio.patch<void>(
        'fichas/$fichaId/reabrir',
        data: {'motivo': motivo},
      );

  /// Anula a ficha (Coordenação). Ela deixa de valer e fica só para leitura.
  Future<void> anular({required int fichaId, required String motivo}) =>
      apiClient.dio.patch<void>(
        'fichas/$fichaId/anular',
        data: {'motivo': motivo},
      );

  /// `404` sem a mensagem da API, ou `405`: a rota ainda não existe.
  static bool rotaInexistente(Object error) {
    if (error is! DioException) return false;
    final code = error.response?.statusCode;
    return code == 405 || (code == 404 && serverDetail(error) == null);
  }

  /// O filtro `status=ANULADA` recusado: o servidor ainda não conhece o status.
  static bool statusRecusado(Object error) =>
      error is DioException &&
      const {400, 422}.contains(error.response?.statusCode);

  static String mensagemAoAnular(Object error) {
    if (rotaInexistente(error)) {
      return 'O servidor ainda não permite anular fichas.';
    }
    if (error is DioException && error.response?.statusCode == 403) {
      return serverDetail(error) ?? 'Só a Coordenação pode anular fichas.';
    }
    return userMessageFor(error);
  }

  static String userMessageFor(Object error) {
    if (error is ArgumentError) {
      return error.message.toString();
    }
    if (error is FormatException) {
      return 'A resposta da API não corresponde ao formato esperado.';
    }
    if (error is DioException) {
      final code = error.response?.statusCode;
      if (code == 401) return 'Sua sessão expirou. Entre novamente.';
      if (code == 403) {
        return 'Seu perfil não tem permissão para revisar fichas.';
      }
      if (code == 404) return 'A ficha não foi encontrada.';
      if (code == 400 || code == 409) {
        // Ex.: outra pessoa decidiu ou reabriu antes.
        return serverDetail(error) ??
            'A ficha mudou de situação. Atualize a tela.';
      }
      if (code == 422) return 'A API rejeitou a decisão ou os dados da ficha.';
      if (code != null && code >= 500) {
        return 'O serviço está indisponível no momento. Tente novamente.';
      }
      if (semConexao(error)) {
        return 'Não foi possível conectar à API. Verifique o endereço e tente novamente.';
      }
    }
    return 'Não foi possível carregar ou revisar a ficha.';
  }
}
