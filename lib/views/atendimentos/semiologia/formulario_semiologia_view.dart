import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/atendimento_model.dart';
import '../../../models/ficha_semiologia_model.dart';
import '../../../models/paciente_model.dart';
import '../../../ui/components/components.dart';
import '../../../ui/shell/app_headers.dart';
import '../../../ui/shell/app_shell_scope.dart';
import '../../../view_models/atendimento_view_model.dart';
import '../../../view_models/odontograma_view_model.dart';
import '../../../view_models/semiologia_view_model.dart';
import '../../../widgets/botao_alternar_tema.dart';
import '../../odontograma/odontograma_view.dart';
import '../revisao_ficha_aluno_view.dart';
import 'widgets/cartao_paciente_ficha.dart';

class FormularioSemiologiaView extends StatefulWidget {
  const FormularioSemiologiaView({
    required this.paciente,
    required this.atendimentoId,
    required this.ficha,
    this.readOnly = false,
    this.teacherComment,
    super.key,
  });

  final PacienteModel paciente;
  final int atendimentoId;
  final FichaSemiologiaModel ficha;
  final bool readOnly;
  final String? teacherComment;

  @override
  State<FormularioSemiologiaView> createState() =>
      _FormularioSemiologiaViewState();
}

class _FormularioSemiologiaViewState extends State<FormularioSemiologiaView> {
  static const _secoes = [
    'Queixa principal e história da doença atual',
    'Histórico médico geral',
    'Medicamentos e alergias',
    'Hábitos e história odontológica',
    'Exame físico e sinais vitais',
    'Odontograma',
    'Diagnóstico, plano e encaminhamento',
  ];
  static const _secaoVitais = 4;
  static const _secaoOdontograma = 5;

