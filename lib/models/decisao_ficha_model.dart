import '../core/utils/api_date.dart';

/// Nome exibido para cada status de ficha devolvido pela API.
String statusFichaLabel(String? status) => switch (status) {
  'RASCUNHO' => 'Rascunho',
  'AGUARDANDO_APROVACAO' => 'Aguardando aprovação',
  'CORRECAO_SOLICITADA' => 'Correção solicitada',
  'APROVADA' => 'Aprovada',
  null || '' => 'Sem ficha',
  _ => status,
};

/// Decisão de um professor: em `GET fichas/{id}/aprovacoes` ou, sem a
/// observação, no campo `ultima_decisao` da ficha e do atendimento.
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

  /// Null quando a ficha ainda não tem decisão.
  static DecisaoRegistradaModel? tentar(Object? json) => json is Map
      ? DecisaoRegistradaModel.fromJson(Map<String, dynamic>.from(json))
      : null;

  /// Abaixo do chip de status, que já diz a decisão. Ex.: "Por Ana Souza".
  String? get porQuem => professorNome == null ? null : 'Por $professorNome';

  /// Ex.: "Aprovada por Ana Souza".
  String get resumo {
    final status = statusFichaLabel(decisao);
    return professorNome == null ? status : '$status por $professorNome';
  }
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
