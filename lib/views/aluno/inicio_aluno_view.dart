import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/atendimento_formato.dart';
import '../../models/atendimento_model.dart';
import '../../models/ficha_semiologia_model.dart';
import '../../models/usuario_model.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_destinations.dart';
import '../../ui/shell/app_headers.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../ui/shell/botao_alternar_tema.dart';
import '../../view_models/atendimento_view_model.dart';
import '../../view_models/semiologia_view_model.dart';
import '../atendimentos/semiologia/formulario_semiologia_view.dart';
import '../atendimentos/widgets/botao_corrigir.dart';
import '../pacientes/cadastrar_paciente_view.dart';
import '../pacientes/prontuario/prontuario_view.dart';

class InicioAlunoView extends StatefulWidget {
  const InicioAlunoView({
    required this.usuario,
    required this.onBuscar,
    super.key,
  });

  final UsuarioModel usuario;

  /// Abre Pacientes com a busca pronta para digitar.
  final VoidCallback onBuscar;

  @override
  State<InicioAlunoView> createState() => _InicioAlunoViewState();
}

class _InicioAlunoViewState extends State<InicioAlunoView>
    with AppTabAware, SingleTickerProviderStateMixin {
  /// Abas de status, na ordem da seção 6.16 do design system.
  static const _abas = [
    (
      api: StatusFicha.rascunho,
      status: FichaStatus.rascunho,
      aba: 'Rascunho',
      numero: 'Rascunhos',
    ),
    (
      api: StatusFicha.aguardandoAprovacao,
      status: FichaStatus.aguardando,
      aba: 'Aguardando aprovação',
      numero: 'Aguardando aprovação',
    ),
    (
      api: StatusFicha.correcaoSolicitada,
      status: FichaStatus.correcao,
      aba: 'Correção solicitada',
      numero: 'Correção solicitada',
    ),
    (
      api: StatusFicha.aprovada,
      status: FichaStatus.aprovada,
      aba: 'Aprovadas',
      numero: 'Aprovadas',
    ),
  ];

  late final _tabs = TabController(length: _abas.length, vsync: this);
  final _listaKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _recarregar();
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  void onTabResumed() => _recarregar();

  Future<void> _recarregar() =>
      context.read<AtendimentoViewModel>().loadMyAttendances();

  void _openPatients() =>
      AppShellScope.of(context).select(AppDestination.pacientes);

  void _createPatient() => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => const CadastrarPacienteView()),
  );

  void _openAttendances() =>
      AppShellScope.of(context).select(AppDestination.atendimentos);

  void _openPatientRecord(MeuAtendimentoModel item) {
    final patientId = item.paciente?.pacienteId;
    if (patientId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível localizar o paciente deste atendimento.',
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProntuarioView(pacienteId: patientId),
      ),
    );
  }

  /// Ficha devolvida abre direto na correção.
  void _abrir(MeuAtendimentoModel item) =>
      item.status == StatusFicha.correcaoSolicitada &&
          item.atendimento.fichaId != null &&
          item.paciente != null
      ? _editFromHome(item)
      : _openPatientRecord(item);

  bool _abrindoFicha = false;

  Future<void> _editFromHome(MeuAtendimentoModel item) async {
    final fichaId = item.atendimento.fichaId;
    final patient = item.paciente;
    if (fichaId == null || patient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Este atendimento ainda não tem ficha para editar.'),
        ),
      );
      return;
    }
    // Um segundo toque abriria a ficha duas vezes.
    if (_abrindoFicha) return;
    _abrindoFicha = true;
    final ficha = await context.read<SemiologiaViewModel>().loadFicha(fichaId);
    _abrindoFicha = false;
    if (!mounted) return;
    if (ficha == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível carregar a ficha para edição.'),
        ),
      );
      return;
    }
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => FormularioSemiologiaView(
          paciente: patient,
          atendimentoId: item.atendimento.id,
          ficha: ficha,
          teacherComment: item.atendimento.comentarioProfessor,
        ),
      ),
    );
    if (mounted && changed == true) {
      context.read<AtendimentoViewModel>().loadMyAttendances();
    }
  }

  /// Os números do computador levam à aba do status.
  void _abrirAba(int index) {
    _tabs.animateTo(index);
    Scrollable.ensureVisible(
      _listaKey.currentContext!,
      duration: const Duration(milliseconds: 300),
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  @override
  Widget build(BuildContext context) {
    final primeiroNome = widget.usuario.nome.split(' ').first;
    final matricula = widget.usuario.matricula;
    final linhaPerfil =
        'Aluno(a) de Odontologia · Matrícula '
        '${matricula?.isNotEmpty == true ? matricula : 'não informada'}';
    final expanded = context.isExpanded, compact = context.isCompact;
    AppSearchField busca({bool floating = false}) => AppSearchField(
      readOnly: true,
      floating: floating,
      onTap: widget.onBuscar,
    );
    return Scaffold(
      appBar: expanded
          ? AppTopBar(
              title: 'Olá, $primeiroNome!',
              search: busca(),
              themeButton: const BotaoAlternarTema(),
            )
          : compact
          ? null
          : PageHeader(
              title: 'Olá, $primeiroNome!',
              subtitle: linhaPerfil,
              actions: const [BotaoAlternarTema(color: Colors.white)],
            ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            if (compact)
              HeroHeader(
                firstName: primeiroNome,
                profileLine: linhaPerfil,
                overlap: busca(floating: true),
              ),
            AppPageBody(
              child: _conteudo(
                context.watch<AtendimentoViewModel>(),
                linhaPerfil,
                busca,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _conteudo(
    AtendimentoViewModel model,
    String linhaPerfil,
    Widget Function() busca,
  ) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (context.isExpanded) ...[
          Text(
            linhaPerfil,
            style: text.bodyMedium!.copyWith(
              color: context.brand.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _numeros(model),
          const SizedBox(height: AppSpacing.xl),
        ] else if (!context.isCompact) ...[
          busca(),
          const SizedBox(height: AppSpacing.xl),
        ],
        const AppNotice(
          title: 'Encontre o paciente primeiro',
          message:
              'Para iniciar um atendimento ou preencher uma ficha de Semiologia, busque o paciente ou cadastre um novo.',
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Acesso rápido', style: text.titleLarge),
        const SizedBox(height: AppSpacing.md),
        _acessoRapido(),
        const SizedBox(height: AppSpacing.xl),
        KeyedSubtree(key: _listaKey, child: _atendimentos(model)),
      ],
    );
  }

  Widget _numeros(AtendimentoViewModel model) {
    final semDados =
        model.myAttendances.isEmpty &&
        (model.isLoadingMine || model.myAttendancesError != null);
    return AppCardGrid(
      children: [
        for (final (i, aba) in _abas.indexed)
          AppKpiCard.status(
            status: aba.status,
            value: semDados ? '—' : '${model.countForStatus(aba.api)}',
            label: aba.numero,
            onTap: () => _abrirAba(i),
          ),
      ],
    );
  }

  Widget _acessoRapido() => AppCardGrid(
    children: [
      AppQuickAction(
        icon: Icons.search,
        title: 'Buscar paciente',
        description: 'Consultar prontuário de um paciente',
        onTap: _openPatients,
      ),
      AppQuickAction(
        icon: Icons.person_add_alt_1_outlined,
        title: 'Cadastrar novo paciente',
        description: 'Adicionar paciente ao sistema',
        onTap: _createPatient,
      ),
      AppQuickAction(
        icon: Icons.medical_services_outlined,
        title: 'Novo atendimento',
        description: 'Iniciar atendimento para um paciente',
        onTap: _openPatients,
      ),
      AppQuickAction(
        icon: Icons.assignment_outlined,
        title: 'Minhas fichas',
        description: 'Rascunhos e correções',
        onTap: _openAttendances,
      ),
    ],
  );

  Widget _atendimentos(AtendimentoViewModel model) {
    final aba = _abas[_tabs.index];
    final itens = model.myAttendances
        .where((item) => item.status == aba.api)
        .take(5)
        .toList();
    final erro = model.isLoadingMine ? null : model.myAttendancesError;
    final conteudo = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTabBar(
          controller: _tabs,
          tabs: [
            for (final a in _abas)
              AppTab.status(
                a.aba,
                a.status,
                count: model.countForStatus(a.api),
              ),
          ],
        ),
        if (erro != null)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AppErrorState(title: erro, onRetry: _recarregar),
          ),
        if (model.isLoadingMine && itens.isEmpty)
          const AppListSkeleton(itemCount: 2)
        else if (itens.isNotEmpty)
          _lista(itens, aba.status)
        else if (erro == null)
          const AppEmptyState(
            icon: Icons.assignment_outlined,
            title: 'Nenhum atendimento nesta etapa.',
          ),
      ],
    );
    return AppCard(
      title: 'Meus atendimentos',
      onAction: _openAttendances,
      padding: EdgeInsets.zero,
      child: conteudo,
    );
  }

  static String _nome(MeuAtendimentoModel item) =>
      item.paciente?.nomeCompleto ?? 'Atendimento #${item.atendimento.id}';

  Widget? _corrigir(MeuAtendimentoModel item) =>
      item.status == StatusFicha.correcaoSolicitada
      ? BotaoCorrigir(onPressed: () => _editFromHome(item))
      : null;

  Widget? _editar(MeuAtendimentoModel item) =>
      item.status == StatusFicha.rascunho
      ? IconButton(
          tooltip: 'Editar ficha',
          onPressed: () => _editFromHome(item),
          icon: const Icon(Icons.edit_outlined, size: 20),
        )
      : null;

  Widget _lista(List<MeuAtendimentoModel> itens, FichaStatus status) =>
      AppDataTable<MeuAtendimentoModel>(
        items: itens,
        minTableWidth: 720,
        embedded: true,
        onRowTap: _abrir,
        columns: [
          AppDataColumn(
            label: 'Paciente',
            flex: 4,
            cell: (_, item) => AppNameCell(_nome(item)),
          ),
          AppDataColumn(
            label: 'Tipo de ficha',
            flex: 3,
            cell: (_, item) => Text(tipoAtendimento(item)),
          ),
          AppDataColumn(
            label: 'Data',
            flex: 3,
            cell: (_, item) => Text(dataAtendimento(item)),
          ),
          AppDataColumn(
            label: 'Status',
            flex: 4,
            cell: (_, item) => AppStatusCell(
              status,
              subtitle: item.atendimento.ultimaDecisao?.porQuem,
            ),
          ),
          AppDataColumn(
            label: 'Ação',
            flex: 3,
            alignEnd: true,
            cell: (_, item) =>
                _corrigir(item) ?? _editar(item) ?? const SizedBox.shrink(),
          ),
        ],
        listItemBuilder: (_, item) => AppListItem(
          title: _nome(item),
          line1: tipoAtendimento(item),
          line2: [
            dataAtendimento(item),
            ?item.atendimento.ultimaDecisao?.resumo,
          ].join('\n'),
          status: status,
          action: _editar(item),
          textAction: _corrigir(item),
          onTap: () => _abrir(item),
        ),
      );
}