  static const _camposVitais = [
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

  final _formKey = GlobalKey<FormState>();
  final _queixa = TextEditingController();
  final _historia = TextEditingController();
  final _antecedentes = TextEditingController();
  final _medicamentos = TextEditingController();
  final _habitos = TextEditingController();
  final _observacoes = TextEditingController();
  final _diagnostico = TextEditingController();
  final _plano = TextEditingController();
  final _motivo = TextEditingController();
  final _vitais = {
    for (final campo in _camposVitais) campo.key: TextEditingController(),
  };
  bool _encaminhar = false;
  int? _especialidadeId;

  final List<GlobalKey> _keys = List.generate(
    _secoes.length,
    (_) => GlobalKey(),
  );
  final Set<int> _fechadas = {};

  /// Sinais vitais digitados nesta tela: o carregamento não mexe neles.
  final Set<String> _vitaisEditados = {};
  Future<void>? _cargaVitais;
  bool _vitaisSalvos = false;
  bool _vitaisCarregados = false;
  bool _vitaisFalharam = false;

  /// O que já está no servidor, para saber se há algo a perder.
  late Map<String, Object?> _salvo;
  bool _ocupado = false;
  String? _erro;

  /// "Rascunho salvo." fica na barra: um aviso flutuante cobriria os botões.
  bool _mostrarSalvo = false;

  bool get _podeEditar =>
      !widget.readOnly &&
      (widget.ficha.status == StatusFicha.rascunho ||
          widget.ficha.status == StatusFicha.correcaoSolicitada);

  @override
  void initState() {
    super.initState();
    final rascunho = widget.ficha.semiologia;
    if (rascunho != null) {
      _queixa.text = rascunho.queixaPrincipal ?? '';
      _historia.text = rascunho.historiaDoencaAtual ?? '';
      _antecedentes.text = rascunho.antecedentesFamiliares ?? '';
      _medicamentos.text = rascunho.medicamentosAlergias ?? '';
      _habitos.text = rascunho.habitosHistoriaOdontologica ?? '';
      _observacoes.text = rascunho.observacoesGerais ?? '';
      _diagnostico.text = rascunho.diagnostico ?? '';
      _plano.text = rascunho.planoTratamento ?? '';
      _encaminhar = rascunho.necessitaEncaminhamento;
      _especialidadeId = rascunho.especialidadeEncaminhamentoId;
      _motivo.text = rascunho.motivoEncaminhamento ?? '';
    }
    _salvo = _valores();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AtendimentoViewModel>().loadEspecialidades();
      _carregarVitais();
    });
  }

  @override
  void dispose() {
    for (final controller in [
      _queixa,
      _historia,
      _antecedentes,
      _medicamentos,
      _habitos,
      _observacoes,
      _diagnostico,
      _plano,
      _motivo,
      ..._vitais.values,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  // -------------------------------------------------------------------------
  // Sinais vitais
  // -------------------------------------------------------------------------

  Future<void> _carregarVitais() => _cargaVitais = _buscarVitais();

  Future<void> _buscarVitais() async {
    if (_vitaisFalharam) setState(() => _vitaisFalharam = false);
    try {
      final registros = await context
          .read<AtendimentoViewModel>()
          .listVitalSigns(widget.atendimentoId);
      if (!mounted) return;
      setState(() => _vitaisCarregados = true);
      if (registros.isEmpty) return;
      for (final valor in registros.last.toJson().entries) {
        final texto = valor.value.toString();
        _salvo['vital.${valor.key}'] = texto;
        if (!_vitaisEditados.contains(valor.key)) {
          _vitais[valor.key]?.text = texto;
        }
      }
      // Já estão salvos: só são reenviados se o aluno alterar algum campo.
      setState(() => _vitaisSalvos = _vitaisEditados.isEmpty);
    } catch (_) {
      // O resto da ficha continua disponível.
      if (mounted) setState(() => _vitaisFalharam = true);
    }
  }

  static num? _numero(String texto, {required bool decimal}) => decimal
      ? double.tryParse(texto.trim().replaceAll(',', '.'))
      : int.tryParse(texto.trim());

  static String? _validarVital(String? valor, {required bool decimal}) {
    final texto = valor?.trim() ?? '';
    return texto.isEmpty || _numero(texto, decimal: decimal) != null
        ? null
        : 'Informe um valor numérico.';
  }

  bool get _vitaisValidos => _camposVitais.every(
    (campo) =>
        _validarVital(_vitais[campo.key]!.text, decimal: campo.dec) == null,
  );

  SinaisVitaisModel _sinaisVitais() => SinaisVitaisModel.fromJson({
    for (final campo in _camposVitais)
      campo.key: _numero(_vitais[campo.key]!.text, decimal: campo.dec),
  });

  // -------------------------------------------------------------------------
  // Salvar e enviar
  // -------------------------------------------------------------------------

  SemiologiaDraftModel _rascunho() => SemiologiaDraftModel(
    queixaPrincipal: _queixa.text.trim(),
    historiaDoencaAtual: _historia.text.trim(),
    antecedentesFamiliares: _antecedentes.text.trim(),
    medicamentosAlergias: _medicamentos.text.trim(),
    habitosHistoriaOdontologica: _habitos.text.trim(),
    observacoesGerais: _observacoes.text.trim(),
    diagnostico: _diagnostico.text.trim(),
    planoTratamento: _plano.text.trim(),
    necessitaEncaminhamento: _encaminhar,
    especialidadeEncaminhamentoId: _especialidadeId,
    motivoEncaminhamento: _motivo.text.trim(),
  );

  Map<String, Object?> _valores() => {
    ..._rascunho().toJson(),
    for (final vital in _vitais.entries)
      'vital.${vital.key}': vital.value.text.trim(),
  };

  Future<bool> _salvar() async {
    // Um valor inválido não pode ficar escondido em uma seção fechada.
    if (!_vitaisValidos) {
      await _irParaSecao(_secaoVitais);
      if (!mounted) return false;
      _formKey.currentState!.validate();
      setState(() => _erro = 'Confira os valores numéricos dos sinais vitais.');
      return false;
    }
    _formKey.currentState!.validate();
    await _cargaVitais;
    if (!mounted) return false;
    final atendimento = context.read<AtendimentoViewModel>();
    final semiologia = context.read<SemiologiaViewModel>();
    // O aluno pode continuar digitando enquanto salva.
    final enviados = _valores();
    final rascunho = _rascunho();
    final sinais = _sinaisVitais();
    if (!_vitaisSalvos && sinais.toJson().isNotEmpty) {
      _vitaisSalvos = true;
      final editados = {..._vitaisEditados};
      _vitaisEditados.clear();
      final salvou = await atendimento.saveVitalSigns(
        sinais,
        atendimentoId: widget.atendimentoId,
      );
      if (!salvou) {
        _vitaisSalvos = false;
        _vitaisEditados.addAll(editados);
        if (mounted) {
          setState(
            () => _erro =
                atendimento.errorMessage ??
                'Não foi possível salvar os sinais vitais.',
          );
        }
        return false;
      }
      _salvo.addAll({
        for (final valor in enviados.entries)
          if (valor.key.startsWith('vital.')) valor.key: valor.value,
      });
    }
    if (!mounted) return false;
    final salvou = await semiologia.saveDraft(
      fichaId: widget.ficha.id,
      currentStatus: widget.ficha.status,
      draft: rascunho,
    );
    if (!mounted) return false;
    if (salvou) {
      _salvo = enviados;
    } else {
      setState(
        () => _erro =
            semiologia.errorMessage ?? 'Não foi possível salvar a ficha.',
      );
    }
    return salvou;
  }

  /// Uma ação por vez: um segundo toque gravaria em dobro.
  Future<void> _executar(Future<void> Function() acao) async {
    if (_ocupado) return;
    setState(() {
      _ocupado = true;
      _erro = null;
      _mostrarSalvo = false;
    });
    try {
      await acao();
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  void _aoEditar() {
    if (_mostrarSalvo) setState(() => _mostrarSalvo = false);
  }

  Future<void> _salvarRascunho() async {
    final salvou = await _salvar();
    if (salvou && mounted) {
      setState(() => _mostrarSalvo = mapEquals(_valores(), _salvo));
    }
  }

  Future<void> _revisar() async {
    if (!await _salvar() || !mounted) return;
    final odontograma = await _resumoOdontograma();
    // Voltar durante a espera cancela a ida ao resumo.
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final enviou = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => RevisaoFichaAlunoView(
          paciente: widget.paciente,
          ficha: widget.ficha,
          atendimentoId: widget.atendimentoId,
          sections: _resumo(odontograma),
          onSubmit: _enviar,
        ),
      ),
    );
    if (enviou != true || !mounted) return;
    showAppSnackBar(context, 'Ficha enviada para aprovação.');
    Navigator.of(context).pop(true);
  }

  Future<String?> _enviar() async {
    final model = context.read<SemiologiaViewModel>();
    final enviou = await model.submit(
      fichaId: widget.ficha.id,
      currentStatus: widget.ficha.status,
    );
    return enviou
        ? null
        : model.errorMessage ??
              'Não foi possível enviar a ficha para aprovação.';
  }

  /// O prontuário ativo só vale se for o deste atendimento.
  int? get _prontuarioId {
    final model = context.read<AtendimentoViewModel>();
    return widget.paciente.prontuarioId ??
        (model.atendimento?.id == widget.atendimentoId
            ? model.activeProntuarioId
            : null);
  }

  Future<({String resumo, bool preenchido})> _resumoOdontograma() async {
    final prontuarioId = _prontuarioId;
    if (prontuarioId == null) {
      return (
        resumo: 'Odontograma indisponível para este paciente.',
        preenchido: false,
      );
    }
    final model = context.read<OdontogramaViewModel>();
    await model.load(
      prontuarioId: prontuarioId,
      atendimentoId: widget.atendimentoId,
    );
    if (model.errorMessage != null) {
      return (
        resumo:
            'Não foi possível carregar o odontograma. Volte e tente novamente.',
        preenchido: false,
      );
    }
    return (
      resumo: model.registros.isEmpty
          ? 'Nenhuma condição registrada no odontograma.'
          : [
              for (final r in model.registros)
                'Dente ${r.numeroDente}, ${r.face.label}: ${model.condicaoNome(r.condicaoId)}',
            ].join(' · '),
      preenchido: model.registros.isNotEmpty,
    );
  }

  List<RevisaoFichaSecao> _resumo(
    ({String resumo, bool preenchido}) odontograma,
  ) {
    String summary(Iterable<String> values) {
      final present = values.where((value) => value.trim().isNotEmpty).toList();
      return present.isEmpty
          ? 'Nenhuma informação preenchida.'
          : present.join(' · ');
    }

    final vitals = <String>[
      if (_vitais['pressao_sistolica']!.text.trim().isNotEmpty ||
          _vitais['pressao_diastolica']!.text.trim().isNotEmpty)
        'Pressão: ${_vitais['pressao_sistolica']!.text.trim()}/${_vitais['pressao_diastolica']!.text.trim()} mmHg',
      if (_vitais['pulso']!.text.trim().isNotEmpty)
        'Pulso: ${_vitais['pulso']!.text.trim()} bpm',
      if (_vitais['frequencia_respiratoria']!.text.trim().isNotEmpty)
        'Respiração: ${_vitais['frequencia_respiratoria']!.text.trim()} irpm',
      if (_vitais['temperatura']!.text.trim().isNotEmpty)
        'Temperatura: ${_vitais['temperatura']!.text.trim()} °C',
      if (_vitais['peso']!.text.trim().isNotEmpty)
        'Peso: ${_vitais['peso']!.text.trim()} kg',
      if (_vitais['altura']!.text.trim().isNotEmpty)
        'Altura: ${_vitais['altura']!.text.trim()} m',
      if (_vitais['glicemia']!.text.trim().isNotEmpty)
        'Glicemia: ${_vitais['glicemia']!.text.trim()} mg/dL',
    ];
    final destino = _especialidadeId;
    final encaminhamento = _encaminhar
        ? 'Encaminhamento solicitado${destino != null ? ' · ${_nomeEspecialidade(destino)}' : ''}${_motivo.text.trim().isNotEmpty ? ' · ${_motivo.text.trim()}' : ''}'
        : 'Sem encaminhamento solicitado.';
    return [
      RevisaoFichaSecao(
        title: 'Queixa principal e história da doença atual',
        summary: summary([_queixa.text, _historia.text]),
        completed:
            _queixa.text.trim().isNotEmpty || _historia.text.trim().isNotEmpty,
      ),
      RevisaoFichaSecao(
        title: 'Histórico médico geral',
        summary: summary([_antecedentes.text]),
        completed: _antecedentes.text.trim().isNotEmpty,
      ),
      RevisaoFichaSecao(
        title: 'Medicamentos e alergias',
        summary: summary([_medicamentos.text]),
        completed: _medicamentos.text.trim().isNotEmpty,
      ),
      RevisaoFichaSecao(
        title: 'Hábitos e história odontológica',
        summary: summary([_habitos.text]),
        completed: _habitos.text.trim().isNotEmpty,
      ),
      RevisaoFichaSecao(
        title: 'Exame físico e sinais vitais',
        summary: _vitaisFalharam && vitals.isEmpty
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
        title: 'Diagnóstico, plano e encaminhamento',
        summary: summary([
          _diagnostico.text,
          _plano.text,
          _encaminhar ? encaminhamento : '',
          _observacoes.text,
        ]),
        completed:
            _diagnostico.text.trim().isNotEmpty ||
            _plano.text.trim().isNotEmpty ||
            _encaminhar ||
            _observacoes.text.trim().isNotEmpty,
      ),
    ];
  }

  // -------------------------------------------------------------------------
  // Navegação
  // -------------------------------------------------------------------------

  Future<void> _aoVoltar() async {
    if (!mapEquals(_valores(), _salvo)) {
      final sair = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Sair sem salvar?'),
          content: const Text('O que não foi salvo será perdido.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Continuar editando'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Sair sem salvar'),
            ),
          ],
        ),
      );
      if (sair != true) return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _irParaSecao(int index) async {
    setState(() => _fechadas.remove(index));
    await WidgetsBinding.instance.endOfFrame;
    final secao = _keys[index].currentContext;
    if (secao == null || !secao.mounted) return;
    unawaited(
      Scrollable.ensureVisible(
        secao,
        duration: const Duration(milliseconds: 300),
        alignment: .05,
      ),
    );
  }

  /// O odontograma fica em outra tela: aqui não se sabe se há dados.
  List<({String title, bool? filled})> _menuSecoes() {
    final resumo = _resumo((resumo: '', preenchido: false));
    return [
      for (final (i, titulo) in _secoes.indexed)
        (
          title: titulo,
          filled: i == _secaoOdontograma ? null : resumo[i].completed,
        ),
    ];
  }

  void _abrirOdontograma(int prontuarioId) => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => OdontogramaView(
        prontuarioId: prontuarioId,
        atendimentoId: widget.atendimentoId,
        canEdit: _podeEditar,
        pacienteNome: widget.paciente.nomeCompleto,
      ),
    ),
  );

  // -------------------------------------------------------------------------
  // Tela
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final expanded = context.isExpanded;
    final titulo = _podeEditar ? 'Ficha de Semiologia' : 'Visualizar ficha';
    final observacao = widget.teacherComment?.trim() ?? '';
    return PopScope<bool>(
      canPop: !_podeEditar,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu) _aoVoltar();
      },
      child: AppOpenForm(
        enabled: _podeEditar,
        child: Scaffold(
          appBar: expanded
              ? AppTopBar(
                  title: titulo,
                  parentTitle: widget.paciente.nomeCompleto ?? 'Paciente',
                  themeButton: const BotaoAlternarTema(),
                )
              : PageHeader(
                  title: titulo,
                  subtitle: 'Semiologia · Avaliação inicial',
                  actions: [
                    if (!context.isCompact)
                      const BotaoAlternarTema(color: Colors.white),
                  ],
                ),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  child: Form(
                    key: _formKey,
                    onChanged: _aoEditar,
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(
                        expanded
                            ? AppSpacing.pageExpanded
                            : AppSpacing.pageCompact,
                      ),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: AppSpacing.maxContentWidth,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              CartaoPacienteFicha(
                                paciente: widget.paciente,
                                atendimentoId: widget.atendimentoId,
                                ficha: widget.ficha,
                              ),
                              if (observacao.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.lg),
                                AppNotice(
                                  title: 'Observação do professor',
                                  message: observacao,
                                ),
                              ],
                              const SizedBox(height: AppSpacing.sm),
                              Align(
                                alignment: Alignment.centerRight,
                                child: AppSectionMenu(
                                  sections: _menuSecoes,
                                  onSelected: _irParaSecao,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              for (final (i, campos)
                                  in _camposPorSecao().indexed)
                                Padding(
                                  key: _keys[i],
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.lg,
                                  ),
                                  child: AppSectionCard(
                                    number: i + 1,
                                    title: _secoes[i],
                                    open: !_fechadas.contains(i),
                                    onToggle: () => setState(() {
                                      if (!_fechadas.add(i)) {
                                        _fechadas.remove(i);
                                      }
                                    }),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      spacing: AppSpacing.lg,
                                      children: campos,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_podeEditar) _barra(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _barra() {
    const padding = EdgeInsets.symmetric(horizontal: AppSpacing.sm);
    return AppActionBar(
      notice: _erro != null
          ? AppNotice.error(
              title: 'Não foi possível salvar a ficha',
              message: _erro,
            )
          : _mostrarSalvo
          ? const AppNotice(title: 'Rascunho salvo.')
          : null,
      children: [
        OutlinedButton(
          style: OutlinedButton.styleFrom(padding: padding),
          onPressed: _ocupado ? null : () => _executar(_salvarRascunho),
          child: const Text('Salvar rascunho', textAlign: TextAlign.center),
        ),
        FilledButton(
          style: FilledButton.styleFrom(padding: padding),
          onPressed: _ocupado ? null : () => _executar(_revisar),
          child: Text(
            _ocupado ? 'Salvando…' : 'Revisar e enviar',
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  List<List<Widget>> _camposPorSecao() {
    final prontuarioId = _prontuarioId;
    return [
      [
        _texto(
          _queixa,
          'Queixa principal',
          hint: 'Descreva de forma resumida o motivo da consulta',
          maxLength: 200,
        ),
        _texto(
          _historia,
          'História da doença atual',
          hint: 'Descreva a história da doença atual e cronologia da queixa',
          linhas: 5,
          maxLength: 1000,
        ),
      ],
      [_texto(_antecedentes, 'Antecedentes familiares')],
      [
        _texto(
          _medicamentos,
          'Medicamentos em uso e alergias',
          hint:
              'Informe medicamentos, alergias, reações conhecidas e observações relevantes.',
          linhas: 6,
          maxLength: 4000,
        ),
      ],
      [
        _texto(
          _habitos,
          'Descrição dos hábitos e do histórico',
          hint:
              'Descreva higiene bucal, frequência de consultas e tratamentos odontológicos anteriores.',
          linhas: 6,
          maxLength: 4000,
        ),
      ],
      [
        if (_vitaisFalharam)
          AppErrorState(
            title: 'Não foi possível carregar os sinais vitais',
            message: _podeEditar
                ? 'Pode haver valores já salvos que não aparecem aqui.'
                : null,
            onRetry: _carregarVitais,
          ),
        if (_podeEditar)
          Text(
            'Data, horário e aluno responsável são registrados automaticamente.',
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
              color: context.brand.textSecondary,
            ),
          ),
        if (_podeEditar || _vitaisCarregados)
          _emColunas([
            for (final campo in _camposVitais)
              _vital(campo.key, campo.label, decimal: campo.dec),
          ])
        else if (!_vitaisFalharam)
          const Text('Carregando…'),
      ],
      [
        Text(
          prontuarioId == null
              ? 'Odontograma indisponível para este paciente.'
              : _podeEditar
              ? 'Marque no odontograma as condições de cada dente (cárie, fratura, restauração...).'
              : 'Consulte no odontograma as condições de cada dente.',
        ),
        if (prontuarioId != null)
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              key: const Key('open-odontograma'),
              onPressed: () => _abrirOdontograma(prontuarioId),
              icon: const Icon(Icons.grid_view_rounded, size: 20),
              label: Text(
                _podeEditar ? 'Abrir odontograma' : 'Ver odontograma',
              ),
            ),
          ),
      ],
      [
        _texto(_diagnostico, 'Diagnóstico'),
        _texto(_plano, 'Plano de tratamento'),
        if (_podeEditar)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('Necessita encaminhamento'),
            value: _encaminhar,
            onChanged: (valor) {
              setState(() => _encaminhar = valor ?? false);
              _aoEditar();
            },
          )
        else
          _Leitura('Necessita encaminhamento', _encaminhar ? 'Sim' : 'Não'),
        _especialidade(),
        _texto(_motivo, 'Motivo do encaminhamento'),
        _texto(_observacoes, 'Observações gerais'),
      ],
    ];
  }

  // -------------------------------------------------------------------------
  // Campos
  // -------------------------------------------------------------------------

  Widget _texto(
    TextEditingController controller,
    String label, {
    String? hint,
    int linhas = 3,
    int? maxLength,
  }) => _podeEditar
      ? AppTextField(
          label: label,
          hint: hint,
          controller: controller,
          minLines: 3,
          maxLines: linhas,
          maxLength: maxLength,
          textCapitalization: TextCapitalization.sentences,
        )
      : _Leitura(label, controller.text);

  Widget _vital(String key, String label, {required bool decimal}) =>
      _podeEditar
      ? AppTextField(
          label: label,
          controller: _vitais[key],
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          onChanged: (_) {
            _vitaisEditados.add(key);
            _vitaisSalvos = false;
          },
          validator: (valor) => _validarVital(valor, decimal: decimal),
        )
      : _Leitura(label, _vitais[key]!.text);

  /// Campos curtos: duas colunas quando há espaço.
  Widget _emColunas(List<Widget> campos) => LayoutBuilder(
    builder: (context, box) {
      final colunas = box.maxWidth >= 600 ? 2 : 1;
      return Column(
        spacing: AppSpacing.lg,
        children: [
          for (var i = 0; i < campos.length; i += colunas)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.lg,
              children: [
                for (final campo in campos.skip(i).take(colunas))
                  Expanded(child: campo),
              ],
            ),
        ],
      );
    },
  );

  String _nomeEspecialidade(int id) {
    for (final item in context.read<AtendimentoViewModel>().especialidades) {
      if (item.id == id) return item.nome;
    }
    return 'Especialidade #$id';
  }

  /// Especialidades ativas (mantém a já escolhida na ficha).
  Widget _especialidade() => Consumer<AtendimentoViewModel>(
    builder: (context, model, _) {
      const label = 'Especialidade de destino';
      final escolhida = _especialidadeId;
      if (!_podeEditar) {
        return _Leitura(
          label,
          escolhida == null ? '' : _nomeEspecialidade(escolhida),
        );
      }
      final opcoes = model.especialidades
          .where((item) => item.ativo || item.id == escolhida)
          .toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 6),
          DropdownButtonFormField<int?>(
            key: ValueKey('especialidade-${opcoes.length}'),
            initialValue: escolhida,
            isExpanded: true,
            decoration: InputDecoration(
              helperText: model.specialtyErrorMessage,
            ),
            items: [
              const DropdownMenuItem<int?>(child: Text('Não informada')),
              for (final item in opcoes)
                DropdownMenuItem<int?>(value: item.id, child: Text(item.nome)),
              if (escolhida != null &&
                  opcoes.every((item) => item.id != escolhida))
                DropdownMenuItem<int?>(
                  value: escolhida,
                  child: Text(_nomeEspecialidade(escolhida)),
                ),
            ],
            onChanged: (valor) => setState(() => _especialidadeId = valor),
          ),
        ],
      );
    },
  );
}

/// Campo no modo leitura.
class _Leitura extends StatelessWidget {
  const _Leitura(this.rotulo, this.valor);

  final String rotulo, valor;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vazio = valor.trim().isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Text(
          rotulo,
          style: text.labelMedium!.copyWith(color: context.brand.textSecondary),
        ),
        SelectableText(
          vazio ? 'Não informado' : valor.trim(),
          style: vazio
              ? text.bodyLarge!.copyWith(color: context.brand.textSecondary)
              : text.bodyLarge,
        ),
      ],
    );
  }
}
