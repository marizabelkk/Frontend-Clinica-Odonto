import '../core/utils/api_date.dart';

/// Faces do dente aceitas pela API (`FaceDente`).
enum FaceDente {
  vestibular('VESTIBULAR', 'Vestibular'),
  lingual('LINGUAL', 'Lingual'),
  palatina('PALATINA', 'Palatina'),
  mesial('MESIAL', 'Mesial'),
  distal('DISTAL', 'Distal'),
  oclusal('OCLUSAL', 'Oclusal'),
  incisal('INCISAL', 'Incisal'),
  denteInteiro('DENTE_INTEIRO', 'Dente inteiro');

  const FaceDente(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static FaceDente fromApi(String value) => FaceDente.values.firstWhere(
    (face) => face.apiValue == value,
    orElse: () => throw FormatException('Face de dente desconhecida: $value'),
  );
}

/// Condição do catálogo (`GET condicoes-odontologicas`).
class CondicaoOdontologicaModel {
  const CondicaoOdontologicaModel({
    required this.id,
    required this.codigo,
    required this.nome,
    this.ativo = true,
  });

  final int id;
  final String codigo;
  final String nome;

  /// O servidor recusa marcações novas com uma condição inativa.
  final bool ativo;

  factory CondicaoOdontologicaModel.fromJson(Map<String, dynamic> json) =>
      CondicaoOdontologicaModel(
        id: json['id'] as int,
        codigo: json['codigo'] as String,
        nome: json['nome'] as String,
        ativo: json['ativo'] as bool? ?? true,
      );
}

/// Situação do atendimento em que a marca foi feita.
enum SituacaoMarca {
  rascunho('RASCUNHO', 'Rascunho'),
  emRevisao('EM_REVISAO', 'Ainda em revisão'),
  aprovada('APROVADA', 'Já aprovada');

  const SituacaoMarca(this.apiValue, this.label);

  final String apiValue;
  final String label;

  /// Null quando a API não informa.
  static SituacaoMarca? tentar(Object? value) {
    for (final situacao in values) {
      if (situacao.apiValue == value) return situacao;
    }
    return null;
  }
}

/// O que o registro representa. Sem o campo na API, é uma marca comum.
enum TipoRegistro {
  /// Condição no dente.
  marca('MARCA'),

  /// Pedido de remover uma condição já aprovada ([substituiId]).
  remocao('REMOCAO');

  const TipoRegistro(this.apiValue);

  final String apiValue;

  static TipoRegistro tentar(Object? value) =>
      value == remocao.apiValue ? remocao : marca;
}

/// Uma condição registrada em um dente/face durante um atendimento.
class OdontogramaRegistroModel {
  const OdontogramaRegistroModel({
    required this.id,
    required this.atendimentoId,
    required this.numeroDente,
    required this.face,
    required this.condicaoId,
    this.observacao,
    this.registradoEm,
    this.situacao,
    this.tipo = TipoRegistro.marca,
    this.substituiId,
    this.motivo,
  });

  /// Marca de um atendimento anterior, já aprovada, que este registro altera
  /// (tipo marca) ou remove (tipo remoção). Null numa marca nova.
  final int? substituiId;

  final TipoRegistro tipo;

  /// Por que a condição aprovada muda. Só com [substituiId].
  final String? motivo;

  /// Altera ou remove uma condição já aprovada.
  bool get mudaAprovada => substituiId != null;

  EstadoMarca get estado => EstadoMarca(
    numeroDente: numeroDente,
    face: face,
    condicaoId: condicaoId,
    observacao: observacao,
  );

  final int id;
  final int atendimentoId;
  final int numeroDente;
  final FaceDente face;
  final int condicaoId;
  final String? observacao;
  final DateTime? registradoEm;
  final SituacaoMarca? situacao;

