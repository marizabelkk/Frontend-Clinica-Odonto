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
import '../../ui/shell/botao_alternar_tema.dart';
import '../../view_models/autenticacao_view_model.dart';
import '../../view_models/paciente_view_model.dart';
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
    if (_pediuDados) return;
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
    final criado = await Navigator.of(context).push<PacienteModel>(
      MaterialPageRoute<PacienteModel>(
        builder: (_) => const CadastrarPacienteView(),
      ),
    );
    if (mounted && criado != null) _abrirPacientes();
  }

  @override
  Widget build(BuildContext context) {
    final nome =
        context.watch<AutenticacaoViewModel>().usuario?.nome ?? 'Recepção';
    final primeiroNome = nome.split(' ').first;
    const linhaPerfil = 'Recepção · Gestão de pacientes';
    final model = context.watch<PacienteViewModel>();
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
        body: SingleChildScrollView(child: AppPageBody(child: _painel(model))),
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
      body: RefreshIndicator(
        onRefresh: _recarregar,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            if (compact)
              HeroHeader(
                firstName: primeiroNome,
                profileLine: linhaPerfil,
                overlap: busca(floating: true),
              ),
            AppPageBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!compact) ...[
                    busca(),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                  _painel(model),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _aviso = AppNotice(
    title: 'Informações clínicas restritas',
    message:
        'A recepção pode manter os dados cadastrais. O acesso às informações clínicas permanece restrito aos perfis autorizados.',
  );

  Widget _titulo(String texto) =>
      Text(texto, style: Theme.of(context).textTheme.titleLarge);

  /// Números, atalhos, últimos cadastros e o aviso, em qualquer largura.
  Widget _painel(PacienteViewModel model) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _resumoEAtalhos(model),
      const SizedBox(height: AppSpacing.xl),
      _recentes(model),
      const SizedBox(height: AppSpacing.xl),
      _aviso,
    ],
  );

  /// No computador, números e atalhos dividem uma linha de quatro cartões,
  /// cada metade com o seu título. Nas telas menores, ficam um embaixo do
  /// outro, dois cartões por linha.
  Widget _resumoEAtalhos(PacienteViewModel model) {
    final semDados =
        (model.isLoading && model.pacientes.isEmpty) ||
        model.errorMessage != null;
    final hoje = model.pacientes
        .where((p) => DateUtils.isSameDay(p.criadoEm, DateTime.now()))
        .length;
    final numeros = [
      AppKpiCard(
        icon: Icons.people_outline,
        value: semDados ? '—' : '${model.pacientes.length}',
        label: 'Pacientes cadastrados',
        onTap: _abrirPacientes,
      ),
      AppKpiCard(
        icon: Icons.today_outlined,
        value: semDados ? '—' : '$hoje',
        label: 'Cadastros hoje',
      ),
    ];
    final atalhos = [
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
    ];
    if (context.isExpanded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Mesmo espaço entre colunas da grade: cada título fica sobre os
          // seus dois cartões.
          Row(
            spacing: AppSpacing.lg,
            children: [
              Expanded(child: _titulo('Resumo')),
              Expanded(child: _titulo('Acesso rápido')),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppCardGrid(children: [...numeros, ...atalhos]),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _titulo('Resumo'),
        const SizedBox(height: AppSpacing.md),
        AppCardGrid(children: numeros),
        const SizedBox(height: AppSpacing.xl),
        _titulo('Acesso rápido'),
        const SizedBox(height: AppSpacing.md),
        AppCardGrid(children: atalhos),
      ],
    );
  }

  Widget _recentes(PacienteViewModel model) {
    final pacientes = model.pacientes;
    final erro = model.errorMessage;
    final recentes = pacientes.where((p) => p.criadoEm != null).toList()
      ..sort((a, b) => b.criadoEm!.compareTo(a.criadoEm!));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _titulo('Cadastrados recentemente')),
            TextButton.icon(
              onPressed: _abrirPacientes,
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.chevron_right, size: 20),
              label: const Text('Ver todos'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (model.isLoading && pacientes.isEmpty)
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
                cell: (_, p) => Text(formatarDataHora(p.criadoEm!)),
              ),
            ],
            listItemBuilder: (_, p) => AppListItem(
              title: p.nomeCompleto ?? 'Paciente',
              line1: 'Prontuário ${formatarProntuario(p.prontuarioId)}',
              line2: 'Cadastrado em ${formatarDataHora(p.criadoEm!)}',
            ),
          ),
      ],
    );
  }
}
