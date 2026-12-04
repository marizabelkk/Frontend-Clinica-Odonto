import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/aluno_inativo.dart';
import '../../../core/utils/api_date.dart';
import '../../../core/utils/historico_ficha.dart';
import '../../../core/utils/paciente_formato.dart';
import '../../../core/utils/status_ficha.dart';
import '../../../models/decisao_ficha_model.dart';
import '../../../models/ficha_semiologia_model.dart';
import '../../../models/paciente_model.dart';
import '../../../models/prontuario_model.dart';
import '../../../models/usuario_model.dart';
import '../../../ui/components/components.dart';
import '../../../ui/shell/app_headers.dart';
import '../../../ui/shell/botao_alternar_tema.dart';
import '../../../view_models/atendimento_view_model.dart';
import '../../../view_models/autenticacao_view_model.dart';
import '../../../view_models/documentos_view_model.dart';
import '../../../view_models/paciente_view_model.dart';
import '../../../view_models/semiologia_view_model.dart';
import '../../atendimentos/cancelar_envio.dart';
import '../../atendimentos/widgets/botao_corrigir.dart';
import '../../atendimentos/iniciar_atendimento_view.dart';
import '../../atendimentos/rascunho_existente.dart';
import '../../atendimentos/semiologia/formulario_semiologia_view.dart';
import '../../odontograma/odontograma_view.dart';
import '../cadastrar_paciente_view.dart';
import '../documentos/documentos_prontuario.dart';
import '../clinico/blocos_clinicos.dart';

part 'widgets/abas_prontuario.dart';
part 'widgets/cartao_atendimentos.dart';
part 'widgets/cartao_odontogramas.dart';
part 'widgets/cartao_paciente.dart';
part 'widgets/linha_atendimento.dart';
part 'widgets/resumo_clinico.dart';

class ProntuarioView extends StatefulWidget {
  const ProntuarioView({required this.pacienteId, super.key});

  final int pacienteId;

  @override
  State<ProntuarioView> createState() => _ProntuarioViewState();
}

