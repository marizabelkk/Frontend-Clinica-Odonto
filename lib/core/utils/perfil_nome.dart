import '../../models/usuario_model.dart';

String nomePerfil(PerfilUsuario perfil) => switch (perfil) {
  PerfilUsuario.aluno => 'Aluno',
  PerfilUsuario.professor => 'Professor',
  PerfilUsuario.recepcao => 'Recepção',
  PerfilUsuario.admin => 'Coordenação',
  PerfilUsuario.responsavelTecnica => 'Responsável Técnica',
  PerfilUsuario.desconhecido => 'Não informado',
};
