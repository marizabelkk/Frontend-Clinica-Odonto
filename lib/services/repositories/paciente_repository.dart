import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_errors.dart';
import '../../models/paciente_model.dart';
import '../../models/prontuario_model.dart';

class PacienteRepository {
  const PacienteRepository({required this.apiClient});

  final ApiClient apiClient;

  Future<List<PacienteModel>> searchPatients({
    String? nome,
    String? cpf,
  }) async {
    final queryParameters = <String, dynamic>{
      if (nome != null && nome.trim().isNotEmpty) 'busca': nome.trim(),
      if (cpf != null && cpf.trim().isNotEmpty) 'cpf': _digitsOnly(cpf),
    };

    final response = await apiClient.dio.get<Object?>(
      'pacientes',
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
    final data = response.data;
    if (data is! List) {
      throw const FormatException(
        'A API não retornou a lista de pacientes no formato esperado.',
      );
    }
    return data
        .map(
          (item) =>
              PacienteModel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false);
  }

  Future<PacienteModel> createPatient(PacienteModel paciente) async {
    final response = await apiClient.dio.post<Map<String, dynamic>>(
      'pacientes',
      data: paciente.toCreateJson(),
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException(
        'A API retornou uma resposta vazia ao cadastrar o paciente.',
      );
    }
    return PacienteModel.fromJson(data);
  }

  Future<PacienteModel> updatePatient(PacienteModel paciente) async {
    final id = paciente.pacienteId;
    if (id == null) {
      throw const FormatException('O paciente não possui identificador.');
    }
    final response = await apiClient.dio.put<Map<String, dynamic>>(
      'pacientes/$id',
      data: paciente.toUpdateJson(),
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException(
        'A API retornou uma resposta vazia ao atualizar o paciente.',
      );
    }
    return PacienteModel.fromJson(data);
  }

  Future<void> deletePatient(int id) async {
    await apiClient.dio.delete<void>('pacientes/$id');
  }

  Future<ProntuarioModel> getProntuario(int pacienteId) async {
    // Contract v2 identifies the patient in this route; this is Paciente.id,
    // not the linked Prontuario.id returned as prontuario_id.
    final response = await apiClient.dio.get<Map<String, dynamic>>(
      'pacientes/$pacienteId/prontuario',
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException(
        'A API retornou uma resposta vazia para o prontuário.',
      );
    }
    return ProntuarioModel.fromJson(data);
  }

  /// Catálogo de condições médicas.
  Future<List<({int id, String nome})>> listCondicoesMedicas() async {
    final response = await apiClient.dio.get<List<dynamic>>(
      'condicoes-medicas',
    );
    return [
      for (final item in response.data ?? const <dynamic>[])
        (id: (item as Map)['id'] as int, nome: item['nome'] as String),
    ];
  }

  /// Cria quando [id] é null; senão, altera.
  Future<void> saveClinico(
    int pacienteId,
    TipoClinico tipo,
    Map<String, Object?> dados, {
    int? id,
  }) async {
    final rota = 'pacientes/$pacienteId/${tipo.rota}';
    if (id == null) {
      await apiClient.dio.post<void>(rota, data: dados);
    } else {
      await apiClient.dio.put<void>('$rota/$id', data: dados);
    }
  }

  /// O servidor só inativa: o registro antigo continua guardado.
  Future<void> removeClinico(int pacienteId, TipoClinico tipo, int id) async {
    await apiClient.dio.delete<void>('pacientes/$pacienteId/${tipo.rota}/$id');
  }

  static String userMessageFor(Object error) {
    if (error is FormatException) {
      return 'A resposta da API está fora do formato esperado.';
    }
    if (error is DioException) {
      final statusCode = error.response?.statusCode;
      if (statusCode == 401) return 'Sua sessão expirou. Entre novamente.';
      if (statusCode == 403) {
        return 'Seu perfil não tem permissão para esta operação.';
      }
      if (statusCode == 404) return 'Paciente ou prontuário não encontrado.';
      if (statusCode == 409) {
        final data = error.response?.data;
        if (data is Map) {
          final message = data['message'] ?? data['detail'] ?? data['erro'];
          if (message is String && message.isNotEmpty) return message;
        }
        return 'A operação não pode ser concluída porque há dados vinculados ao paciente.';
      }
      if (statusCode == 422) {
        return 'A API rejeitou os dados. Revise o cadastro e tente novamente.';
      }
      if (statusCode != null && statusCode >= 500) {
        return 'O serviço está indisponível no momento. Tente novamente mais tarde.';
      }
      if (semConexao(error)) {
        return 'Não foi possível conectar à API. Verifique o endereço e tente novamente.';
      }
    }
    return 'Não foi possível concluir a operação. Tente novamente.';
  }

  static String _digitsOnly(String value) =>
      value.replaceAll(RegExp(r'\D'), '');
}
