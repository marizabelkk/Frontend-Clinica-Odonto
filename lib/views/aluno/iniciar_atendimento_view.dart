import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/paciente_model.dart';
import '../../view_models/atendimento_view_model.dart';
import '../../widgets/navegacao_inferior_aluno.dart';
import '../atendimentos/meus_atendimentos_view.dart';
import '../atendimentos/semiologia/formulario_semiologia_view.dart';
import '../pacientes/prontuario/prontuario_view.dart';

// ---------------------------------------------------------------------------
// Paleta (mesmas cores da tela inicial do aluno)
// ---------------------------------------------------------------------------

class _Paleta {
  const _Paleta(this.dark);
  final bool dark;

  Color get page => dark ? const Color(0xFF071426) : const Color(0xFFF7F8FA);
  Color get card => dark ? const Color(0xFF101E32) : Colors.white;
  Color get line => dark ? const Color(0xFF263A56) : const Color(0xFFE1E5EB);
  Color get foreground =>
      dark ? const Color(0xFFF3F6FC) : const Color(0xFF102B53);
  Color get muted => dark ? const Color(0xFFB9C7DD) : const Color(0xFF52647E);
  Color get heading => dark ? const Color(0xFFF3F6FC) : AppTheme.navy;
  Color get link => dark ? const Color(0xFF9DBBFF) : const Color(0xFF1D4ED8);
  Color get softFill =>
      dark ? const Color(0xFF16304F) : const Color(0xFFE4ECFB);
  Color get softBox => dark ? const Color(0xFF12233A) : const Color(0xFFEEF3FC);
  Color get accent => dark ? AppTheme.gold : AppTheme.navy;
  Color get success => dark ? const Color(0xFF5BD18A) : const Color(0xFF16813A);
  Color get successFill =>
      dark ? const Color(0xFF0F2E25) : const Color(0xFFF0F8F2);
  Color get error => const Color(0xFFD92332);

  List<BoxShadow>? get shadow => dark
      ? null
      : [
          BoxShadow(
            color: const Color(0xFF102B53).withValues(alpha: .05),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ];
}

// ---------------------------------------------------------------------------
// Tela
// ---------------------------------------------------------------------------

class IniciarAtendimentoView extends StatefulWidget {
  const IniciarAtendimentoView({
    required this.paciente,
    required this.prontuarioId,
    this.semiologiaConcluida = false,
    this.semiologiaDetalhe,
    super.key,
  });

  final PacienteModel paciente;
  final int? prontuarioId;

  /// Quando `true`, o card de Semiologia aparece como "Concluída".
  final bool semiologiaConcluida;

  /// Texto extra do card concluído, ex.: "Realizada em 24/08/2026 por Prof. Carlos Souza."
  final String? semiologiaDetalhe;

