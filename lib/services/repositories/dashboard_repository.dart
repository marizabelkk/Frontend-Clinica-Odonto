import '../../core/network/api_client.dart';
import '../../core/network/api_errors.dart';
import '../../models/dashboard_coordenacao_model.dart';

class DashboardRepository {
  const DashboardRepository({required this.apiClient});

  final ApiClient apiClient;

  Future<DashboardCoordenacaoModel> getCoordenacao() async {
    final response = await apiClient.dio.get<Map<String, dynamic>>(
      'dashboard/coordenacao',
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException(
        'A API retornou uma resposta vazia para o dashboard.',
      );
    }
    return DashboardCoordenacaoModel.fromJson(data);
  }

  static String userMessageFor(Object error) => apiErrorMessage(
    error,
    fallback: 'Não foi possível carregar o dashboard. Tente novamente.',
  );
}
