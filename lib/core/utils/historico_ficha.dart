import '../../models/decisao_ficha_model.dart';

/// Item do histórico: mudança de status e, se houver, a observação do professor.
typedef ItemHistorico = ({
  String titulo,
  String? autor,
  DateTime? data,
  String? observacao,
});

/// Junta cada decisão à sua mudança de status, da mais nova para a mais antiga.
/// Sem o histórico, sobram só as decisões.
List<ItemHistorico> montarHistorico(
  List<HistoricoFichaModel> historico,
  List<DecisaoRegistradaModel> decisoes,
) {
  // A primeira correção do histórico é a primeira correção das decisões etc.
  final restantes = [...decisoes];
  final itens = <ItemHistorico>[
    for (final mudanca in historico)
      () {
        final i = restantes.indexWhere((d) => d.decisao == mudanca.statusNovo);
        final decisao = i < 0 ? null : restantes.removeAt(i);
        return (
          titulo: statusFichaLabel(mudanca.statusNovo),
          autor: mudanca.usuarioNome,
          data: mudanca.criadoEm,
          observacao: decisao?.observacao,
        );
      }(),
  ];
  for (final decisao in restantes) {
    itens.add((
      titulo: statusFichaLabel(decisao.decisao),
      autor: decisao.professorNome,
      data: decisao.criadoEm,
      observacao: decisao.observacao,
    ));
  }
  return itens.reversed.toList();
}

/// Título do aviso com a observação do professor.
String tituloObservacao(DecisaoRegistradaModel? decisao) =>
    decisao?.professorNome == null
    ? 'Observação do professor'
    : 'Observação de ${decisao!.professorNome}';
