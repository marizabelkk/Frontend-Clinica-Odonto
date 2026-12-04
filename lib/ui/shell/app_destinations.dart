import 'package:flutter/material.dart';

import '../../models/usuario_model.dart';

/// Itens de navegação, na ordem e com os rótulos da seção 4.3.
enum AppDestination {
  inicio('Início', Icons.home_outlined, Icons.home),
  revisoes('Revisões', Icons.fact_check_outlined, Icons.fact_check),
  pacientes('Pacientes', Icons.group_outlined, Icons.group),
  atendimentos('Atendimentos', Icons.assignment_outlined, Icons.assignment),
  painel('Painel', Icons.insert_chart_outlined, Icons.insert_chart),
  fichas('Fichas', Icons.description_outlined, Icons.description),
  equipe('Equipe', Icons.badge_outlined, Icons.badge),
  perfil('Perfil', Icons.person_outline, Icons.person);

  const AppDestination(this.label, this.icon, this.activeIcon);

  final String label;
  final IconData icon, activeIcon;
}

List<AppDestination> navFor(PerfilUsuario perfil) => switch (perfil) {
  PerfilUsuario.aluno => const [
    AppDestination.inicio,
    AppDestination.pacientes,
    AppDestination.atendimentos,
    AppDestination.perfil,
  ],
  PerfilUsuario.professor => const [
    AppDestination.inicio,
    AppDestination.revisoes,
    AppDestination.pacientes,
    AppDestination.perfil,
  ],
  PerfilUsuario.recepcao => const [
    AppDestination.inicio,
    AppDestination.pacientes,
    AppDestination.perfil,
  ],
  PerfilUsuario.admin => const [
    AppDestination.inicio,
    AppDestination.painel,
    AppDestination.fichas,
    AppDestination.perfil,
  ],
  PerfilUsuario.responsavelTecnica => const [
    AppDestination.inicio,
    AppDestination.revisoes,
    AppDestination.pacientes,
    AppDestination.equipe,
    AppDestination.perfil,
  ],
  PerfilUsuario.desconhecido => const [],
};
