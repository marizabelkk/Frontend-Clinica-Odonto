import '../core/utils/api_date.dart';

/// Nome exibido para cada status de ficha devolvido pela API.
String statusFichaLabel(String? status) => switch (status) {
  'RASCUNHO' => 'Rascunho',
  'AGUARDANDO_APROVACAO' => 'Aguardando aprovação',
  'CORRECAO_SOLICITADA' => 'Correção solicitada',
  'APROVADA' => 'Aprovada',
  'ANULADA' => 'Anulada',
  null || '' => 'Sem ficha',
  _ => 'Status não reconhecido',
};

/// Ex.: "Ana Souza (Coordenação)". Professor e aluno ficam só com o nome.
/// O nome de quem decidiu, com o perfil quando não é professor.
String? _comPerfil(Object? nome, Object? perfil) => nome is! String
    ? null
    : switch (perfil) {
        'ADMIN' => '$nome (Coordenação)',
        'RESPONSAVEL_TECNICA' ||
        'RESPONSAVEL_TECNICO' => '$nome (Responsável Técnica)',
        _ => nome,
      };

/// Ficha anulada pela Coordenação: motivo, quem anulou, quando e em que
/// status ela estava. Cada campo pode faltar; o aviso diz o que souber.
class AnulacaoModel {
  const AnulacaoModel({
    this.motivo,
    this.anuladaPor,
    this.anuladaPorId,
    this.anuladaEm,
    this.statusAnterior,
  });

  final String? motivo;
  final String? anuladaPor;
  final int? anuladaPorId;
  final DateTime? anuladaEm;
  final String? statusAnterior;

  /// O bloco `anulacao` da ficha. Null se não vier.
  static AnulacaoModel? tentar(Object? json) {
    if (json is! Map) return null;
    final motivo = json['motivo'];
    return AnulacaoModel(
      motivo: motivo is String && motivo.trim().isNotEmpty
          ? motivo.trim()
          : null,
      anuladaPor: _comPerfil(json['anulada_por'], json['anulada_perfil']),
      anuladaPorId: json['anulada_por_id'] is int
          ? json['anulada_por_id'] as int
          : null,
      anuladaEm: parseApiDate(json['anulada_em']),
      statusAnterior: json['status_anterior'] is String
          ? json['status_anterior'] as String
          : null,
    );
  }
}

/// Ficha reaberta depois de aprovada: quem aprovou primeiro, quem reabriu por
/// último e, se já houve, o reenvio do aluno.
class ReaberturaModel {
  const ReaberturaModel({
    required this.atual,
    this.aprovadaPor,
    this.aprovadaEm,
    this.reabertaPor,
    this.reabertaEm,
    this.reenviadaPor,
    this.reenviadaEm,
  });

  /// A ficha está em correção por causa desta reabertura.
  final bool atual;
  final String? aprovadaPor, reabertaPor, reenviadaPor;
  final DateTime? aprovadaEm, reabertaEm, reenviadaEm;

  /// Null quando a ficha nunca foi reaberta.
  static ReaberturaModel? tentar(Object? json) => json is Map
      ? ReaberturaModel(
          atual: json['atual'] == true,
          aprovadaPor: json['aprovada_por'] as String?,
          aprovadaEm: parseApiDate(json['aprovada_em']),
          reabertaPor: _comPerfil(
            json['reaberta_por'],
            json['reaberta_perfil'],
          ),
          reabertaEm: parseApiDate(json['reaberta_em']),
          reenviadaPor: json['reenviada_por'] as String?,
          reenviadaEm: parseApiDate(json['reenviada_em']),
        )
      : null;
}

/// Decisão de um professor: em `GET fichas/{id}/aprovacoes` ou, sem a
/// observação, no campo `ultima_decisao` da ficha e do atendimento.
class DecisaoRegistradaModel {
  const DecisaoRegistradaModel({
    required this.decisao,
    this.reabertura = false,
    this.professorId,
    this.professorNome,
    this.observacao,
    this.criadoEm,
  });

  final String decisao;

  /// Correção pedida depois de aprovada.
  final bool reabertura;
  final int? professorId;
  final String? professorNome;
  final String? observacao;
  final DateTime? criadoEm;

  factory DecisaoRegistradaModel.fromJson(Map<String, dynamic> json) =>
      DecisaoRegistradaModel(
        decisao: json['decisao'] as String,
        reabertura: json['reabertura'] == true,
        professorId: json['professor_id'] as int?,
        professorNome: _comPerfil(
          json['professor_nome'],
          json['professor_perfil'],
        ),
        observacao: json['observacao'] as String?,
        criadoEm: parseApiDate(json['criado_em']),
      );

  /// Null quando a ficha ainda não tem decisão.
  static DecisaoRegistradaModel? tentar(Object? json) => json is Map
      ? DecisaoRegistradaModel.fromJson(Map<String, dynamic>.from(json))
      : null;

  /// A última decisão de uma ficha ou atendimento da API.
  static DecisaoRegistradaModel? daFicha(Map<String, dynamic> json) {
    final decisao = tentar(json['ultima_decisao']);
    final reabertura = ReaberturaModel.tentar(json['reabertura']);
    if (decisao == null || reabertura?.atual != true) return decisao;
    return DecisaoRegistradaModel(
      decisao: decisao.decisao,
      reabertura: true,
      professorNome: reabertura!.reabertaPor,
      criadoEm: decisao.criadoEm,
    );
  }

  String get titulo =>
      reabertura ? 'Reaberta para correção' : statusFichaLabel(decisao);

  /// Abaixo do chip de status, que já diz a decisão. Ex.: "Por Ana Souza".
  String? get porQuem => professorNome == null
      ? null
      : '${reabertura ? 'Reaberta por' : 'Por'} $professorNome';

  /// Ex.: "Aprovada por Ana Souza".
  String get resumo {
    if (professorNome == null) return titulo;
    final acao = reabertura ? 'Reaberta' : titulo;
    return '$acao por $professorNome';
  }
}

/// Mudança de status da ficha (`GET fichas/{id}/historico`).
class HistoricoFichaModel {
  const HistoricoFichaModel({
    required this.statusNovo,
    this.statusAnterior,
    this.evento,
    this.usuarioId,
    this.usuarioNome,
    this.criadoEm,
    this.observacao,
  });

  final String statusNovo;

  /// Texto gravado com o passo, como o motivo da anulação.
  final String? observacao;
  final String? statusAnterior;

  /// O que aconteceu, dito pela API (ex.: `REABERTA`).
  final String? evento;
  final int? usuarioId;
  final String? usuarioNome;
  final DateTime? criadoEm;

  factory HistoricoFichaModel.fromJson(Map<String, dynamic> json) =>
      HistoricoFichaModel(
        statusNovo: json['status_novo'] as String,
        statusAnterior: json['status_anterior'] as String?,
        evento: json['evento'] as String?,
        usuarioId: json['usuario_id'] as int?,
        usuarioNome: _comPerfil(json['usuario_nome'], json['usuario_perfil']),
        criadoEm: parseApiDate(json['criado_em']),
        observacao: switch (json['observacao'] ?? json['motivo']) {
          final String texto when texto.trim().isNotEmpty => texto.trim(),
          _ => null,
        },
      );
}
