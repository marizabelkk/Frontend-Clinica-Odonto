import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/api_date.dart';
import '../../../core/utils/paciente_formato.dart';
import '../../../models/ficha_semiologia_model.dart';
import '../../../models/paciente_model.dart';
import '../../../models/prontuario_model.dart';
import '../../../models/usuario_model.dart';
import '../../../ui/components/components.dart';
import '../../../ui/shell/app_headers.dart';
import '../../../view_models/atendimento_view_model.dart';
import '../../../view_models/autenticacao_view_model.dart';
import '../../../view_models/paciente_view_model.dart';
import '../../../view_models/semiologia_view_model.dart';
import '../../../widgets/botao_alternar_tema.dart';
import '../../atendimentos/iniciar_atendimento_view.dart';
import '../../atendimentos/semiologia/formulario_semiologia_view.dart';
import '../../odontograma/odontograma_view.dart';
import '../cadastrar_paciente_view.dart';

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
  static const _abaAvaliacao = 1;
  static const _abaAtendimentos = 2;

  late final _abas = TabController(length: 4, vsync: this);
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

  Future<void> _recarregar() =>
      context.read<PacienteViewModel>().loadProntuario(widget.pacienteId);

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
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Confirmar exclusão'),
          content: Text('Tem certeza que você quer excluir? $descricao'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            AppDangerButton.filled(
              label: 'Excluir',
              onPressed: () => Navigator.pop(dialogContext, true),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _excluir(Map<String, dynamic> item) async {
    final status = item.statusFicha;
    final fichaId = item.fichaId;
    final atendimentoId = item.atendimentoId;
    if (status == StatusFicha.rascunho && fichaId != null) {
      final confirmou = await _confirmarExclusao(
        'Se for a única ficha, o atendimento e os registros vinculados também serão removidos permanentemente.',
      );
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
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    margem,
                    expanded ? margem : AppSpacing.sm,
                    margem,
                    margem,
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppSpacing.maxContentWidth,
                      ),
                      child: _estado(model, prontuario),
                    ),
                  ),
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
    final usuario = context.watch<AutenticacaoViewModel>().usuario;
    final perfil = usuario?.perfil;
    final professor = perfil == PerfilUsuario.professor;
    final aluno = perfil == PerfilUsuario.aluno;
    final revisor = professor || perfil == PerfilUsuario.admin;
    final paciente = prontuario.paciente;
    // Rascunho é só do aluno: o professor vê o que foi enviado.
    final atendimentos = professor
        ? prontuario.atendimentos
              .where((item) => item.statusFicha != StatusFicha.rascunho)
              .toList()
        : prontuario.atendimentos;
    final avaliacoes = atendimentos.where((item) => item.ehSemiologia).toList();

    Widget linhas(
      List<Map<String, dynamic>> itens, {
      required bool avaliacao,
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, item) in itens.indexed) ...[
          if (i > 0) const Divider(),
          Builder(
            builder: (context) {
              final meu = usuario?.id != null && item.alunoId == usuario!.id;
              return _LinhaAtendimento(
                item: item,
                avaliacao: avaliacao,
                podeGerenciar: aluno && meu,
                podeVer:
                    revisor || item.statusFicha == StatusFicha.aprovada || meu,
                onAbrir: ({required editar}) =>
                    _abrirFicha(paciente, item, editar: editar),
                onExcluir: () => _excluir(item),
              );
            },
          ),
        ],
      ],
    );

    Widget cartao({
      required String titulo,
      required List<Map<String, dynamic>> itens,
      required bool avaliacao,
      String verMais = '',
      VoidCallback? onVerMais,
      Widget? botao,
    }) => AppCard(
      title: titulo,
      actionLabel: verMais,
      onAction: onVerMais,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (itens.isEmpty)
            AppEmptyState(
              icon: Icons.assignment_outlined,
              title: avaliacao
                  ? 'Nenhuma avaliação de Semiologia'
                  : 'Nenhum atendimento',
              message: avaliacao
                  ? 'As avaliações iniciais deste paciente aparecem aqui.'
                  : 'Os atendimentos registrados aparecem aqui.',
            )
          else
            linhas(itens, avaliacao: avaliacao),
          if (botao != null) ...[
            const Divider(),
            Padding(padding: const EdgeInsets.all(AppSpacing.lg), child: botao),
          ],
        ],
      ),
    );

    final novoAtendimento = aluno
        ? OutlinedButton.icon(
            onPressed: () => _novoAtendimento(paciente),
            icon: const Icon(Icons.add, size: 20),
            label: const Text('Novo atendimento'),
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CartaoPaciente(
          prontuario: prontuario,
          onEditar: professor ? null : () => _editarPaciente(paciente),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppTabBar(
          controller: _abas,
          tabs: const [
            AppTab.icon(
              'Resumo',
              icon: Icons.view_agenda_outlined,
              activeIcon: Icons.view_agenda,
            ),
            AppTab.icon(
              'Avaliação inicial',
              icon: Icons.assignment_outlined,
              activeIcon: Icons.assignment,
            ),
            AppTab.icon(
              'Atendimentos',
              icon: Icons.medical_services_outlined,
              activeIcon: Icons.medical_services,
            ),
            AppTab.icon(
              'Odontogramas',
              icon: Icons.window_outlined,
              activeIcon: Icons.window,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        ...switch (_abas.index) {
          _abaAvaliacao => [
            cartao(
              titulo: 'Avaliações de Semiologia',
              itens: avaliacoes,
              avaliacao: true,
              botao: aluno
                  ? OutlinedButton.icon(
                      onPressed: _abrindoAvaliacao
                          ? null
                          : () => _novaAvaliacao(paciente),
                      icon: const Icon(Icons.add, size: 20),
                      label: const Text('Nova avaliação inicial'),
                    )
                  : null,
            ),
          ],
          _abaAtendimentos => [
            cartao(
              titulo: 'Histórico de atendimentos',
              itens: atendimentos,
              avaliacao: false,
              botao: novoAtendimento,
            ),
          ],
          0 => [
            _ResumoClinico(prontuario: prontuario, onAtualizar: _recarregar),
            const SizedBox(height: AppSpacing.lg),
            cartao(
              titulo: 'Avaliação inicial (Semiologia)',
              itens: avaliacoes.take(1).toList(),
              avaliacao: true,
              verMais: 'Ver todas',
              onVerMais: () => _abas.animateTo(_abaAvaliacao),
            ),
            const SizedBox(height: AppSpacing.lg),
            cartao(
              titulo: 'Histórico de atendimentos',
              itens: atendimentos.take(4).toList(),
              avaliacao: false,
              verMais: 'Ver todos',
              onVerMais: () => _abas.animateTo(_abaAtendimentos),
              botao: novoAtendimento,
            ),
            const SizedBox(height: AppSpacing.lg),
            const AppNotice(
              title: 'Informações confidenciais',
              message: 'Acesso restrito a alunos e professores autorizados.',
            ),
          ],
          _ => [_odontogramas(paciente, pode: aluno || revisor)],
        },
      ],
    );
  }

  Widget _odontogramas(PacienteModel paciente, {required bool pode}) {
    final id = paciente.prontuarioId;
    final secundario = Theme.of(
      context,
    ).textTheme.bodyMedium!.copyWith(color: context.brand.textSecondary);
    return AppCard(
      title: 'Odontogramas',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            id == null
                ? 'Odontograma indisponível para este paciente.'
                : 'Consulte o mapa odontológico e os registros vinculados ao prontuário.',
            style: secundario,
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: pode && id != null
                ? () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => OdontogramaView(
                        prontuarioId: id,
                        pacienteNome: paciente.nomeCompleto,
                      ),
                    ),
                  )
                : null,
            icon: const Icon(Icons.grid_view_rounded, size: 20),
            label: const Text('Abrir odontograma'),
          ),
        ],
      ),
    );
  }
}