class _ProntuarioViewState extends State<ProntuarioView>
    with SingleTickerProviderStateMixin {
  late final _abas = TabController(length: 5, vsync: this);
  bool _abrindoAvaliacao = false;

  @override
  void initState() {
    super.initState();
    _abas.addListener(() {
      if (!_abas.indexIsChanging) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _recarregar();
    });
  }

  @override
  void dispose() {
    _abas.dispose();
    super.dispose();
  }

  Future<void> _recarregar() async {
    final pacientes = context.read<PacienteViewModel>();
    final documentos = context.read<DocumentosViewModel>();
    await pacientes.loadProntuario(widget.pacienteId);
    final prontuario = pacientes.prontuario;
    // Os documentos carregam à parte: uma falha neles não esconde o resto.
    if (prontuario != null && prontuario.pacienteId == widget.pacienteId) {
      unawaited(documentos.load(prontuario.id));
    }
  }

  Future<void> _aoMudarClinico() async {
    final atualizou = await context
        .read<PacienteViewModel>()
        .atualizarProntuario(widget.pacienteId);
    if (!atualizou && mounted) {
      showAppSnackBar(context, 'Foi salvo, mas a lista não atualizou.');
    }
  }

  // -------------------------------------------------------------------------
  // Ações
  // -------------------------------------------------------------------------

  Future<void> _abrirFicha(
    PacienteModel paciente,
    Map<String, dynamic> item, {
    required bool editar,
  }) async {
    final fichaId = item.fichaId;
    final atendimentoId = item.atendimentoId;
    final status = item.statusFicha;
    final editavel =
        status == StatusFicha.rascunho ||
        status == StatusFicha.correcaoSolicitada;
    if (fichaId == null || atendimentoId == null || (editar && !editavel)) {
      showAppSnackBar(
        context,
        'Esta ficha não está disponível para esta ação.',
      );
      return;
    }
    final semiologia = context.read<SemiologiaViewModel>();
    final ficha = await semiologia.loadFicha(fichaId);
    if (!mounted) return;
    if (ficha == null) {
      showAppSnackBar(
        context,
        semiologia.errorMessage ?? 'Não foi possível abrir a ficha.',
      );
      return;
    }
    await _abrirFormulario(
      FormularioSemiologiaView(
        paciente: paciente,
        atendimentoId: atendimentoId,
        ficha: ficha,
        readOnly: !editar,
        teacherComment: item['observacao_correcao'] as String?,
      ),
    );
  }

  /// [nova]: o atendimento acabou de ser criado e precisa aparecer na lista,
  /// mesmo que a ficha não seja enviada.
  Future<void> _abrirFormulario(
    FormularioSemiologiaView formulario, {
    bool nova = false,
  }) async {
    final atendimentos = context.read<AtendimentoViewModel>();
    final mudou = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute<bool>(builder: (_) => formulario));
    if (!mounted || (mudou != true && !nova)) return;
    await _recarregar();
    if (mudou != true) return;
    await atendimentos.loadMyAttendances();
  }

  Future<void> _editarPaciente(PacienteModel paciente) async {
    final atualizado = await Navigator.of(context).push<PacienteModel>(
      MaterialPageRoute<PacienteModel>(
        builder: (_) => CadastrarPacienteView(paciente: paciente),
      ),
    );
    if (atualizado == null || !mounted) return;
    await _recarregar();
    if (!mounted) return;
    showAppSnackBar(context, 'Cadastro atualizado.');
  }

  Future<bool> _confirmarExclusao(String descricao) async =>
      await showAppConfirm(
        context,
        title: 'Confirmar exclusão',
        message: 'Tem certeza que você quer excluir? $descricao',
        confirmLabel: 'Excluir',
      );

  Future<void> _cancelarEnvio(Map<String, dynamic> item) async {
    final fichaId = item.fichaId;
    if (fichaId == null) return;
    if (await cancelarEnvio(context, fichaId) && mounted) await _recarregar();
  }

  Future<void> _excluir(Map<String, dynamic> item) async {
    final status = item.statusFicha;
    final fichaId = item.fichaId;
    final atendimentoId = item.atendimentoId;
    if (status == StatusFicha.rascunho && fichaId != null) {
      final confirmou = await _confirmarExclusao(avisoExclusaoRascunho);
      if (!confirmou || !mounted) return;
      final semiologia = context.read<SemiologiaViewModel>();
      final excluiu = await semiologia.deleteDraft(
        fichaId: fichaId,
        status: status!,
      );
      if (!mounted) return;
      if (!excluiu) {
        showAppSnackBar(
          context,
          semiologia.errorMessage ?? 'Não foi possível excluir.',
        );
        return;
      }
    } else if (fichaId == null && atendimentoId != null) {
      final confirmou = await _confirmarExclusao(
        'O atendimento será removido permanentemente.',
      );
      if (!confirmou || !mounted) return;
      final erro = await context.read<AtendimentoViewModel>().deleteAttendance(
        atendimentoId,
      );
      if (!mounted) return;
      if (erro != null) {
        showAppSnackBar(context, erro);
        return;
      }
    } else {
      return;
    }
    await _recarregar();
  }

  Future<void> _novoAtendimento(PacienteModel paciente) async {
    final id = paciente.prontuarioId;
    if (id == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            IniciarAtendimentoView(paciente: paciente, prontuarioId: id),
      ),
    );
    if (mounted) await _recarregar();
  }

  Future<void> _novaAvaliacao(PacienteModel paciente) async {
    final id = paciente.prontuarioId;
    // Um segundo toque criaria outro atendimento.
    if (id == null || _abrindoAvaliacao) return;
    setState(() => _abrindoAvaliacao = true);
    final model = context.read<AtendimentoViewModel>();
    await model.loadEspecialidades();
    if (!mounted) return;
    final rascunho = await model.procurarRascunhoSemiologia(id);
    if (!mounted) return;
    if (rascunho != null || model.errorMessage != null) {
      setState(() => _abrindoAvaliacao = false);
      if (rascunho == null) {
        showAppSnackBar(context, model.errorMessage!);
      } else if (await perguntarContinuarRascunho(context, rascunho) &&
          mounted) {
        await _abrirFormulario(
          FormularioSemiologiaView(
            paciente: paciente,
            atendimentoId: rascunho.atendimento.id,
            ficha: rascunho.ficha,
          ),
          nova: true,
        );
      }
      return;
    }
    final ficha = await model.startSemiologia(prontuarioId: id);
    if (!mounted) return;
    setState(() => _abrindoAvaliacao = false);
    final atendimento = model.atendimento;
    if (ficha == null || atendimento == null) {
      showAppSnackBar(
        context,
        model.errorMessage ??
            model.specialtyErrorMessage ??
            'Não foi possível iniciar a avaliação de Semiologia.',
      );
      return;
    }
    await _abrirFormulario(
      FormularioSemiologiaView(
        paciente: paciente,
        atendimentoId: atendimento.id,
        ficha: ficha,
      ),
      nova: true,
    );
  }

  // -------------------------------------------------------------------------
  // Tela
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final model = context.watch<PacienteViewModel>();
    final recebido = model.prontuario;
    // Nunca mostra o prontuário de outro paciente enquanto este carrega.
    final prontuario =
        !model.isLoading && recebido?.pacienteId == widget.pacienteId
        ? recebido
        : null;
    final expanded = context.isExpanded;
    final margem = expanded ? AppSpacing.pageExpanded : AppSpacing.pageCompact;
    return Scaffold(
      appBar: expanded
          ? AppTopBar(
              title:
                  prontuario?.paciente.nomeCompleto ?? 'Prontuário do paciente',
              parentTitle: 'Pacientes',
              themeButton: const BotaoAlternarTema(),
            )
          : PageHeader(
              title: 'Prontuário do paciente',
              actions: [
                if (!context.isCompact)
                  const BotaoAlternarTema(color: Colors.white),
              ],
            ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: _recarregar,
          notificationPredicate: (aviso) =>
              context.isCompact && aviso.depth == 0,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Stack(
              children: [
                // Base do cabeçalho, por baixo do cartão do paciente.
                if (!expanded)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: AppSpacing.xxxl,
                    child: ColoredBox(color: context.brand.navy),
                  ),
                AppPageBody(
                  padding: EdgeInsets.fromLTRB(
                    margem,
                    expanded ? margem : AppSpacing.sm,
                    margem,
                    margem,
                  ),
                  child: _estado(model, prontuario),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _estado(PacienteViewModel model, ProntuarioModel? prontuario) {
    final erro = model.isLoading ? null : model.errorMessage;
    if (erro != null) {
      return AppCard(
        child: AppErrorState(
          title: 'Não foi possível carregar o prontuário',
          message: erro,
          onRetry: _recarregar,
        ),
      );
    }
    if (prontuario == null) {
      return const AppCard(
        padding: EdgeInsets.zero,
        child: AppListSkeleton(itemCount: 6),
      );
    }
    final paciente = prontuario.paciente;
    return _AbasProntuario(
      prontuario: prontuario,
      abas: _abas,
      onEditar: () => _editarPaciente(paciente),
      onAtualizar: _recarregar,
      onMudarClinico: _aoMudarClinico,
      onNovoAtendimento: () => _novoAtendimento(paciente),
      onNovaAvaliacao: _abrindoAvaliacao
          ? null
          : () => _novaAvaliacao(paciente),
      onAbrirFicha: (item, {required editar}) =>
          _abrirFicha(paciente, item, editar: editar),
      onExcluir: _excluir,
      onCancelarEnvio: _cancelarEnvio,
    );
  }
}
