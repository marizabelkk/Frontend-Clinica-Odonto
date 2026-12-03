import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/api_date.dart';
import '../../core/utils/paciente_formato.dart';
import '../../models/paciente_model.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_destinations.dart';
import '../../ui/shell/app_headers.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../view_models/autenticacao_view_model.dart';
import '../../view_models/paciente_view_model.dart';
import '../../widgets/botao_alternar_tema.dart';
import '../pacientes/cadastrar_paciente_view.dart';

class InicioRecepcaoView extends StatefulWidget {
  const InicioRecepcaoView({required this.onBuscar, super.key});

  /// Abre Pacientes com a busca pronta para digitar.
  final VoidCallback onBuscar;

  @override
  State<InicioRecepcaoView> createState() => _InicioRecepcaoViewState();
}

class _InicioRecepcaoViewState extends State<InicioRecepcaoView>
    with AppTabAware {
  bool _pediuDados = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Números e tabela só existem no computador.
    if (!context.isExpanded || _pediuDados) return;
    _pediuDados = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _recarregar();
    });
  }

  @override
  void onTabResumed() {
    if (_pediuDados && (ModalRoute.of(context)?.isCurrent ?? true)) {
      _recarregar();
    }
  }

  Future<void> _recarregar() =>
      context.read<PacienteViewModel>().loadPatients();

  void _abrirPacientes() =>
      AppShellScope.of(context).select(AppDestination.pacientes);

  Future<void> _cadastrar() async {
    // O formulário usa o mesmo estado: não pode mostrar o erro da lista.
    context.read<PacienteViewModel>().clearError();
    final criado = await Navigator.of(context).push<PacienteModel>(
      MaterialPageRoute<PacienteModel>(
        builder: (_) => const CadastrarPacienteView(),
      ),
    );
    if (!mounted) return;
    if (criado != null) {
      _abrirPacientes();
    } else if (_pediuDados) {
      await _recarregar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final nome =
        context.watch<AutenticacaoViewModel>().usuario?.nome ?? 'Recepção';
    final primeiroNome = nome.split(' ').first;
    const linhaPerfil = 'Recepção · Gestão de pacientes';
    AppSearchField busca({bool floating = false}) => AppSearchField(
      readOnly: true,
      floating: floating,
      onTap: widget.onBuscar,
    );

    if (context.isExpanded) {
      return Scaffold(
        appBar: AppTopBar(
          title: 'Olá, $primeiroNome!',
          search: busca(),
          themeButton: const BotaoAlternarTema(),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.pageExpanded),
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.maxContentWidth,
              ),
              child: _desktop(context.watch<PacienteViewModel>()),
            ),
          ),
        ),
      );
    }
    final compact = context.isCompact;
    return Scaffold(
      appBar: compact
          ? null
          : PageHeader(
              title: 'Olá, $primeiroNome!',
              subtitle: linhaPerfil,
              actions: const [BotaoAlternarTema(color: Colors.white)],
            ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          if (compact)
            HeroHeader(
              firstName: primeiroNome,
              profileLine: linhaPerfil,
              search: busca(floating: true),
            ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.pageCompact),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!compact) ...[
                  busca(),
                  const SizedBox(height: AppSpacing.xl),
                ],
                _acessoRapido(),
                const SizedBox(height: AppSpacing.xl),
                _aviso,
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const _aviso = AppNotice(
    title: 'Informações clínicas restritas',
    message:
        'A recepção pode manter os dados cadastrais. O acesso às informações clínicas permanece restrito aos perfis autorizados.',
  );

  Widget _acessoRapido() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Acesso rápido', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: AppSpacing.md),
      AppCardGrid(
        children: [
          AppQuickAction(
            icon: Icons.person_search_outlined,
            title: 'Buscar pacientes',
            description: 'Por nome, CPF ou código.',
            onTap: _abrirPacientes,
          ),
          AppQuickAction(
            icon: Icons.person_add_alt_1_outlined,
            title: 'Cadastrar paciente',
            description: 'Crie cadastro e prontuário.',
            onTap: _cadastrar,
          ),
        ],
      ),
    ],
  );

  Widget _desktop(PacienteViewModel model) {
    final pacientes = model.pacientes;
    final carregando = model.isLoading && pacientes.isEmpty;
    final erro = model.errorMessage;
    final semDados = carregando || erro != null;
    final agora = DateTime.now();
    final hoje = pacientes
        .where((p) => DateUtils.isSameDay(p.criadoEm, agora))
        .length;
    final recentes = pacientes.where((p) => p.criadoEm != null).toList()
      ..sort((a, b) => b.criadoEm!.compareTo(a.criadoEm!));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCardGrid(
          children: [
            AppKpiCard(
              icon: Icons.people_outline,
              value: semDados ? '—' : '${pacientes.length}',
              label: 'Pacientes cadastrados',
              onTap: _abrirPacientes,
            ),
            AppKpiCard(
              icon: Icons.today_outlined,
              value: semDados ? '—' : '$hoje',
              label: 'Cadastros hoje',
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        _acessoRapido(),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            Expanded(
              child: Text(
                'Cadastrados recentemente',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            TextButton.icon(
              onPressed: _abrirPacientes,
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.chevron_right, size: 20),
              label: const Text('Ver todos'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (carregando)
          const AppListSkeleton()
        else if (erro != null)
          AppErrorState(
            title: 'Não foi possível carregar os pacientes',
            message: erro,
            onRetry: _recarregar,
          )
        else if (recentes.isEmpty)
          const AppEmptyState(
            icon: Icons.people_outline,
            title: 'Nenhum paciente cadastrado',
          )
        else
          AppDataTable<PacienteModel>(
            items: recentes.take(5).toList(),
            columns: [
              AppDataColumn(
                label: 'Nome',
                flex: 2,
                cell: (_, p) => AppNameCell(p.nomeCompleto ?? 'Paciente'),
              ),
              AppDataColumn(
                label: 'CPF',
                cell: (_, p) => Text(mascararCpf(p.cpf)),
              ),
              AppDataColumn(
                label: 'Prontuário',
                cell: (_, p) => Text(formatarProntuario(p.prontuarioId)),
              ),
              AppDataColumn(
                label: 'Cadastrado em',
                cell: (_, p) => Text(
                  formatarDataHora(p.criadoEm!).replaceFirst(' ', ' · '),
                ),
              ),
            ],
            listItemBuilder: (_, p) =>
                AppListItem(title: p.nomeCompleto ?? 'Paciente'),
          ),
        const SizedBox(height: AppSpacing.xl),
        _aviso,
      ],
    );
  }
}
