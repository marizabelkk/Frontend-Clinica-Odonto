import '../core/utils/api_date.dart';
import 'atendimento_model.dart';

/// Nome exibido para cada status de ficha devolvido pela API.
String statusFichaLabel(String? status) => switch (status) {
  'RASCUNHO' => 'Rascunho',
  'AGUARDANDO_APROVACAO' => 'Aguardando aprovação',
  'CORRECAO_SOLICITADA' => 'Correção solicitada',
  'APROVADA' => 'Aprovada',
  null || '' => 'Sem ficha',
  _ => status,
};

/// Decisão registrada por um professor (`GET fichas/{id}/aprovacoes`).
class DecisaoRegistradaModel {
  const DecisaoRegistradaModel({
    required this.decisao,
    this.professorNome,
    this.observacao,
    this.criadoEm,
  });

  final String decisao;
  final String? professorNome;
  final String? observacao;
  final DateTime? criadoEm;

  factory DecisaoRegistradaModel.fromJson(Map<String, dynamic> json) =>
      DecisaoRegistradaModel(
        decisao: json['decisao'] as String,
        professorNome: json['professor_nome'] as String?,
        observacao: json['observacao'] as String?,
        criadoEm: parseApiDate(json['criado_em']),
      );
}

/// Mudança de status da ficha (`GET fichas/{id}/historico`).
class HistoricoFichaModel {
  const HistoricoFichaModel({
    required this.statusNovo,
    this.usuarioNome,
    this.criadoEm,
  });

  final String statusNovo;
  final String? usuarioNome;
  final DateTime? criadoEm;

  factory HistoricoFichaModel.fromJson(Map<String, dynamic> json) =>
      HistoricoFichaModel(
        statusNovo: json['status_novo'] as String,
        usuarioNome: json['usuario_nome'] as String?,
        criadoEm: parseApiDate(json['criado_em']),
      );
}

/// Informações complementares da ficha em revisão. Cada lista é null quando
/// não pôde ser carregada (a ficha continua legível).
class FichaDetalhesModel {
  const FichaDetalhesModel({this.decisoes, this.historico, this.sinaisVitais});

  final List<DecisaoRegistradaModel>? decisoes;
  final List<HistoricoFichaModel>? historico;
  final List<SinaisVitaisModel>? sinaisVitais;
}
