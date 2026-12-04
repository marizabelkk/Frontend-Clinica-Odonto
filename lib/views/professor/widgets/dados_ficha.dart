part of '../revisar_fichas_view.dart';

class _Secao {
  const _Secao(this.title, this.fields);
  final String title;
  final Map<String, dynamic> fields;

  List<MapEntry<String, dynamic>> get preenchidos => [
    for (final e in fields.entries)
      if (e.value != null &&
          (e.value is! String || (e.value as String).trim().isNotEmpty))
        e,
  ];

  bool get filled => preenchidos.isNotEmpty;
}

class _Info {
  _Info(this.data);
  final Map<String, dynamic> data;

  Map<String, dynamic> _map(Object? v) =>
      v is Map ? Map<String, dynamic>.from(v) : const <String, dynamic>{};

  Map<String, dynamic> get paciente => _map(data['paciente']);
  Map<String, dynamic> get aluno =>
      _map(data['aluno'] ?? data['aluno_responsavel']);
  Map<String, dynamic> get semiologia => _map(data['semiologia']);

  String get nome => paciente['nome_completo']?.toString() ?? 'Paciente';

  String get cpf => 'CPF ${mascararCpf(paciente['cpf']?.toString())}';

  String get rg => rgDoPaciente(paciente['rg']?.toString()) ?? '';

  String get nascimentoEIdade {
    final raw = paciente['data_nascimento']?.toString();
    final d = raw == null ? null : DateTime.tryParse(raw);
    if (d == null) return '';
    final now = DateTime.now();
    var age = now.year - d.year;
    if (now.month < d.month || (now.month == d.month && now.day < d.day)) age--;
    return '${formatarData(d)} ($age anos)';
  }

  String get sexo => switch (paciente['sexo']?.toString().toUpperCase()) {
    'F' || 'FEMININO' => 'Feminino',
    'M' || 'MASCULINO' => 'Masculino',
    _ => '',
  };

  String get tipo => data['tipo'] == 'SEMIOLOGIA'
      ? 'Semiologia'
      : _humanize(data['tipo']?.toString() ?? 'Ficha');
  String get subtipo =>
      (data['subtipo'] ?? data['procedimento'] ?? data['descricao'] ?? '')
          .toString();
  String get alunoNome => aluno['nome']?.toString() ?? '—';
  bool? get alunoAtivo => alunoAtivoDe(data);
  String get alunoMatricula =>
      (aluno['matricula'] ?? aluno['turma'] ?? '').toString();

  String get enviadaEm {
    final d = parseApiDate(data['enviada_em']);
    return d == null ? '—' : formatarDataHora(d);
  }

  String get atendimento =>
      (data['atendimento_codigo'] ??
              (data['atendimento_id'] != null
                  ? '#${data['atendimento_id']}'
                  : '—'))
          .toString();

  List<_Secao> sections(List<SinaisVitaisModel>? vitals) {
    final s = semiologia;
    const known = {
      'queixa_principal',
      'historia_doenca_atual',
      'antecedentes_familiares',
      'medicamentos_alergias',
      'habitos_historia_odontologica',
      'observacoes_gerais',
      'diagnostico',
      'plano_tratamento',
      'necessita_encaminhamento',
      'especialidade_encaminhamento_id',
      'especialidade_encaminhamento_nome',
      'motivo_encaminhamento',
    };
    final others = {
      for (final e in s.entries)
        if (!known.contains(e.key)) _humanize(e.key): e.value,
    };
    return [
      _Secao('Queixa e história atual', {
        'Queixa principal': s['queixa_principal'],
        'História da doença atual': s['historia_doenca_atual'],
      }),
      _Secao('Histórico médico', {
        'Antecedentes familiares': s['antecedentes_familiares'],
      }),
      _Secao('Medicamentos e alergias', {
        'Medicamentos e alergias': s['medicamentos_alergias'],
      }),
      _Secao('Hábitos e história odontológica', {
        'Descrição registrada': s['habitos_historia_odontologica'],
      }),
      _Secao('Exame físico e sinais vitais', _vitalFields(vitals)),
      _Secao('Diagnóstico e plano', {
        'Diagnóstico': s['diagnostico'],
        'Plano de tratamento': s['plano_tratamento'],
      }),
      _Secao('Encaminhamento', {
        'Necessita encaminhamento': s['necessita_encaminhamento'],
        'Especialidade de destino': s['especialidade_encaminhamento_nome'],
        'Motivo do encaminhamento': s['motivo_encaminhamento'],
      }),
      _Secao('Observações gerais', {'Observações': s['observacoes_gerais']}),
      if (others.isNotEmpty) _Secao('Outras informações', others),
    ];
  }
}

/// Registro de sinais vitais mais recente do atendimento.
Map<String, dynamic> _vitalFields(List<SinaisVitaisModel>? records) {
  if (records == null || records.isEmpty) return const {};
  final v = records.last;
  String? unit(num? value, String suffix) =>
      value == null ? null : '$value $suffix';
  return {
    'Pressão arterial':
        v.pressaoSistolica == null && v.pressaoDiastolica == null
        ? null
        : '${v.pressaoSistolica ?? '—'}/${v.pressaoDiastolica ?? '—'} mmHg',
    'Pulso': unit(v.pulso, 'bpm'),
    'Frequência respiratória': unit(v.frequenciaRespiratoria, 'irpm'),
    'Temperatura': unit(v.temperatura, '°C'),
    'Peso': unit(v.peso, 'kg'),
    'Altura': unit(v.altura, 'm'),
    'Glicemia capilar': unit(v.glicemia, 'mg/dL'),
  };
}

String _humanize(String value) => value
    .replaceAll('_', ' ')
    .split(' ')
    .where((w) => w.isNotEmpty)
    .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
    .join(' ');
