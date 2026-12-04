/// Aluno com a conta inativa (ex.: matrícula cancelada).
///
/// A API informa `ativo` dentro de `aluno` (ou `aluno_responsavel`) na ficha
/// e `aluno_ativo` no atendimento. Null quando ela não informa: nesse caso o
/// app não mostra aviso nem etiqueta.
bool? alunoAtivoDe(Map<dynamic, dynamic> json) {
  for (final chave in ['aluno', 'aluno_responsavel']) {
    final aluno = json[chave];
    if (aluno is Map && aluno['ativo'] is bool) return aluno['ativo'] as bool;
  }
  final ativo = json['aluno_ativo'];
  return ativo is bool ? ativo : null;
}

/// Etiqueta mostrada ao lado do nome e no histórico.
const rotuloAlunoInativo = 'Aluno inativo';

/// Ex.: "Ana Souza (inativo)". Sem a informação, só o nome.
String nomeAlunoComSituacao(String nome, bool? ativo) =>
    ativo == false ? '$nome (inativo)' : nome;

/// O que acontece com a ficha, pelo status, quando o aluno está inativo.
/// Null quando não há nada a avisar.
String? avisoAlunoInativo(String status, String nome) => switch (status) {
  'APROVADA' =>
    '$nome está com a conta inativa e não consegue corrigir a ficha. Se ela '
        'for reaberta, fica parada em correção até a Coordenação reativar a '
        'conta. Quem fez e quem aprovou continuam registrados no histórico.',
  'AGUARDANDO_APROVACAO' =>
    '$nome está com a conta inativa. Se você solicitar correção, a ficha fica '
        'parada até a Coordenação reativar a conta. A aprovação continua '
        'possível.',
  'CORRECAO_SOLICITADA' =>
    'A correção está parada: $nome está com a conta inativa e não consegue '
        'corrigir a ficha. A Coordenação pode reativar a conta.',
  _ => null,
};
