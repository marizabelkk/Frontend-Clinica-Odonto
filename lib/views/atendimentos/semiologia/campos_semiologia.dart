import 'package:flutter/widgets.dart';

import '../../../models/atendimento_model.dart';
import '../../../models/ficha_semiologia_model.dart';
import '../revisao_ficha_aluno_view.dart';

/// O que está digitado na ficha de Semiologia.
class CamposSemiologia {
  static const camposVitais = [
    (key: 'pressao_sistolica', label: 'Pressão sistólica (mmHg)', dec: false),
    (key: 'pressao_diastolica', label: 'Pressão diastólica (mmHg)', dec: false),
    (key: 'pulso', label: 'Pulso/frequência cardíaca (bpm)', dec: false),
    (
      key: 'frequencia_respiratoria',
      label: 'Frequência respiratória (irpm)',
      dec: false,
    ),
    (key: 'temperatura', label: 'Temperatura (°C)', dec: true),
    (key: 'peso', label: 'Peso (kg)', dec: true),
    (key: 'altura', label: 'Altura (m)', dec: true),
    (key: 'glicemia', label: 'Glicemia capilar (mg/dL)', dec: true),
  ];

  final queixa = TextEditingController();
  final historia = TextEditingController();
  final antecedentes = TextEditingController();
  final medicamentos = TextEditingController();
  final habitos = TextEditingController();
  final observacoes = TextEditingController();
  final diagnostico = TextEditingController();
  final plano = TextEditingController();
  final motivo = TextEditingController();
  final vitais = {
    for (final campo in camposVitais) campo.key: TextEditingController(),
  };
  bool encaminhar = false;
  int? especialidadeId;

  void carregar(SemiologiaDraftModel rascunho) {
    queixa.text = rascunho.queixaPrincipal ?? '';
    historia.text = rascunho.historiaDoencaAtual ?? '';
    antecedentes.text = rascunho.antecedentesFamiliares ?? '';
    medicamentos.text = rascunho.medicamentosAlergias ?? '';
    habitos.text = rascunho.habitosHistoriaOdontologica ?? '';
    observacoes.text = rascunho.observacoesGerais ?? '';
    diagnostico.text = rascunho.diagnostico ?? '';
    plano.text = rascunho.planoTratamento ?? '';
    encaminhar = rascunho.necessitaEncaminhamento;
    especialidadeId = rascunho.especialidadeEncaminhamentoId;
    motivo.text = rascunho.motivoEncaminhamento ?? '';
  }

  void dispose() {
    for (final controller in [
      queixa,
      historia,
      antecedentes,
      medicamentos,
      habitos,
      observacoes,
      diagnostico,
      plano,
      motivo,
      ...vitais.values,
    ]) {
      controller.dispose();
    }
  }

  static num? _numero(String texto, {required bool decimal}) => decimal
      ? double.tryParse(texto.trim().replaceAll(',', '.'))
      : int.tryParse(texto.trim());

  static String? validarVital(String? valor, {required bool decimal}) {
    final texto = valor?.trim() ?? '';
    return texto.isEmpty || _numero(texto, decimal: decimal) != null
        ? null
        : 'Informe um valor numérico.';
  }

  bool get vitaisValidos => camposVitais.every(
    (campo) =>
        validarVital(vitais[campo.key]!.text, decimal: campo.dec) == null,
  );

  SinaisVitaisModel sinaisVitais() => SinaisVitaisModel.fromJson({
    for (final campo in camposVitais)
      campo.key: _numero(vitais[campo.key]!.text, decimal: campo.dec),
  });

  SemiologiaDraftModel rascunho() => SemiologiaDraftModel(
    queixaPrincipal: queixa.text.trim(),
    historiaDoencaAtual: historia.text.trim(),
    antecedentesFamiliares: antecedentes.text.trim(),
    medicamentosAlergias: medicamentos.text.trim(),
    habitosHistoriaOdontologica: habitos.text.trim(),
    observacoesGerais: observacoes.text.trim(),
    diagnostico: diagnostico.text.trim(),
    planoTratamento: plano.text.trim(),
    necessitaEncaminhamento: encaminhar,
    especialidadeEncaminhamentoId: especialidadeId,
    motivoEncaminhamento: motivo.text.trim(),
  );

