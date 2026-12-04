import 'package:flutter/material.dart';

import '../../../core/utils/aluno_inativo.dart';
import '../../../ui/components/components.dart';

/// Aviso de que o aluno responsável pela ficha está com a conta inativa.
class AvisoAlunoInativo extends StatelessWidget {
  const AvisoAlunoInativo._(this.mensagem, {super.key});

  final String mensagem;

  /// Null quando não há o que avisar: aluno ativo, situação não informada
  /// pela API ou status em que a conta do aluno não faz diferença.
  static AvisoAlunoInativo? para({
    required bool? ativo,
    required String status,
    String nome = 'O aluno responsável',
    Key? key,
  }) {
    if (ativo != false) return null;
    final mensagem = avisoAlunoInativo(status, nome);
    return mensagem == null ? null : AvisoAlunoInativo._(mensagem, key: key);
  }

  @override
  Widget build(BuildContext context) =>
      AppNotice(title: rotuloAlunoInativo, message: mensagem);
}