  factory OdontogramaRegistroModel.fromJson(Map<String, dynamic> json) =>
      OdontogramaRegistroModel(
        id: json['id'] as int,
        atendimentoId: json['atendimento_id'] as int,
        numeroDente: json['numero_dente'] as int,
        face: FaceDente.fromApi(json['face'] as String),
        condicaoId: json['condicao_id'] as int,
        observacao: json['observacao'] as String?,
        registradoEm: parseApiDate(json['registrado_em']),
        situacao: SituacaoMarca.tentar(json['situacao']),
        tipo: TipoRegistro.tentar(json['tipo']),
        substituiId: json['substitui_id'] is int
            ? json['substitui_id'] as int
            : null,
        motivo: switch (json['motivo']) {
          final String texto when texto.trim().isNotEmpty => texto.trim(),
          _ => null,
        },
      );
}

/// Como a marca estava num momento: antes ou depois de uma mudança.
class EstadoMarca {
  const EstadoMarca({
    required this.numeroDente,
    required this.face,
    required this.condicaoId,
    this.observacao,
  });

  final int numeroDente;
  final FaceDente face;
  final int condicaoId;
  final String? observacao;

  /// Null se faltar algum dado ou a face for desconhecida.
  static EstadoMarca? tentar(Object? json) {
    if (json is! Map) return null;
    final dente = json['numero_dente'], condicao = json['condicao_id'];
    if (dente is! int || condicao is! int) return null;
    final face = FaceDente.values
        .where((f) => f.apiValue == json['face'])
        .firstOrNull;
    if (face == null) return null;
    final observacao = json['observacao'];
    return EstadoMarca(
      numeroDente: dente,
      face: face,
      condicaoId: condicao,
      observacao: observacao is String && observacao.trim().isNotEmpty
          ? observacao.trim()
          : null,
    );
  }
}

/// O que aconteceu com uma marca.
enum AcaoOdontograma {
  criada('CRIADA', 'Marca criada'),
  editada('EDITADA', 'Marca editada'),
  excluida('EXCLUIDA', 'Marca apagada'),

  /// Ação que o app ainda não conhece.
  desconhecida('', 'Alteração');

  const AcaoOdontograma(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static AcaoOdontograma tentar(Object? value) => values.firstWhere(
    (acao) => acao != desconhecida && acao.apiValue == value,
    orElse: () => desconhecida,
  );
}

/// Uma versão de uma marca (`GET prontuarios/{id}/odontograma/historico`).
class EventoOdontogramaModel {
  const EventoOdontogramaModel({
    required this.registroId,
    required this.atendimentoId,
    required this.acao,
    this.antes,
    this.depois,
    this.autor,
    this.em,
  });

  final int registroId;
  final int atendimentoId;
  final AcaoOdontograma acao;

  /// Null na criação.
  final EstadoMarca? antes;

  /// Null quando a marca foi apagada.
  final EstadoMarca? depois;
  final String? autor;
  final DateTime? em;

  /// O dente da marca, antes ou depois.
  int? get numeroDente => (depois ?? antes)?.numeroDente;

  /// Null se o item não tiver o mínimo para ser mostrado.
  static EventoOdontogramaModel? tentar(Object? json) {
    if (json is! Map) return null;
    final registro = json['registro_id'], atendimento = json['atendimento_id'];
    if (registro is! int || atendimento is! int) return null;
    final antes = EstadoMarca.tentar(json['antes']);
    final depois = EstadoMarca.tentar(json['depois']);
    if (antes == null && depois == null) return null;
    return EventoOdontogramaModel(
      registroId: registro,
      atendimentoId: atendimento,
      acao: AcaoOdontograma.tentar(json['acao']),
      antes: antes,
      depois: depois,
      autor: json['usuario_nome'] is String
          ? json['usuario_nome'] as String
          : null,
      em: parseApiDate(json['criado_em']),
    );
  }
}

/// Dados enviados ao criar/editar um registro.
class OdontogramaRegistroInput {
  const OdontogramaRegistroInput({
    required this.numeroDente,
    required this.face,
    required this.condicaoId,
    this.observacao,
  });

  final int numeroDente;
  final FaceDente face;
  final int condicaoId;
  final String? observacao;

  Map<String, dynamic> toJson() => {
    'numero_dente': numeroDente,
    'face': face.apiValue,
    'condicao_id': condicaoId,
    'observacao': observacao ?? '',
  };
}
