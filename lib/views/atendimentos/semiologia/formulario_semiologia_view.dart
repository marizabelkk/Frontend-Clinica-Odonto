import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/historico_ficha.dart';
import '../../../models/ficha_semiologia_model.dart';
import '../../../models/paciente_model.dart';
import '../../../models/usuario_model.dart';
import '../../../ui/components/components.dart';
import '../../../ui/shell/app_headers.dart';
import '../../../ui/shell/app_shell_scope.dart';
import '../../../ui/shell/botao_alternar_tema.dart';
import '../../../view_models/atendimento_view_model.dart';
import '../../../view_models/autenticacao_view_model.dart';
import '../../../view_models/documentos_view_model.dart';
import '../../../view_models/odontograma_view_model.dart';
import '../../../view_models/semiologia_view_model.dart';
import '../../odontograma/odontograma_view.dart';
import '../../pacientes/documentos/documentos_prontuario.dart';
import '../revisao_ficha_aluno_view.dart';
import '../widgets/aviso_aluno_inativo.dart';
import '../widgets/aviso_anulacao.dart';
import '../widgets/aviso_reabertura.dart';
import '../widgets/botao_corrigir.dart';
import '../widgets/cartao_historico_ficha.dart';
import '../widgets/cartao_paciente_ficha.dart';
import 'campos_semiologia.dart';
import 'widgets/barra_semiologia.dart';
import 'widgets/secoes_semiologia.dart';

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
    'Documentos e exames',
    'Diagnóstico, plano e encaminhamento',
  ];
  static const _secaoVitais = 4;
  static const _secaoOdontograma = 5;
  static const _secaoDocumentos = 6;

  final _campos = CamposSemiologia();
  final _formKey = GlobalKey<FormState>();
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

  /// Algo mudou no servidor: quem abriu a ficha recarrega ao voltar.
  bool _gravou = false;
  String? _erro;

  /// "Rascunho salvo." fica na barra: um aviso flutuante cobriria os botões.
  bool _mostrarSalvo = false;

  /// Aberta só para ler, até o aluno tocar em "Corrigir ficha".
  late bool _soLeitura = widget.readOnly;

  bool get _devolvida => widget.ficha.status == StatusFicha.correcaoSolicitada;

  bool get _podeEditar =>
      !_soLeitura &&
      (widget.ficha.status == StatusFicha.rascunho ||
          widget.ficha.status == StatusFicha.correcaoSolicitada);

  bool _podeCorrigir(UsuarioModel? usuario) =>
      _soLeitura &&
      _devolvida &&
      usuario != null &&
      usuario.perfil == PerfilUsuario.aluno &&
      usuario.id == widget.ficha.alunoId;

  /// O histórico é do aluno dono, do professor e da Coordenação.
  bool _veHistorico(UsuarioModel? usuario) =>
      widget.ficha.status != StatusFicha.rascunho &&
      usuario != null &&
      (usuario.perfil != PerfilUsuario.aluno ||
          usuario.id == widget.ficha.alunoId);

  @override
  void initState() {
    super.initState();
    final rascunho = widget.ficha.semiologia;
    if (rascunho != null) _campos.carregar(rascunho);
    _salvo = _campos.valores();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AtendimentoViewModel>().loadEspecialidades();
      _carregarVitais();
    });
  }

  @override
  void dispose() {
    _campos.dispose();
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
          _campos.vitais[valor.key]?.text = texto;
        }
      }
      // Já estão salvos: só são reenviados se o aluno alterar algum campo.
      setState(() => _vitaisSalvos = _vitaisEditados.isEmpty);
    } catch (_) {
      // O resto da ficha continua disponível.
      if (mounted) setState(() => _vitaisFalharam = true);
    }
  }

  // -------------------------------------------------------------------------
  // Salvar e enviar
  // -------------------------------------------------------------------------

  bool get _temVitaisSalvos =>
      _salvo.entries.any((e) => e.key.startsWith('vital.') && e.value != '');

  /// Deixou tudo em branco: confirma e apaga o que estava salvo.
  Future<bool> _zerarVitais() async {
    final confirmou = await showAppConfirm(
      context,
      title: 'Apagar os sinais vitais?',
      message:
          'Todos os campos estão em branco. Os sinais vitais salvos neste '
          'atendimento serão apagados.',
      confirmLabel: 'Apagar',
    );
    if (!mounted) return false;
    if (!confirmou) {
      // Volta ao que está salvo, para não ficar preso na pergunta.
      setState(() {
        for (final campo in _campos.vitais.entries) {
          campo.value.text = '${_salvo['vital.${campo.key}'] ?? ''}';
        }
        _vitaisEditados.clear();
        _vitaisSalvos = true;
      });
      return false;
    }
    final erro = await context.read<AtendimentoViewModel>().clearVitalSigns(
      widget.atendimentoId,
    );
    if (!mounted) return false;
    if (erro != null) {
      setState(() => _erro = erro);
      return false;
    }
    for (final key in _campos.vitais.keys) {
      _salvo['vital.$key'] = '';
    }
    _vitaisEditados.clear();
    return true;
  }

  Future<bool> _salvar() async {
    // Um valor inválido não pode ficar escondido em uma seção fechada.
    if (!_campos.vitaisValidos) {
      await _irParaSecao(_secaoVitais);
      if (!mounted) return false;
      _formKey.currentState!.validate();
      setState(() => _erro = 'Confira os valores numéricos dos sinais vitais.');
      return false;
    }
    _formKey.currentState!.validate();
    await _cargaVitais;
    if (!mounted) return false;
    if (!_vitaisSalvos &&
        _temVitaisSalvos &&
        _campos.sinaisVitais().toJson().isEmpty &&
        !await _zerarVitais()) {
      return false;
    }
    if (!mounted) return false;
    final atendimento = context.read<AtendimentoViewModel>();
    final semiologia = context.read<SemiologiaViewModel>();
    // O aluno pode continuar digitando enquanto salva.
    final enviados = _campos.valores();
    final rascunho = _campos.rascunho();
    final sinais = _campos.sinaisVitais();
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
      _gravou = true;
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
      setState(() => _mostrarSalvo = mapEquals(_campos.valores(), _salvo));
    }
  }

  Future<void> _revisar() async {
    if (!await _salvar() || !mounted) return;
    final odontograma = await _resumoOdontograma();
    if (!mounted) return;
    final documentos = await _resumoDocumentos();
    // Voltar durante a espera cancela a ida ao resumo.
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final enviou = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => RevisaoFichaAlunoView(
          paciente: widget.paciente,
          ficha: widget.ficha,
          atendimentoId: widget.atendimentoId,
          sections: _resumo(odontograma, documentos),
          onSubmit: _enviar,
        ),
      ),
    );
    if (enviou != true || !mounted) return;
    showAppSnackBar(
      context,
      _devolvida
          ? 'Ficha reenviada para aprovação.'
          : 'Ficha enviada para aprovação.',
    );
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
    final registros = model.doAtendimento(widget.atendimentoId);
    return (
      resumo: registros.isEmpty
          ? 'Nenhuma condição registrada neste atendimento.'
          : [
              for (final r in registros)
                'Dente ${r.numeroDente}, ${r.face.label}: ${model.condicaoNome(r.condicaoId)}',
            ].join(' · '),
      preenchido: registros.isNotEmpty,
    );
  }

  /// Documentos não são obrigatórios: a seção só diz o que foi anexado.
  Future<({String resumo, bool preenchido})> _resumoDocumentos() async {
    final prontuarioId = _prontuarioId;
    if (prontuarioId == null) {
      return (
        resumo: 'Documentos indisponíveis para este paciente.',
        preenchido: false,
      );
    }
    final model = context.read<DocumentosViewModel>();
    if (!model.mostra(prontuarioId)) await model.load(prontuarioId);
    if (model.indisponivel) {
      return (
        resumo: 'O servidor ainda não guarda documentos.',
        preenchido: false,
      );
    }
    if (!model.mostra(prontuarioId)) {
      return (
        resumo: 'Não foi possível carregar os documentos.',
        preenchido: false,
      );
    }
    final anexos = model.doAtendimento(widget.atendimentoId);
    return (
      resumo: anexos.isEmpty
          ? 'Nenhum documento anexado.'
          : '${anexos.length == 1 ? '1 documento anexado' : '${anexos.length} documentos anexados'}: '
                '${anexos.map((d) => d.titulo).join(' · ')}',
      preenchido: anexos.isNotEmpty,
    );
  }

  List<RevisaoFichaSecao> _resumo(
    ({String resumo, bool preenchido}) odontograma,
    ({String resumo, bool preenchido}) documentos,
  ) {
    final destino = _campos.especialidadeId;
    return _campos.resumo(
      odontograma: odontograma,
      documentos: documentos,
      vitaisFalharam: _vitaisFalharam,
      destino: destino == null
          ? null
          : context.read<AtendimentoViewModel>().nomeEspecialidade(destino),
    );
  }

  // -------------------------------------------------------------------------
  // Navegação
  // -------------------------------------------------------------------------

  Future<void> _aoVoltar() async {
    if (!mapEquals(_campos.valores(), _salvo)) {
      final anexou = context
          .read<DocumentosViewModel>()
          .doAtendimento(widget.atendimentoId)
          .isNotEmpty;
      final sair = await showAppConfirm(
        context,
        title: 'Sair sem salvar?',
        message: anexou
            ? 'O que não foi salvo será perdido. Os documentos anexados já '
                  'foram enviados e continuam no prontuário.'
            : 'O que não foi salvo será perdido.',
        confirmLabel: 'Sair sem salvar',
        cancelLabel: 'Continuar editando',
        destructive: false,
      );
      if (!sair) return;
    }
    if (mounted) Navigator.of(context).pop(_gravou ? true : null);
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

  /// Odontograma e documentos não são campos da ficha: o menu não marca.
  List<({String title, bool? filled})> _menuSecoes() {
    const vazio = (resumo: '', preenchido: false);
    final resumo = _resumo(vazio, vazio);
    return [
      for (final (i, titulo) in _secoes.indexed)
        (
          title: titulo,
          filled: i == _secaoOdontograma || i == _secaoDocumentos
              ? null
              : resumo[i].completed,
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
    final corrigindo = _podeEditar && _devolvida;
    final titulo = corrigindo
        ? 'Corrigir ficha'
        : _podeEditar
        ? 'Ficha de Semiologia'
        : 'Visualizar ficha';
    final usuario = context.watch<AutenticacaoViewModel>().usuario;
    final veHistorico = _veHistorico(usuario);
    final observacao = widget.teacherComment?.trim() ?? '';
    final pedido = AppNotice(
      title: tituloObservacao(widget.ficha.ultimaDecisao),
      message: observacao,
    );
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
                // Na correção, o pedido do professor não rola com a ficha.
                if (corrigindo && observacao.isNotEmpty)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * .22,
                    ),
                    child: SingleChildScrollView(
                      primary: false,
                      child: AppPageBody(
                        padding: EdgeInsets.symmetric(
                          horizontal: expanded
                              ? AppSpacing.pageExpanded
                              : AppSpacing.pageCompact,
                          vertical: AppSpacing.sm,
                        ),
                        child: pedido,
                      ),
                    ),
                  ),
                Expanded(
                  child: Form(
                    key: _formKey,
                    onChanged: _aoEditar,
                    child: SingleChildScrollView(
                      child: AppPageBody(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            CartaoPacienteFicha(
                              paciente: widget.paciente,
                              atendimentoId: widget.atendimentoId,
                              ficha: widget.ficha,
                            ),
                            if (!_podeEditar)
                              if (AvisoAlunoInativo.para(
                                    ativo: widget.ficha.alunoAtivo,
                                    status: widget.ficha.status.apiValue,
                                  )
                                  case final aviso?) ...[
                                const SizedBox(height: AppSpacing.lg),
                                aviso,
                              ],
                            if (widget.ficha.status == StatusFicha.anulada) ...[
                              const SizedBox(height: AppSpacing.lg),
                              AvisoAnulacao(widget.ficha.anulacao),
                            ],
                            if (widget.ficha.reabertura case final r?) ...[
                              const SizedBox(height: AppSpacing.lg),
                              AvisoReabertura(r),
                            ],
                            if (!corrigindo && observacao.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.lg),
                              pedido,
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
                            SecoesSemiologia(
                              titulos: _secoes,
                              keys: _keys,
                              fechadas: _fechadas,
                              onAlternar: (i) => setState(() {
                                if (!_fechadas.add(i)) _fechadas.remove(i);
                              }),
                              campos: _campos,
                              editavel: _podeEditar,
                              vitaisFalharam: _vitaisFalharam,
                              vitaisCarregados: _vitaisCarregados,
                              onRecarregarVitais: _carregarVitais,
                              onEditarVital: (key) {
                                _vitaisEditados.add(key);
                                _vitaisSalvos = false;
                              },
                              pacienteId: widget.paciente.pacienteId,
                              onMudarClinico: () => _gravou = true,
                              prontuarioId: _prontuarioId,
                              onAbrirOdontograma: _abrirOdontograma,
                              documentos: switch (_prontuarioId) {
                                final id? => DocumentosDaFicha(
                                  prontuarioId: id,
                                  atendimentoId: widget.atendimentoId,
                                  editavel: _podeEditar,
                                ),
                                null => const Text(
                                  'Documentos indisponíveis para este '
                                  'paciente.',
                                ),
                              },
                              onEncaminhar: (valor) {
                                setState(() => _campos.encaminhar = valor);
                                _aoEditar();
                              },
                              onEspecialidade: (valor) => setState(
                                () => _campos.especialidadeId = valor,
                              ),
                            ),
                            if (veHistorico) ...[
                              const SizedBox(height: AppSpacing.lg),
                              CartaoHistoricoFicha(
                                fichaId: widget.ficha.id,
                                alunoInativoId: widget.ficha.alunoAtivo == false
                                    ? widget.ficha.alunoId
                                    : null,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (_podeEditar)
                  BarraSemiologia(
                    erro: _erro,
                    mostrarSalvo: _mostrarSalvo,
                    ocupado: _ocupado,
                    corrigindo: corrigindo,
                    onSalvar: () => _executar(_salvarRascunho),
                    onRevisar: () => _executar(_revisar),
                  )
                else if (_podeCorrigir(usuario))
                  AppActionBar(
                    children: [
                      BotaoCorrigir(
                        onPressed: () => setState(() => _soLeitura = false),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
