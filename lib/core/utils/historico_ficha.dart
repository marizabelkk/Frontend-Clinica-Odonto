import '../../models/decisao_ficha_model.dart';

/// Passo do histórico: o que aconteceu e, se houver, a observação do professor.
typedef ItemHistorico = ({
  String titulo,
  String? autor,
  DateTime? data,
  String? observacao,

  /// Passo feito pelo aluno responsável, hoje com a conta inativa.
  bool autorInativo,
});

/// A decisão e a mudança de status são gravadas juntas; a folga cobre só o
/// arredondamento da hora.
const _folga = Duration(minutes: 1);

/// Junta cada decisão à sua mudança de status, da mais antiga para a mais nova.
/// Decisão sem mudança correspondente vira um passo próprio, na sua data.
///
/// [alunoInativoId]: o aluno responsável, quando a conta dele está inativa.
/// Os passos dele ganham a etiqueta, sem perder o nome de quem fez.
List<ItemHistorico> montarHistorico(
  List<HistoricoFichaModel> historico,
  List<DecisaoRegistradaModel> decisoes, {
  int? alunoInativoId,
}) {
  final restantes = [...decisoes];
  final passos =
      <({HistoricoFichaModel mudanca, DecisaoRegistradaModel? decisao})>[
        for (final mudanca in historico)
          (mudanca: mudanca, decisao: _retirarDecisao(mudanca, restantes)),
        for (final decisao in restantes)
          (
            mudanca: HistoricoFichaModel(
              statusNovo: decisao.decisao,
              evento: decisao.reabertura ? 'REABERTA' : null,
              usuarioNome: decisao.professorNome,
              criadoEm: decisao.criadoEm,
            ),
            decisao: decisao,
          ),
      ];

  // Sem data, fica junto do passo anterior. O índice mantém a ordem do
  // servidor nos empates, porque `sort` sozinho não garante isso.
  var ultima = DateTime.fromMillisecondsSinceEpoch(0);
  final ordem = [
    for (final (i, passo) in passos.indexed)
      (i, ultima = passo.mudanca.criadoEm ?? ultima, passo),
  ];
  ordem.sort((a, b) {
    final porData = a.$2.compareTo(b.$2);
    return porData != 0 ? porData : a.$1.compareTo(b.$1);
  });

  final itens = <ItemHistorico>[];
  var houveCorrecao = false, houveReabertura = false;
  for (final (_, _, passo) in ordem) {
    final mudanca = passo.mudanca;
    itens.add((
      titulo: _titulo(
        mudanca,
        houveCorrecao: houveCorrecao,
        houveReabertura: houveReabertura,
      ),
      autor: mudanca.usuarioNome,
      data: mudanca.criadoEm,
      observacao: passo.decisao?.observacao ?? mudanca.observacao,
      autorInativo:
          alunoInativoId != null && mudanca.usuarioId == alunoInativoId,
    ));
    houveCorrecao |= mudanca.statusNovo == 'CORRECAO_SOLICITADA';
    houveReabertura |= _reaberta(mudanca);
  }
  return itens;
}

/// Retira de [restantes] a decisão desta mudança: mesmo status, mesmo
/// professor e o horário mais próximo, dentro da folga.
DecisaoRegistradaModel? _retirarDecisao(
  HistoricoFichaModel mudanca,
  List<DecisaoRegistradaModel> restantes,
) {
  // Cancelar o envio volta a "correção", mas não é decisão de professor;
  // transferir a correção também não.
  if (const {
    'ENVIO_CANCELADO',
    'CORRECAO_TRANSFERIDA',
    'CORRECAO_REASSUMIDA',
  }.contains(mudanca.evento)) {
    return null;
  }
  DecisaoRegistradaModel? melhor;
  Duration? menor;
  for (final decisao in restantes) {
    if (decisao.decisao != mudanca.statusNovo) continue;
    if (!_mesmoAutor(mudanca, decisao)) continue;
    final quando = mudanca.criadoEm, decidida = decisao.criadoEm;
    final distancia = quando == null || decidida == null
        ? _folga
        : quando.difference(decidida).abs();
    if (distancia > _folga) continue;
    if (menor == null || distancia < menor) {
      melhor = decisao;
      menor = distancia;
    }
  }
  if (melhor != null) restantes.remove(melhor);
  return melhor;
}

/// Dado que falta não separa.
bool _mesmoAutor(HistoricoFichaModel mudanca, DecisaoRegistradaModel decisao) {
  if (mudanca.usuarioId != null && decisao.professorId != null) {
    return mudanca.usuarioId == decisao.professorId;
  }
  return mudanca.usuarioNome == null ||
      decisao.professorNome == null ||
      mudanca.usuarioNome == decisao.professorNome;
}

bool _reaberta(HistoricoFichaModel mudanca) =>
    mudanca.evento == 'REABERTA' ||
    (mudanca.statusAnterior == 'APROVADA' &&
        mudanca.statusNovo == 'CORRECAO_SOLICITADA');

String _titulo(
  HistoricoFichaModel mudanca, {
  required bool houveCorrecao,
  required bool houveReabertura,
}) {
  if (_reaberta(mudanca)) return 'Reaberta para correção';
  if (mudanca.evento == 'ENVIO_CANCELADO') return 'Envio cancelado';
  // A correção passou para outro aluno (ex.: o autor ficou inativo).
  if (mudanca.evento == 'CORRECAO_TRANSFERIDA') return 'Correção transferida';
  if (mudanca.evento == 'CORRECAO_REASSUMIDA') return 'Correção reassumida';
  if (mudanca.statusNovo == 'ANULADA') return 'Ficha anulada';
  final anterior = mudanca.statusAnterior;
  final reenvio = anterior == null
      ? houveCorrecao
      : anterior == 'CORRECAO_SOLICITADA';
  return switch (mudanca.statusNovo) {
    'RASCUNHO' => 'Ficha criada',
    'AGUARDANDO_APROVACAO' =>
      reenvio ? 'Reenviada após correção' : 'Enviada para aprovação',
    'APROVADA' =>
      houveReabertura ? 'Ficha aprovada novamente' : 'Ficha aprovada',
    final status => statusFichaLabel(status),
  };
}

/// Título do aviso com a observação do professor.
String tituloObservacao(DecisaoRegistradaModel? decisao) {
  final nome = decisao?.professorNome;
  if (decisao?.reabertura == true) {
    return nome == null
        ? 'Ficha reaberta para correção'
        : 'Ficha reaberta por $nome';
  }
  return nome == null ? 'Observação do professor' : 'Observação de $nome';
}
