import '../core/utils/aluno_inativo.dart';
import '../core/utils/api_date.dart';
import 'decisao_ficha_model.dart';
import 'ficha_semiologia_model.dart';
import 'paciente_model.dart';

class AtendimentoModel {
  const AtendimentoModel({
    required this.id,
    this.prontuarioId,
    this.especialidadeId,
    this.iniciadoEm,
    this.fichaId,
    this.status,
    this.especialidadeNome,
    this.observacaoCorrecao,
    this.ultimaDecisao,
    this.alunoNome,
    this.alunoAtivo,
    this.pacienteId,
    this.pacienteNome,
  });

  final int id;
  final int? prontuarioId;
  final int? especialidadeId;
  final DateTime? iniciadoEm;
  final int? fichaId;
  final StatusFicha? status;
  final String? especialidadeNome;
  final String? observacaoCorrecao;

  /// Quem aprovou ou pediu correção.
  final DecisaoRegistradaModel? ultimaDecisao;
  final String? alunoNome;

  /// Null quando a API não informa a situação da conta do aluno.
  final bool? alunoAtivo;
  final int? pacienteId;
  final String? pacienteNome;

  /// O que o professor escreveu para o aluno: o pedido de correção ou o
  /// comentário deixado ao aprovar.
  String? get comentarioProfessor {
    final correcao = observacaoCorrecao?.trim() ?? '';
    if (correcao.isNotEmpty) return correcao;
    if (status != StatusFicha.aprovada) return null;
    final aprovacao = ultimaDecisao?.observacao?.trim() ?? '';
    return aprovacao.isEmpty ? null : aprovacao;
  }

  factory AtendimentoModel.fromJson(Map<String, dynamic> json) {
    final rawFicha = json['ficha'];
    final ficha = rawFicha is Map ? Map<String, dynamic>.from(rawFicha) : null;
    final rawStatus = json['status'] ?? ficha?['status'];
    final status = rawStatus is String && rawStatus.isNotEmpty
        ? StatusFicha.fromApi(rawStatus)
        : null;
    return AtendimentoModel(
      id: json['id'] as int,
      prontuarioId: json['prontuario_id'] as int?,
      especialidadeId: json['especialidade_id'] as int?,
      iniciadoEm: parseApiDate(json['iniciado_em']),
      fichaId: json['ficha_id'] as int? ?? ficha?['id'] as int?,
      status: status,
      especialidadeNome: json['especialidade_nome'] as String?,
      observacaoCorrecao: json['observacao_correcao'] as String?,
      ultimaDecisao: DecisaoRegistradaModel.daFicha(json),
      alunoNome: json['aluno_nome'] as String?,
      alunoAtivo: alunoAtivoDe(json),
      pacienteId: json['paciente_id'] as int?,
      pacienteNome: json['paciente_nome'] as String?,
    );
  }
}

class MeuAtendimentoModel {
  const MeuAtendimentoModel({
    required this.atendimento,
    required this.status,
    this.paciente,
  });

  final AtendimentoModel atendimento;
  final StatusFicha? status;
  final PacienteModel? paciente;
}

class SinaisVitaisModel {
  const SinaisVitaisModel({
    this.pressaoSistolica,
    this.pressaoDiastolica,
    this.pulso,
    this.frequenciaRespiratoria,
    this.temperatura,
    this.peso,
    this.altura,
    this.glicemia,
  });

  final int? pressaoSistolica;
  final int? pressaoDiastolica;
  final int? pulso;
  final int? frequenciaRespiratoria;
  final double? temperatura;
  final double? peso;
  final double? altura;
  final double? glicemia;

  factory SinaisVitaisModel.fromJson(Map<String, dynamic> json) =>
      SinaisVitaisModel(
        pressaoSistolica: (json['pressao_sistolica'] as num?)?.toInt(),
        pressaoDiastolica: (json['pressao_diastolica'] as num?)?.toInt(),
        pulso: (json['pulso'] as num?)?.toInt(),
        frequenciaRespiratoria: (json['frequencia_respiratoria'] as num?)
            ?.toInt(),
        temperatura: (json['temperatura'] as num?)?.toDouble(),
        peso: (json['peso'] as num?)?.toDouble(),
        altura: (json['altura'] as num?)?.toDouble(),
        glicemia: (json['glicemia'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
    if (pressaoSistolica != null) 'pressao_sistolica': pressaoSistolica,
    if (pressaoDiastolica != null) 'pressao_diastolica': pressaoDiastolica,
    if (pulso != null) 'pulso': pulso,
    if (frequenciaRespiratoria != null)
      'frequencia_respiratoria': frequenciaRespiratoria,
    if (temperatura != null) 'temperatura': temperatura,
    if (peso != null) 'peso': peso,
    if (altura != null) 'altura': altura,
    if (glicemia != null) 'glicemia': glicemia,
  };
}
