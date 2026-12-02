import 'package:flutter/material.dart';

import '../pacientes/buscar_paciente_view.dart';
import 'lista_professor_view.dart';
import 'pendencias_professor/pendencias_professor_view.dart';

/// Destino de cada item do menu lateral do professor. A tela inicial é sempre a
/// primeira rota; as demais são abertas sobre ela, sem empilhar umas nas outras.
Future<void> navegarMenuProfessor(BuildContext context, String item) async {
  final navigator = Navigator.of(context);
  Future<void> abrir(Widget tela) =>
      navigator.push<void>(MaterialPageRoute<void>(builder: (_) => tela));

  if (item == 'Pacientes' || item == 'Prontuários') {
    return abrir(const BuscarPacienteView());
  }
  navigator.popUntil((route) => route.isFirst);
  final tela = switch (item) {
    'Pendências' => const PendenciasProfessorView(),
    'Aprovadas' => const ListaProfessorView(secao: SecaoProfessor.aprovadas),
    'Devolvidas' => const ListaProfessorView(secao: SecaoProfessor.devolvidas),
    'Atendimentos' => const ListaProfessorView(
      secao: SecaoProfessor.atendimentos,
    ),
    _ => null, // Início
  };
  if (tela != null) await abrir(tela);
}