  @override
  State<IniciarAtendimentoView> createState() => _IniciarAtendimentoViewState();
}

class _IniciarAtendimentoViewState extends State<IniciarAtendimentoView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AtendimentoViewModel>().loadEspecialidades();
    });
  }

  Future<void> _start(BuildContext context) async {
    final prontuario = widget.prontuarioId;
    if (prontuario == null) return;

    final viewModel = context.read<AtendimentoViewModel>();
    final ficha = await viewModel.startSemiologia(prontuarioId: prontuario);
    if (!context.mounted || ficha == null || viewModel.atendimento == null) {
      return;
    }
    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => FormularioSemiologiaView(
          paciente: widget.paciente,
          atendimentoId: viewModel.atendimento!.id,
          ficha: ficha,
        ),
      ),
    );
    if (submitted == true && context.mounted) {
      await viewModel.loadMyAttendances();
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  VoidCallback? get _openRecord {
    final id = widget.paciente.pacienteId;
    if (id == null) return null;
    return () => Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => ProntuarioView(pacienteId: id),
          ),
        );
  }

  void _soon(String nome) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('$nome será disponibilizada em breve.')),
      );
  }

  void _onNavigate(int index) {
    final nav = Navigator.of(context);
    switch (index) {
      case 0: // Início
        nav.popUntil((route) => route.isFirst);
      case 1: // Pacientes (tela anterior)
        nav.maybePop();
      case 2: // Atendimentos
        nav.push<void>(
          MaterialPageRoute<void>(builder: (_) => const MeusAtendimentosView()),
        );
      case 3: // Perfil: precisa do usuário logado, que fica na tela inicial
        nav.popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _Paleta(Theme.of(context).brightness == Brightness.dark);
    final topInset = MediaQuery.paddingOf(context).top;
    final compact = MediaQuery.sizeOf(context).width < 600;
    final horizontal = compact ? 16.0 : 28.0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: p.page,
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 28),
                child: Stack(
                  children: [
                    // Fundo azul com a imagem da marca
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: topInset + (compact ? 176 : 184),
                      child: _HeaderBackground(dark: p.dark),
                    ),
                    // Ícone decorativo do header
                    Positioned(
                      top: topInset + 44,
                      right: compact ? 10 : 48,
                      child: IgnorePointer(
                        child: Icon(
                          Icons.assignment_outlined,
                          size: compact ? 112 : 140,
                          color: Colors.white.withValues(alpha: .10),
                        ),
                      ),
                    ),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            horizontal,
                            topInset,
                            horizontal,
                            0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _HeaderBar(
                                onBack: () => Navigator.of(context).maybePop(),
                              ),
                              const SizedBox(height: 4),
                              Padding(
                                padding: EdgeInsets.only(
                                  right: compact ? 84 : 160,
                                ),
                                child: Text(
                                  'Selecione o tipo de atendimento que será realizado para este paciente.',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: .92),
                                    fontSize: 15,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 22),
                              _PatientCard(
                                paciente: widget.paciente,
                                prontuarioId: widget.prontuarioId,
                                p: p,
                                onOpenRecord: _openRecord,
                              ),
                              const SizedBox(height: 26),
                              Text(
                                'Tipos de atendimento',
                                style: TextStyle(
                                  color: p.heading,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -.4,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Escolha a especialidade do atendimento que será realizado.',
                                style: TextStyle(color: p.muted, fontSize: 13.5),
                              ),
                              const SizedBox(height: 14),
                              if (widget.semiologiaConcluida) ...[
                                _InfoBox(
                                  p: p,
                                  text:
                                      'A avaliação inicial de Semiologia já foi concluída para este paciente. Agora você pode registrar novos atendimentos.',
                                ),
                                const SizedBox(height: 12),
                              ],
                              _semiologia(p),
                              const SizedBox(height: 12),
                              _SpecialtyCard(
                                p: p,
                                icon: Icons.content_cut,
                                title: 'Cirurgia',
                                description:
                                    'Procedimentos cirúrgicos odontológicos.',
                                status: _CardStatus.soon,
                                onTap: () => _soon('Cirurgia'),
                              ),
                              const SizedBox(height: 12),
                              _SpecialtyCard(
                                p: p,
                                icon: Icons.auto_awesome,
                                title: 'Reabilitação Oral',
                                description:
                                    'Planejamento e reabilitação protética.',
                                status: _CardStatus.soon,
                                onTap: () => _soon('Reabilitação Oral'),
                              ),
                              const SizedBox(height: 12),
                              _SpecialtyCard(
                                p: p,
                                icon: Icons.child_care,
                                title: 'Odontopediatria',
                                description:
                                    'Atendimento odontológico infantil.',
                                status: _CardStatus.soon,
                                onTap: () => _soon('Odontopediatria'),
                              ),
                              const SizedBox(height: 16),
                              _InfoBox(
                                p: p,
                                text:
                                    'As especialidades Cirurgia, Reabilitação Oral e Odontopediatria serão disponibilizadas em breve.\nAtualmente, o sistema permite o registro apenas dos atendimentos de Semiologia (avaliação inicial).',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            NavegacaoInferiorAluno(
              currentIndex: 1,
              onDestinationSelected: _onNavigate,
            ),
          ],
        ),
      ),
    );
  }

  Widget _semiologia(_Paleta p) {
    return Consumer<AtendimentoViewModel>(
      builder: (context, model, _) {
        if (model.isLoadingSpecialties) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (model.specialtyErrorMessage != null) {
          return _MessageCard(
            p: p,
            icon: Icons.cloud_off_outlined,
            title: 'Não foi possível consultar especialidades.',
            message: model.specialtyErrorMessage!,
            trailing: IconButton(
              tooltip: 'Tentar novamente',
              onPressed: model.loadEspecialidades,
              icon: Icon(Icons.refresh, color: p.link),
            ),
          );
        }
        if (model.errorMessage != null) {
          return _MessageCard(
            p: p,
            icon: Icons.error_outline,
            title: 'Não foi possível iniciar o atendimento.',
            message: model.errorMessage!,
          );
        }
        if (model.semiologiaEspecialidadeId == null) {
          return _InfoBox(
            p: p,
            text:
                'A API não retornou uma especialidade ativa chamada Semiologia. O atendimento não pode ser iniciado.',
          );
        }

        if (widget.semiologiaConcluida) {
          return _SpecialtyCard(
            p: p,
            icon: Icons.health_and_safety_outlined,
            title: 'Semiologia',
            description: 'Avaliação inicial concluída.',
            detail: widget.semiologiaDetalhe,
            status: _CardStatus.completed,
            onTap: _openRecord,
          );
        }

        return _SpecialtyCard(
          p: p,
          icon: Icons.health_and_safety_outlined,
          title: 'Semiologia',
          description: 'Avaliação inicial e registro clínico do paciente.',
          status: _CardStatus.available,
          loading: model.isLoading,
          onTap: model.isLoading || widget.prontuarioId == null
              ? null
              : () => _start(context),
        );
      },
    );
  }
}

String _initials(String? name) {
  final parts = (name ?? 'Paciente')
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  return parts.length > 1
      ? '${parts.first[0]}${parts.last[0]}'.toUpperCase()
      : parts.first[0].toUpperCase();
}

