enum PerfilUsuario {
  aluno('ALUNO'),
  professor('PROFESSOR'),
  recepcao('RECEPCAO'),
  admin('ADMIN'),
  responsavelTecnica('RESPONSAVEL_TECNICA'),
  desconhecido('');

  const PerfilUsuario(this.apiValue);

  final String apiValue;

  static PerfilUsuario fromApi(String value) => switch (value) {
    'ALUNO' => aluno,
    'PROFESSOR' => professor,
    'RECEPCAO' => recepcao,
    'ADMIN' => admin,
    // A grafia no masculino também é aceita, caso a API a use.
    'RESPONSAVEL_TECNICA' || 'RESPONSAVEL_TECNICO' => responsavelTecnica,
    _ => desconhecido,
  };
}

/// O que cada perfil pode fazer no app. A API é quem bloqueia de fato:
/// aqui só se escolhe o que mostrar.
extension PermissoesPerfil on PerfilUsuario {
  /// Revisa, aprova e pede correção de fichas, como o professor.
  bool get revisaFichas =>
      this == PerfilUsuario.professor ||
      this == PerfilUsuario.responsavelTecnica;

  /// Cadastra e edita os dados cadastrais do paciente.
  bool get editaCadastroPaciente =>
      this == PerfilUsuario.aluno ||
      this == PerfilUsuario.recepcao ||
      this == PerfilUsuario.admin ||
      this == PerfilUsuario.responsavelTecnica;

  /// Exclui o cadastro do paciente (só sem atendimentos; a API confere).
  bool get excluiPaciente => this == PerfilUsuario.responsavelTecnica;

  /// Anexa documentos, exames e o termo de consentimento ao prontuário.
  /// A Recepção não acessa dados clínicos.
  bool get anexaDocumentos =>
      this == PerfilUsuario.aluno ||
      this == PerfilUsuario.professor ||
      this == PerfilUsuario.admin ||
      this == PerfilUsuario.responsavelTecnica;

  /// Remove documentos enviados por outras pessoas (os próprios, qualquer
  /// perfil que anexa pode remover).
  bool get removeDocumentosDeOutros =>
      this == PerfilUsuario.admin || this == PerfilUsuario.responsavelTecnica;

  /// Consulta os alunos ativos e cria contas da Recepção.
  bool get gerenciaEquipe => this == PerfilUsuario.responsavelTecnica;
}

class UsuarioModel {
  const UsuarioModel({
    required this.id,
    required this.nome,
    required this.email,
    required this.perfil,
    this.matricula,
    this.ativo = true,
  });

  final int id;
  final String nome;
  final String email;
  final String? matricula;
  final PerfilUsuario perfil;
  final bool ativo;

  UsuarioModel copyWith({bool? ativo}) => UsuarioModel(
    id: id,
    nome: nome,
    email: email,
    matricula: matricula,
    perfil: perfil,
    ativo: ativo ?? this.ativo,
  );

  factory UsuarioModel.fromJson(Map<String, dynamic> json) => UsuarioModel(
    id: json['id'] as int,
    nome: json['nome'] as String,
    email: json['email'] as String,
    matricula: json['matricula'] as String?,
    perfil: PerfilUsuario.fromApi(json['perfil'] as String? ?? ''),
    ativo: json['ativo'] as bool? ?? true,
  );
}
