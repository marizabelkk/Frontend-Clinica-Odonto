import '../core/utils/api_date.dart';
import 'paciente_model.dart';

/// Listas clínicas do paciente, com o nome da rota na API.
enum TipoClinico {
  condicao('condicoes-medicas', 'Condições médicas', 'condição médica'),
  alergia('alergias', 'Alergias', 'alergia'),
  medicamento('medicamentos', 'Medicamentos em uso', 'medicamento');

  const TipoClinico(this.rota, this.titulo, this.singular);

  final String rota, titulo, singular;
}

/// O que foi escrito sobre medicamentos e alergias em uma ficha.
class RelatoClinicoModel {
  const RelatoClinicoModel({
    required this.texto,
    required this.status,
    this.alunoNome,
    this.data,
  });

  final String texto, status;
  final String? alunoNome;
  final DateTime? data;

  bool get aprovado => status == 'APROVADA';

  factory RelatoClinicoModel.fromJson(Map<String, dynamic> json) =>
      RelatoClinicoModel(
        texto: json['texto'] as String,
        status: json['status'] as String,
        alunoNome: json['aluno_nome'] as String?,
        data: parseApiDate(json['data']),
      );
}

class ProntuarioModel {
  const ProntuarioModel({
    required this.id,
    required this.pacienteId,
    required this.criadoEm,
    required this.paciente,
    required this.condicoesMedicas,
    required this.alergias,
    required this.medicamentos,
    required this.atendimentos,
    this.relatos = const [],
  });

  final int id;
  final int pacienteId;
  final String criadoEm;
  final PacienteModel paciente;
  final List<Map<String, dynamic>> condicoesMedicas;
  final List<Map<String, dynamic>> alergias;
  final List<Map<String, dynamic>> medicamentos;
  final List<Map<String, dynamic>> atendimentos;

  /// Do mais novo para o mais antigo.
  final List<RelatoClinicoModel> relatos;

  List<Map<String, dynamic>> lista(TipoClinico tipo) => switch (tipo) {
    TipoClinico.condicao => condicoesMedicas,
    TipoClinico.alergia => alergias,
    TipoClinico.medicamento => medicamentos,
  };

  factory ProntuarioModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final pacienteId = json['paciente_id'];
    final criadoEm = json['criado_em'];
    final patientJson = json['paciente'];
    if (id is! int ||
        pacienteId is! int ||
        criadoEm is! String ||
        patientJson is! Map ||
        !_isObjectList(json['condicoes_medicas']) ||
        !_isObjectList(json['alergias']) ||
        !_isObjectList(json['medicamentos']) ||
        !_isObjectList(json['atendimentos'])) {
      throw const FormatException(
        'A API retornou o prontuário em formato inválido.',
      );
    }

    return ProntuarioModel(
      id: id,
      pacienteId: pacienteId,
      criadoEm: criadoEm,
      paciente: PacienteModel.fromJson(Map<String, dynamic>.from(patientJson)),
      condicoesMedicas: _mapList(json, 'condicoes_medicas'),
      alergias: _mapList(json, 'alergias'),
      medicamentos: _mapList(json, 'medicamentos'),
      atendimentos: _mapList(json, 'atendimentos'),
      relatos: [
        for (final item in json['relatos'] as List? ?? const [])
          RelatoClinicoModel.fromJson(Map<String, dynamic>.from(item as Map)),
      ],
    );
  }

  Map<String, dynamic> get resumo => {
    'condicoes_medicas': condicoesMedicas,
    'alergias': alergias,
    'medicamentos': medicamentos,
    'atendimentos': atendimentos,
  };

  static List<Map<String, dynamic>> _mapList(
    Map<String, dynamic> json,
    String key,
  ) {
    final value = json[key];
    if (value is! List) {
      throw FormatException('A resposta do prontuário não contém $key.');
    }
    return value
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList(growable: false);
  }

  static bool _isObjectList(Object? value) =>
      value is List && value.every((item) => item is Map);
}
