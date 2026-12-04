import '../../core/network/api_client.dart';
import '../../core/network/api_errors.dart';
import '../../models/dashboard_coordenacao_model.dart';

class DashboardRepository {
  const DashboardRepository({required this.apiClient});

  final ApiClient apiClient;

  /// [desde] entra no período; [ate] é o primeiro instante fora dele.
  Future<DashboardCoordenacaoModel> getCoordenacao({
    DateTime? desde,
    DateTime? ate,
  }) async {
    final response = await apiClient.dio.get<Map<String, dynamic>>(
      'dashboard/coordenacao',
      queryParameters: {
        if (desde != null) 'desde': desde.toUtc().toIso8601String(),
        if (ate != null) 'ate': ate.toUtc().toIso8601String(),
      },
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException(
        'O servidor retornou uma resposta vazia para o painel.',
      );
    }
    return DashboardCoordenacaoModel.fromJson(data);
  }

  static String userMessageFor(Object error) => apiErrorMessage(
    error,
    fallback: 'Não foi possível carregar os números. Tente novamente.',
  );
}
