import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_errors.dart';
import '../../models/usuario_model.dart';

/// Pessoa da equipe vista pela Responsável Técnica: só o necessário.
class MembroEquipeModel {
  const MembroEquipeModel({
    required this.id,
    required this.nome,
    this.email,
    this.matricula,
    this.ativo,
  });

  final int id;
  final String nome;
  final String? email, matricula;

  /// Null quando a API não informa (a listagem de alunos só traz ativos).
  final bool? ativo;

  factory MembroEquipeModel.fromJson(Map<String, dynamic> json) =>
      MembroEquipeModel(
        id: json['id'] as int,
        nome: json['nome'] as String? ?? '—',
        email: json['email'] as String?,
        matricula: json['matricula'] as String?,
        ativo: json['ativo'] is bool ? json['ativo'] as bool : null,
      );

  factory MembroEquipeModel.deUsuario(UsuarioModel usuario) =>
      MembroEquipeModel(
        id: usuario.id,
        nome: usuario.nome,
        email: usuario.email,
        matricula: usuario.matricula,
        ativo: usuario.ativo,
      );
}

/// Recurso que o servidor ainda não oferece a este perfil.
class RecursoIndisponivel implements Exception {
  const RecursoIndisponivel();
}

/// Alunos ativos e contas da Recepção, para a Responsável Técnica.
class EquipeRepository {
  const EquipeRepository({required this.apiClient});

  final ApiClient apiClient;

  /// `404`, `405` ou `403`: o servidor ainda não liberou o recurso.
  static bool _indisponivel(Object error) =>
      error is DioException &&
      const {403, 404, 405}.contains(error.response?.statusCode);

  /// Primeiro `GET /alunos?ativo=true` (listagem enxuta, aberta também ao
  /// professor). Sem ela, `GET /usuarios?perfil=ALUNO&ativo=true`.
  /// [RecursoIndisponivel] quando nenhuma das duas está liberada.
  Future<List<MembroEquipeModel>> listAlunosAtivos() async {
    try {
      final response = await apiClient.dio.get<List<dynamic>>(
        'alunos',
        queryParameters: {'ativo': true},
      );
      return [
        for (final item in response.data ?? const [])
          MembroEquipeModel.fromJson(Map<String, dynamic>.from(item as Map)),
      ].where((aluno) => aluno.ativo != false).toList(growable: false);
    } catch (error) {
      if (!_indisponivel(error)) rethrow;
    }
    final usuarios = await _usuarios(PerfilUsuario.aluno, ativo: true);
    return [
      for (final usuario in usuarios)
        if (usuario.ativo) MembroEquipeModel.deUsuario(usuario),
    ];
  }

  /// Contas da Recepção, ativas e inativas.
  Future<List<MembroEquipeModel>> listRecepcao() async => [
    for (final usuario in await _usuarios(PerfilUsuario.recepcao))
      MembroEquipeModel.deUsuario(usuario),
  ];

  /// Cria a conta já ativa, com a senha inicial informada.
  Future<MembroEquipeModel> criarRecepcao({
    required String nome,
    required String email,
    required String senha,
  }) async {
    final response = await apiClient.dio.post<Map<String, dynamic>>(
      'usuarios',
      data: {
        'nome': nome,
        'email': email,
        'senha': senha,
        'perfil': PerfilUsuario.recepcao.apiValue,
      },
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException('Resposta vazia ao criar a conta.');
    }
    return MembroEquipeModel.fromJson(data);
  }

  /// O filtro de perfil é conferido aqui também: um servidor que o ignore
  /// não mostra contas de outros perfis.
  Future<List<UsuarioModel>> _usuarios(
    PerfilUsuario perfil, {
    bool? ativo,
  }) async {
    try {
      final response = await apiClient.dio.get<List<dynamic>>(
        'usuarios',
        queryParameters: {'perfil': perfil.apiValue, 'ativo': ?ativo},
      );
      return [
        for (final item in response.data ?? const [])
          UsuarioModel.fromJson(Map<String, dynamic>.from(item as Map)),
      ].where((usuario) => usuario.perfil == perfil).toList(growable: false);
    } catch (error) {
      if (_indisponivel(error)) throw const RecursoIndisponivel();
      rethrow;
    }
  }

  static String userMessageFor(Object error) => apiErrorMessage(
    error,
    fallback: 'Não foi possível carregar a equipe. Tente novamente.',
  );

  /// Criar a conta: o `403` quer dizer que o servidor ainda não liberou.
  static String mensagemAoCriar(Object error) =>
      error is DioException && error.response?.statusCode == 403
      ? 'O servidor ainda não permite que a Responsável Técnica crie contas.'
      : apiErrorMessage(
          error,
          fallback: 'Não foi possível criar a conta. Tente novamente.',
        );
}