  Map<String, Object?> valores() => {
    ...rascunho().toJson(),
    for (final vital in vitais.entries)
      'vital.${vital.key}': vital.value.text.trim(),
  };

  /// Seções do resumo antes de enviar.
  List<RevisaoFichaSecao> resumo({
    required ({String resumo, bool preenchido}) odontograma,
    required ({String resumo, bool preenchido}) documentos,
    required bool vitaisFalharam,

    /// Nome da especialidade escolhida.
    required String? destino,
  }) {
    String summary(Iterable<String> values) {
      final present = values.where((value) => value.trim().isNotEmpty).toList();
      return present.isEmpty
          ? 'Nenhuma informação preenchida.'
          : present.join(' · ');
    }

    final vitals = <String>[
      if (vitais['pressao_sistolica']!.text.trim().isNotEmpty ||
          vitais['pressao_diastolica']!.text.trim().isNotEmpty)
        'Pressão: ${vitais['pressao_sistolica']!.text.trim()}/${vitais['pressao_diastolica']!.text.trim()} mmHg',
      if (vitais['pulso']!.text.trim().isNotEmpty)
        'Pulso: ${vitais['pulso']!.text.trim()} bpm',
      if (vitais['frequencia_respiratoria']!.text.trim().isNotEmpty)
        'Respiração: ${vitais['frequencia_respiratoria']!.text.trim()} irpm',
      if (vitais['temperatura']!.text.trim().isNotEmpty)
        'Temperatura: ${vitais['temperatura']!.text.trim()} °C',
      if (vitais['peso']!.text.trim().isNotEmpty)
        'Peso: ${vitais['peso']!.text.trim()} kg',
      if (vitais['altura']!.text.trim().isNotEmpty)
        'Altura: ${vitais['altura']!.text.trim()} m',
      if (vitais['glicemia']!.text.trim().isNotEmpty)
        'Glicemia: ${vitais['glicemia']!.text.trim()} mg/dL',
    ];
    final encaminhamento = encaminhar
        ? 'Encaminhamento solicitado${destino != null ? ' · $destino' : ''}${motivo.text.trim().isNotEmpty ? ' · ${motivo.text.trim()}' : ''}'
        : 'Sem encaminhamento solicitado.';
    return [
      RevisaoFichaSecao(
        title: 'Queixa principal e história da doença atual',
        summary: summary([queixa.text, historia.text]),
        completed:
            queixa.text.trim().isNotEmpty || historia.text.trim().isNotEmpty,
      ),
      RevisaoFichaSecao(
        title: 'Histórico médico geral',
        summary: summary([antecedentes.text]),
        completed: antecedentes.text.trim().isNotEmpty,
      ),
      RevisaoFichaSecao(
        title: 'Medicamentos e alergias',
        summary: summary([medicamentos.text]),
        completed: medicamentos.text.trim().isNotEmpty,
      ),
      RevisaoFichaSecao(
        title: 'Hábitos e história odontológica',
        summary: summary([habitos.text]),
        completed: habitos.text.trim().isNotEmpty,
      ),
      RevisaoFichaSecao(
        title: 'Exame físico e sinais vitais',
        summary: vitaisFalharam && vitals.isEmpty
            ? 'Não foi possível carregar os sinais vitais.'
            : summary(vitals),
        completed: vitals.isNotEmpty,
      ),
      RevisaoFichaSecao(
        title: 'Odontograma',
        summary: odontograma.resumo,
        completed: odontograma.preenchido,
      ),
      RevisaoFichaSecao(
        title: 'Documentos e exames',
        summary: documentos.resumo,
        completed: documentos.preenchido,
      ),
      RevisaoFichaSecao(
        title: 'Diagnóstico, plano e encaminhamento',
        summary: summary([
          diagnostico.text,
          plano.text,
          encaminhar ? encaminhamento : '',
          observacoes.text,
        ]),
        completed:
            diagnostico.text.trim().isNotEmpty ||
            plano.text.trim().isNotEmpty ||
            encaminhar ||
            observacoes.text.trim().isNotEmpty,
      ),
    ];
  }
}
