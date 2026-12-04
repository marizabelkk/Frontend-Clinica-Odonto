import '../core/utils/aluno_inativo.dart';
import 'decisao_ficha_model.dart';

enum StatusFicha {
  rascunho('RASCUNHO'),
  aguardandoAprovacao('AGUARDANDO_APROVACAO'),
  correcaoSolicitada('CORRECAO_SOLICITADA'),
  aprovada('APROVADA'),

  /// Invalidada pela Coordenação, com motivo. Fica só para leitura.
  anulada('ANULADA'),

  /// Status que este app ainda não conhece (ex.: um novo status da API).
  /// A ficha fica só para leitura, sem travar a tela.
  desconhecido('');

  const StatusFicha(this.apiValue);

  final String apiValue;

  static StatusFicha fromApi(String value) => StatusFicha.values.firstWhere(
    (status) => status != desconhecido && status.apiValue == value,
    orElse: () => desconhecido,
  );
}

class FichaSemiologiaModel {
  const FichaSemiologiaModel({
    required this.id,
    required this.atendimentoId,
    required this.status,
    required this.versao,
    this.alunoId,
    this.alunoAtivo,
    this.ultimaDecisao,
    this.reabertura,
    this.anulacao,
    this.semiologia,
  });

  final int id;
  final int atendimentoId;
  final StatusFicha status;
  final int versao;
  final int? alunoId;

  /// Null quando a API não informa a situação da conta do aluno.
  final bool? alunoAtivo;

  /// Quem aprovou ou pediu correção.
  final DecisaoRegistradaModel? ultimaDecisao;
  final ReaberturaModel? reabertura;

  /// Só nas fichas anuladas, se a API mandar.
  final AnulacaoModel? anulacao;
  final SemiologiaDraftModel? semiologia;

  factory FichaSemiologiaModel.fromJson(Map<String, dynamic> json) {
    final data = json['semiologia'];
    final aluno = json['aluno'];
    return FichaSemiologiaModel(
      id: json['id'] as int,
      atendimentoId: json['atendimento_id'] as int,
      status: StatusFicha.fromApi(json['status'] as String),
      versao: json['versao'] as int,
      alunoId: aluno is Map ? aluno['id'] as int? : null,
      alunoAtivo: alunoAtivoDe(json),
      ultimaDecisao: DecisaoRegistradaModel.daFicha(json),
      reabertura: ReaberturaModel.tentar(json['reabertura']),
      anulacao: AnulacaoModel.tentar(json['anulacao']),
      semiologia: data is Map
          ? SemiologiaDraftModel.fromJson(Map<String, dynamic>.from(data))
          : null,
    );
  }
}

/// Text fields supported by the semiology draft API.
class SemiologiaDraftModel {
  const SemiologiaDraftModel({
    this.queixaPrincipal,
    this.historiaDoencaAtual,
    this.antecedentesFamiliares,
    this.medicamentosAlergias,
    this.habitosHistoriaOdontologica,
    this.observacoesGerais,
    this.diagnostico,
    this.planoTratamento,
    this.necessitaEncaminhamento = false,
    this.especialidadeEncaminhamentoId,
    this.motivoEncaminhamento,
  });

  final String? queixaPrincipal;
  final String? historiaDoencaAtual;
  final String? antecedentesFamiliares;
  final String? medicamentosAlergias;
  final String? habitosHistoriaOdontologica;
  final String? observacoesGerais;
  final String? diagnostico;
  final String? planoTratamento;
  final bool necessitaEncaminhamento;
  final int? especialidadeEncaminhamentoId;
  final String? motivoEncaminhamento;

  factory SemiologiaDraftModel.fromJson(Map<String, dynamic> json) =>
      SemiologiaDraftModel(
        queixaPrincipal: json['queixa_principal'] as String?,
        historiaDoencaAtual: json['historia_doenca_atual'] as String?,
        antecedentesFamiliares: json['antecedentes_familiares'] as String?,
        medicamentosAlergias: json['medicamentos_alergias'] as String?,
        habitosHistoriaOdontologica:
            json['habitos_historia_odontologica'] as String?,
        observacoesGerais: json['observacoes_gerais'] as String?,
        diagnostico: json['diagnostico'] as String?,
        planoTratamento: json['plano_tratamento'] as String?,
        necessitaEncaminhamento:
            json['necessita_encaminhamento'] as bool? ?? false,
        especialidadeEncaminhamentoId:
            json['especialidade_encaminhamento_id'] as int?,
        motivoEncaminhamento: json['motivo_encaminhamento'] as String?,
      );

  Map<String, dynamic> toJson() => {
    if (queixaPrincipal != null) 'queixa_principal': queixaPrincipal,
    if (historiaDoencaAtual != null)
      'historia_doenca_atual': historiaDoencaAtual,
    if (antecedentesFamiliares != null)
      'antecedentes_familiares': antecedentesFamiliares,
    if (medicamentosAlergias != null)
      'medicamentos_alergias': medicamentosAlergias,
    if (habitosHistoriaOdontologica != null)
      'habitos_historia_odontologica': habitosHistoriaOdontologica,
    if (observacoesGerais != null) 'observacoes_gerais': observacoesGerais,
    if (diagnostico != null) 'diagnostico': diagnostico,
    if (planoTratamento != null) 'plano_tratamento': planoTratamento,
    'necessita_encaminhamento': necessitaEncaminhamento,
    // Sempre vai, porque null retira a especialidade.
    'especialidade_encaminhamento_id': especialidadeEncaminhamentoId,
    if (motivoEncaminhamento != null)
      'motivo_encaminhamento': motivoEncaminhamento,
  };
}
