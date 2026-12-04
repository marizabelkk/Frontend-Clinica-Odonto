import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/paciente_formato.dart';
import '../../models/ficha_semiologia_model.dart';
import '../../models/paciente_model.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_headers.dart';
import '../../ui/shell/botao_alternar_tema.dart';
import '../../view_models/atendimento_view_model.dart';
import '../pacientes/prontuario/prontuario_view.dart';
import 'rascunho_existente.dart';
import 'semiologia/formulario_semiologia_view.dart';

class IniciarAtendimentoView extends StatefulWidget {
  const IniciarAtendimentoView({
    required this.paciente,
    required this.prontuarioId,
    super.key,
  });

  final PacienteModel paciente;
  final int? prontuarioId;

  @override
  State<IniciarAtendimentoView> createState() => _IniciarAtendimentoViewState();
}

class _IniciarAtendimentoViewState extends State<IniciarAtendimentoView> {
  /// A mesma largura do Perfil.
  static const _largura = 760.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // O erro pode ser de outro paciente.
      context.read<AtendimentoViewModel>()
        ..clearError()
        ..loadEspecialidades();
    });
  }

  Future<void> _iniciar() async {
    final prontuario = widget.prontuarioId;
    final model = context.read<AtendimentoViewModel>();
    // Um segundo toque criaria outro atendimento.
    if (prontuario == null || model.isLoading) return;

    final rascunho = await model.procurarRascunhoSemiologia(prontuario);
    if (!mounted || model.errorMessage != null) return;
    final int atendimentoId;
    final FichaSemiologiaModel ficha;
    if (rascunho != null) {
      final continuar = await perguntarContinuarRascunho(context, rascunho);
      if (!mounted || !continuar) return;
      atendimentoId = rascunho.atendimento.id;
      ficha = rascunho.ficha;
    } else {
      final nova = await model.startSemiologia(prontuarioId: prontuario);
      final atendimento = model.atendimento;
      if (!mounted || nova == null || atendimento == null) return;
      atendimentoId = atendimento.id;
      ficha = nova;
    }
    final enviou = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => FormularioSemiologiaView(
          paciente: widget.paciente,
          atendimentoId: atendimentoId,
          ficha: ficha,
        ),
      ),
    );
    if (!mounted) return;
    if (enviou != true) {
      showAppSnackBar(context, 'Rascunho salvo em Atendimentos.');
    }
    // Enviada ou não, a ficha já existe: continuar aqui criaria outra.
    // O menu pode já ter fechado esta tela junto com o formulário.
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.of(context).pop();
    }
    await model.loadMyAttendances();
  }

  void _abrirProntuario(int pacienteId) => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => ProntuarioView(pacienteId: pacienteId),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final expanded = context.isExpanded;
    return Scaffold(
      appBar: expanded
          ? const AppTopBar(
              title: 'Novo atendimento',
              parentTitle: 'Atendimentos',
              themeButton: BotaoAlternarTema(),
            )
          : PageHeader(
              title: 'Novo atendimento',
              subtitle: 'Escolha o tipo de atendimento deste paciente.',
              actions: [
                if (!context.isCompact)
                  const BotaoAlternarTema(color: Colors.white),
              ],
            ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(
            expanded ? AppSpacing.pageExpanded : AppSpacing.pageCompact,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _largura),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _cartaoPaciente(),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'Tipos de atendimento',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ..._semiologia(context.watch<AtendimentoViewModel>()),
                  for (final (icone, nome, descricao) in const [
                    (
                      Icons.content_cut,
                      'Cirurgia',
                      'Procedimentos cirúrgicos odontológicos.',
                    ),
                    (
                      Icons.auto_awesome_outlined,
                      'Reabilitação Oral',
                      'Planejamento e reabilitação protética.',
                    ),
                    (
                      Icons.child_care,
                      'Odontopediatria',
                      'Atendimento odontológico infantil.',
                    ),
                  ]) ...[
                    const SizedBox(height: AppSpacing.sm),
                    AppListItem(
                      icon: icone,
                      title: nome,
                      line1: descricao,
                      action: const AppIdChip('Em breve'),
                      asCard: true,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cartaoPaciente() {
    final text = Theme.of(context).textTheme;
    final paciente = widget.paciente;
    final pacienteId = paciente.pacienteId;
    final nome = paciente.nomeCompleto ?? 'Paciente';
    final prontuario = pacienteId == null
        ? null
        : TextButton(
            onPressed: () => _abrirProntuario(pacienteId),
            child: const Text('Ver prontuário'),
          );
    return AppCard(
      child: Row(
        children: [
          AppAvatar(nome, size: AppAvatarSize.large),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nome, style: text.titleLarge),
                if (paciente.cpf != null)
                  Text(
                    'CPF ${mascararCpf(paciente.cpf)}',
                    style: text.bodyMedium!.copyWith(
                      color: context.brand.textSecondary,
                    ),
                  ),
                if (widget.prontuarioId != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppIdChip(
                    'Código: ${formatarProntuario(widget.prontuarioId)}',
                  ),
                ],
                if (context.isCompact) ?prontuario,
              ],
            ),
          ),
          if (!context.isCompact) ?prontuario,
        ],
      ),
    );
  }

  List<Widget> _semiologia(AtendimentoViewModel model) {
    if (model.isLoadingSpecialties) {
      return const [
        AppCard(padding: EdgeInsets.zero, child: AppListSkeleton(itemCount: 1)),
      ];
    }
    final erroLista = model.specialtyErrorMessage;
    if (erroLista != null) {
      return [
        AppErrorState(
          title: 'Não foi possível carregar os tipos de atendimento',
          message: erroLista,
          onRetry: model.loadEspecialidades,
        ),
      ];
    }
    if (model.semiologiaEspecialidadeId == null) {
      return const [
        AppNotice(
          title: 'Semiologia indisponível',
          message:
              'Não há uma especialidade Semiologia ativa. O atendimento não pode ser iniciado.',
        ),
      ];
    }
    final semProntuario = widget.prontuarioId == null;
    final ocupado = model.isLoading;
    final erro = ocupado ? null : model.errorMessage;
    return [
      if (semProntuario) ...[
        const AppNotice(
          title: 'Paciente sem prontuário',
          message:
              'O atendimento não pode ser iniciado porque este paciente não tem um prontuário.',
        ),
        const SizedBox(height: AppSpacing.sm),
      ] else if (erro != null) ...[
        AppErrorState(
          title: 'Não foi possível iniciar o atendimento',
          message: erro,
          onRetry: _iniciar,
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
      AppListItem(
        icon: Icons.health_and_safety_outlined,
        title: 'Semiologia',
        line1: 'Avaliação inicial e registro clínico do paciente.',
        action: ocupado
            ? const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  semanticsLabel: 'Iniciando atendimento',
                ),
              )
            : null,
        onTap: ocupado || semProntuario ? null : _iniciar,
        asCard: true,
      ),
    ];
  }
}
