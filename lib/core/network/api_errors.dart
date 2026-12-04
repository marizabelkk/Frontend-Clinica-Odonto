import 'package:dio/dio.dart';

/// Texto `detail` devolvido pela API (`{"detail": "..."}`), se houver.
String? serverDetail(Object error) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map && data['detail'] is String) {
      return data['detail'] as String;
    }
  }
  return null;
}

/// Mensagem do servidor para uma rota que ele não conhece.
const _rotaDesconhecida = 'Recurso não encontrado.';

/// O servidor ainda não tem esta rota: `405`, ou `404` sem mensagem própria.
/// O `404` de um registro que não existe traz a mensagem do registro
/// (ex.: "Ficha não encontrada.") e não conta como rota inexistente.
bool rotaInexistente(Object error) {
  if (error is! DioException) return false;
  final code = error.response?.statusCode;
  if (code == 405) return true;
  final detail = serverDetail(error);
  return code == 404 && (detail == null || detail == _rotaDesconhecida);
}

/// A chamada não chegou ao servidor, ou a resposta não chegou a tempo.
bool semConexao(DioException error) =>
    error.type == DioExceptionType.connectionError ||
    error.type == DioExceptionType.connectionTimeout ||
    error.type == DioExceptionType.receiveTimeout ||
    error.type == DioExceptionType.sendTimeout;

/// Mensagem amigável para qualquer falha de chamada à API.
/// Mostra o `detail` do servidor em erros 4xx e no 503 (que traz a orientação
/// de como resolver, ex.: banco não inicializado).
String apiErrorMessage(Object error, {required String fallback}) {
  if (error is FormatException) {
    return 'A resposta do servidor está fora do formato esperado.';
  }
  if (error is DioException) {
    final status = error.response?.statusCode;
    final detail = serverDetail(error);
    if (status == 403) {
      return detail ?? 'Seu perfil não tem permissão para esta ação.';
    }
    if (status == 503) {
      return detail ?? 'O serviço está indisponível no momento.';
    }
    if (status != null && status >= 500) {
      return 'O serviço está indisponível no momento. Tente novamente mais tarde.';
    }
    if (status != null && detail != null) return detail;
    if (semConexao(error)) {
      return 'Não foi possível conectar. Verifique sua internet e tente novamente.';
    }
  }
  return fallback;
}
