import 'atendimento_model.dart';
import 'decisao_ficha_model.dart';

/// Informações complementares da ficha em revisão. Cada lista é null quando
/// não pôde ser carregada (a ficha continua legível).
class FichaDetalhesModel {
  const FichaDetalhesModel({this.decisoes, this.historico, this.sinaisVitais});

  final List<DecisaoRegistradaModel>? decisoes;
  final List<HistoricoFichaModel>? historico;
  final List<SinaisVitaisModel>? sinaisVitais;
}
