import '../../models/decisao_ficha_model.dart';

/// Passo do histórico: o que aconteceu e, se houver, a observação do professor.
typedef ItemHistorico = ({
  String titulo,
  String? autor,
  DateTime? data,
  String? observacao,
});

/// A decisão e a mudança de status são gravadas juntas; a folga cobre só o
/// arredondamento da hora.
const _folga = Duration(minutes: 1);

/// Junta cada decisão à sua mudança de status, da mais antiga para a mais nova.
/// Decisão sem mudança correspondente vira um passo próprio, na sua data.
List<ItemHistorico> montarHistorico(
  List<HistoricoFichaModel> historico,
  List<DecisaoRegistradaModel> decisoes,
) {
  final restantes = [...decisoes];
  final passos =
      <({HistoricoFichaModel mudanca, DecisaoRegistradaModel? decisao})>[
        for (final mudanca in historico)
          (mudanca: mudanca, decisao: _retirarDecisao(mudanca, restantes)),
        for (final decisao in restantes)
          (
            mudanca: HistoricoFichaModel(
              statusNovo: decisao.decisao,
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
  var houveCorrecao = false;
  for (final (_, _, passo) in ordem) {
    final mudanca = passo.mudanca;
    itens.add((
      titulo: _titulo(mudanca, houveCorrecao: houveCorrecao),
      autor: mudanca.usuarioNome,
      data: mudanca.criadoEm,
      observacao: passo.decisao?.observacao,
    ));
    houveCorrecao |= mudanca.statusNovo == 'CORRECAO_SOLICITADA';
  }
  return itens;
}

/// Retira de [restantes] a decisão desta mudança: mesmo status, mesmo
/// professor e o horário mais próximo, dentro da folga.
DecisaoRegistradaModel? _retirarDecisao(
  HistoricoFichaModel mudanca,
  List<DecisaoRegistradaModel> restantes,
) {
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

String _titulo(HistoricoFichaModel mudanca, {required bool houveCorrecao}) {
  final anterior = mudanca.statusAnterior;
  final reenvio = anterior == null
      ? houveCorrecao
      : anterior == 'CORRECAO_SOLICITADA';
  return switch (mudanca.statusNovo) {
    'RASCUNHO' => 'Ficha criada',
    'AGUARDANDO_APROVACAO' =>
      reenvio ? 'Reenviada após correção' : 'Enviada para aprovação',
    'APROVADA' => 'Ficha aprovada',
    final status => statusFichaLabel(status),
  };
}

/// Título do aviso com a observação do professor.
String tituloObservacao(DecisaoRegistradaModel? decisao) =>
    decisao?.professorNome == null
    ? 'Observação do professor'
    : 'Observação de ${decisao!.professorNome}';