// ---------------------------------------------------------------------------
// Header
// ---------------------------------------------------------------------------

class _HeaderBackground extends StatelessWidget {
  const _HeaderBackground({required this.dark});
  final bool dark;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/brand_background.png',
              fit: BoxFit.cover,
            ),
            ColoredBox(
              color: const Color(0xFF05285A)
                  .withValues(alpha: dark ? .78 : .74),
            ),
          ],
        ),
      );
}

class _HeaderBar extends StatelessWidget {
  const _HeaderBar({required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 56,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onBack,
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.only(left: 0, right: 10),
                ),
                icon: const Icon(Icons.chevron_left_rounded, size: 30),
                label: const Text(
                  'Voltar',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const Text(
              'Novo atendimento',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
}

// ---------------------------------------------------------------------------
// Card do paciente
// ---------------------------------------------------------------------------

class _PatientCard extends StatelessWidget {
  const _PatientCard({
    required this.paciente,
    required this.prontuarioId,
    required this.p,
    this.onOpenRecord,
  });

  final PacienteModel paciente;
  final int? prontuarioId;
  final _Paleta p;
  final VoidCallback? onOpenRecord;

  @override
  Widget build(BuildContext context) {
    final infoStyle = TextStyle(color: p.muted, fontSize: 13, height: 1.3);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.line),
        borderRadius: BorderRadius.circular(18),
        boxShadow: p.shadow,
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: p.softFill, shape: BoxShape.circle),
            child: Text(
              _initials(paciente.nomeCompleto),
              style: TextStyle(
                color: p.dark ? const Color(0xFFD5E5FF) : AppTheme.navy,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        paciente.nomeCompleto ?? 'Paciente',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.heading,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (onOpenRecord != null) ...[
                      const SizedBox(width: 8),
                      Material(
                        color: p.softFill,
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          onTap: onOpenRecord,
                          borderRadius: BorderRadius.circular(20),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Ver prontuário',
                                  style: TextStyle(
                                    color: p.link,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Icon(Icons.chevron_right, color: p.link, size: 16),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                if (paciente.cpf != null)
                  Text('CPF: ${paciente.cpf}', style: infoStyle),
                if (prontuarioId != null) ...[
                  const SizedBox(height: 2),
                  Text('Prontuário: $prontuarioId', style: infoStyle),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Cards de especialidade
// ---------------------------------------------------------------------------

enum _CardStatus { available, completed, soon }

class _SpecialtyCard extends StatelessWidget {
  const _SpecialtyCard({
    required this.p,
    required this.icon,
    required this.title,
    required this.description,
    required this.status,
    this.detail,
    this.loading = false,
    this.onTap,
  });

  final _Paleta p;
  final IconData icon;
  final String title;
  final String description;
  final String? detail;
  final _CardStatus status;
  final bool loading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final completed = status == _CardStatus.completed;
    final soon = status == _CardStatus.soon;
    final radius = BorderRadius.circular(16);

    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: radius, boxShadow: p.shadow),
      child: Material(
        color: completed ? p.successFill : p.card,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 16, 8, 16),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: completed ? p.success.withValues(alpha: .35) : p.line,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: completed
                        ? p.success.withValues(alpha: .14)
                        : p.softFill,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 28,
                    color: completed ? p.success : p.accent,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                color: p.heading,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (completed)
                            _Badge(
                              label: 'Concluída',
                              icon: Icons.check_circle,
                              color: p.success,
                              fill: p.success.withValues(alpha: .14),
                            ),
                          if (soon)
                            _Badge(
                              label: 'Em breve',
                              color: p.link,
                              fill: p.softFill,
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: TextStyle(
                          color: p.muted,
                          fontSize: 13.5,
                          height: 1.3,
                        ),
                      ),
                      if (detail != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          detail!,
                          style: TextStyle(
                            color: p.foreground.withValues(alpha: .8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.all(6),
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else
                  Icon(
                    Icons.chevron_right,
                    size: 26,
                    color: soon ? p.muted.withValues(alpha: .6) : p.link,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.color,
    required this.fill,
    this.icon,
  });

  final String label;
  final Color color;
  final Color fill;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
}

// ---------------------------------------------------------------------------
// Avisos
// ---------------------------------------------------------------------------

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.p, required this.text});
  final _Paleta p;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: p.softBox,
          border: Border.all(color: p.line),
          borderRadius: BorderRadius.circular(14),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: AppTheme.gold),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, color: p.link, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          text,
                          style: TextStyle(
                            color: p.muted,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.p,
    required this.icon,
    required this.title,
    required this.message,
    this.trailing,
  });

  final _Paleta p;
  final IconData icon;
  final String title;
  final String message;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
        decoration: BoxDecoration(
          color: p.card,
          border: Border.all(color: p.error.withValues(alpha: .35)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(icon, color: p.error, size: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: p.heading,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    message,
                    style: TextStyle(color: p.muted, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      );
}