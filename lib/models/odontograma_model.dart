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
  });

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
      );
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
