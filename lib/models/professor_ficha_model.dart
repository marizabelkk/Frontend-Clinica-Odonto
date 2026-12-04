import '../core/utils/aluno_inativo.dart';
import '../core/utils/api_date.dart';
import 'decisao_ficha_model.dart';

/// Review data is kept as received because API v2 does not define its schema.
class ProfessorFichaModel {
  const ProfessorFichaModel({required this.id, required this.data});

  final int id;
  final Map<String, dynamic> data;

  factory ProfessorFichaModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! int) {
      throw const FormatException('Ficha sem identificador inteiro.');
    }
    return ProfessorFichaModel(id: id, data: Map.unmodifiable(json));
  }

  String get status => data['status']?.toString() ?? 'STATUS NÃO INFORMADO';

  String get pacienteNome => _nome('paciente', 'nome_completo') ?? 'Ficha #$id';

  String get alunoNome =>
      _nome('aluno', 'nome') ?? _nome('aluno_responsavel', 'nome') ?? '—';

  int? get alunoId {
    final aluno = data['aluno'] ?? data['aluno_responsavel'];
    return aluno is Map ? aluno['id'] as int? : null;
  }

  /// Null quando a API não informa a situação da conta.
  bool? get alunoAtivo => alunoAtivoDe(data);

  /// Nome do aluno, com "(inativo)" quando a conta está inativa.
  String get alunoRotulo => nomeAlunoComSituacao(alunoNome, alunoAtivo);

  String? get pacienteCpf => _nome('paciente', 'cpf');

  String? get alunoMatricula =>
      _nome('aluno', 'matricula') ?? _nome('aluno_responsavel', 'matricula');

  String get tipoLabel => switch (data['tipo']?.toString()) {
    'SEMIOLOGIA' => 'Semiologia',
    null || '' => 'Ficha clínica',
    final tipo => tipo,
  };

  DateTime? get enviadaEm => parseApiDate(data['enviada_em']);

  DateTime? get aprovadaEm => parseApiDate(data['aprovada_em']);

  /// Quem aprovou ou pediu correção.
  DecisaoRegistradaModel? get ultimaDecisao =>
      DecisaoRegistradaModel.daFicha(data);

  ReaberturaModel? get reabertura => ReaberturaModel.tentar(data['reabertura']);

  AnulacaoModel? get anulacao => AnulacaoModel.tentar(data['anulacao']);

  String? _nome(String objeto, String campo) {
    final value = data[objeto];
    return value is Map ? value[campo]?.toString() : null;
  }
}

enum DecisaoProfessor {
  aprovada('APROVADA'),
  correcaoSolicitada('CORRECAO_SOLICITADA');

  const DecisaoProfessor(this.apiValue);
  final String apiValue;
}
