import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/api_date.dart';
import '../../core/utils/paciente_formato.dart';
import '../../models/atendimento_model.dart';
import '../../models/ficha_semiologia_model.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_headers.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../view_models/atendimento_view_model.dart';
import '../../view_models/semiologia_view_model.dart';
import '../../widgets/botao_alternar_tema.dart';
import '../pacientes/buscar_paciente_view.dart';
import '../pacientes/prontuario/prontuario_view.dart';
import 'semiologia/formulario_semiologia_view.dart';

class MeusAtendimentosView extends StatefulWidget {
  const MeusAtendimentosView({super.key});

  @override
  State<MeusAtendimentosView> createState() => _MeusAtendimentosViewState();
}

class _MeusAtendimentosViewState extends State<MeusAtendimentosView>
    with AppTabAware, SingleTickerProviderStateMixin {
  static const _porVez = 50;

  /// Abas de status, na ordem da seção 6.16; antes delas vem "Todos".
  static const _status = [
    (StatusFicha.rascunho, FichaStatus.rascunho, 'Rascunho'),
    (
      StatusFicha.aguardandoAprovacao,
      FichaStatus.aguardando,
      'Aguardando aprovação',
    ),
    (
      StatusFicha.correcaoSolicitada,
      FichaStatus.correcao,
      'Correção solicitada',
    ),
    (StatusFicha.aprovada, FichaStatus.aprovada, 'Aprovadas'),
  ];

  final _busca = TextEditingController();
  late final _abas = TabController(length: _status.length + 1, vsync: this);
  int _limite = _porVez;
  bool _abrindoFicha = false;

  @override
  void initState() {
    super.initState();
    _abas.addListener(() {
      if (!_abas.indexIsChanging) setState(() => _limite = _porVez);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _recarregar();
    });
  }

  @override
  void onTabResumed() => _recarregar();

  @override
  void dispose() {
    _busca.dispose();
    _abas.dispose();
    super.dispose();
  }

  Future<void> _recarregar() =>
      context.read<AtendimentoViewModel>().loadMyAttendances();

  // -------------------------------------------------------------------------
  // Dados
  // -------------------------------------------------------------------------

  // A lista de pacientes pode falhar; o atendimento já traz o nome.
  static String? _paciente(MeuAtendimentoModel item) =>
      item.paciente?.nomeCompleto ?? item.atendimento.pacienteNome;

  static String _nome(MeuAtendimentoModel item) =>
      _paciente(item) ?? 'Atendimento #${item.atendimento.id}';

  static String _tipo(MeuAtendimentoModel item) =>
      item.atendimento.especialidadeNome ?? 'Atendimento';

  static String _data(MeuAtendimentoModel item) {
    final data = item.atendimento.iniciadoEm;
    return data == null
        ? 'Data não informada'
        : formatarDataHora(data.toLocal());
  }

  static String _prontuario(MeuAtendimentoModel item) =>
      formatarProntuario(item.atendimento.prontuarioId);

  static FichaStatus? _chip(MeuAtendimentoModel item) {
    for (final (api, status, _) in _status) {
      if (api == item.status) return status;
    }
    return null;
  }

  static bool _encontrado(MeuAtendimentoModel item, String texto) {
    final busca = texto.trim().toLowerCase();
    if (busca.isEmpty) return true;
    bool contem(String? valor) => valor?.toLowerCase().contains(busca) ?? false;
    if (contem(_paciente(item)) ||
        contem(item.atendimento.especialidadeNome) ||
        // A hora pode ser digitada com "às", "·" ou só espaço.
        _data(item).toLowerCase().contains(
          busca.replaceFirstMapped(
            RegExp(r'^(\S+/\d{4})\s+(?:às\s+|·\s+)?'),
            (m) => '${m[1]} · ',
          ),
        ) ||
        contem(_prontuario(item)) ||
        item.atendimento.id.toString() == busca) {
      return true;
    }
    // CPF com ou sem pontos.
    final cpf = item.paciente?.cpf;
    if (cpf == null || !RegExp(r'^\d[\d.\-]*$').hasMatch(busca)) return false;
    String numeros(String valor) => valor.replaceAll(RegExp(r'\D'), '');
    return numeros(cpf).contains(numeros(busca));
  }

  // -------------------------------------------------------------------------
  // Ações
  // -------------------------------------------------------------------------

  Future<void> _abrirProntuario(MeuAtendimentoModel item) async {
    final id = item.paciente?.pacienteId ?? item.atendimento.pacienteId;
    if (id == null) {
      showAppSnackBar(
        context,
        'Não foi possível localizar o paciente associado a este prontuário.',
      );
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => ProntuarioView(pacienteId: id)),
    );
    if (mounted) _recarregar();
  }

  Future<void> _abrirFicha(
    MeuAtendimentoModel item, {
    required bool editar,
  }) async {
    final fichaId = item.atendimento.fichaId;
    final paciente = item.paciente;
    if (fichaId == null || paciente == null) {
      showAppSnackBar(
        context,
        !editar
            ? 'Não foi possível localizar a ficha deste atendimento.'
            : fichaId == null
            ? 'Este atendimento ainda não tem ficha para editar.'
            : 'Não foi possível localizar o paciente desta ficha.',
      );
      return;
    }
    // Um segundo toque abriria a ficha duas vezes.
    if (_abrindoFicha) return;
    _abrindoFicha = true;
    final model = context.read<SemiologiaViewModel>();
    final ficha = await model.loadFicha(fichaId);
    _abrindoFicha = false;
    if (!mounted) return;
    if (ficha == null) {
      showAppSnackBar(
        context,
        model.errorMessage ?? 'Não foi possível abrir a ficha.',
      );
      return;
    }
    final mudou = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => FormularioSemiologiaView(
          paciente: paciente,
          atendimentoId: item.atendimento.id,
          ficha: ficha,
          readOnly: !editar,
          teacherComment: item.atendimento.observacaoCorrecao,
        ),
      ),
    );
    if (mounted && editar && mudou == true) _recarregar();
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

  Future<void> _excluirRascunho(MeuAtendimentoModel item) async {
    final fichaId = item.atendimento.fichaId;
    if (fichaId == null) return;
    final confirmou = await _confirmarExclusao(
      'Se for a única ficha, o atendimento e os registros vinculados também serão removidos permanentemente.',
    );
    if (!confirmou || !mounted) return;
    final model = context.read<SemiologiaViewModel>();
    final excluiu = await model.deleteDraft(
      fichaId: fichaId,
      status: StatusFicha.rascunho,
    );
    if (!mounted) return;
    if (excluiu) {
      await _recarregar();
    } else {
      showAppSnackBar(
        context,
        model.errorMessage ?? 'Não foi possível excluir o rascunho.',
      );
    }
  }

  Future<void> _excluirAtendimento(MeuAtendimentoModel item) async {
    final confirmou = await _confirmarExclusao(
      'O atendimento será removido permanentemente.',
    );
    if (!confirmou || !mounted) return;
    final erro = await context.read<AtendimentoViewModel>().deleteAttendance(
      item.atendimento.id,
    );
    if (mounted && erro != null) showAppSnackBar(context, erro);
  }

  void _novoAtendimento() => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) =>
          const BuscarPacienteView(openAttendanceSelectorAfterSelection: true),
    ),
  );

  // -------------------------------------------------------------------------
  // Tela
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final expanded = context.isExpanded;
    return Scaffold(
      appBar: expanded
          ? AppTopBar(
              title: 'Meus atendimentos',
              themeButton: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Atualizar',
                    onPressed: _recarregar,
                    icon: const Icon(Icons.refresh),
                  ),
                  const BotaoAlternarTema(),
                ],
              ),
            )
          : PageHeader(
              title: 'Meus atendimentos',
              subtitle:
                  'Acompanhe e gerencie todos os seus atendimentos clínicos.',
              actions: [
                if (!context.isCompact)
                  const BotaoAlternarTema(color: Colors.white),
              ],
            ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: _recarregar,
                notificationPredicate: (aviso) => !expanded && aviso.depth == 0,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.all(
                    expanded ? AppSpacing.pageExpanded : AppSpacing.pageCompact,
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppSpacing.maxContentWidth,
                      ),
                      child: _conteudo(context.watch<AtendimentoViewModel>()),
                    ),
                  ),
                ),
              ),
            ),
            if (!expanded)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.pageCompact),
                child: _botaoNovo(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _botaoNovo() => FilledButton.icon(
    onPressed: _novoAtendimento,
    icon: const Icon(Icons.add, size: 20),
    label: const Text('Novo atendimento'),
  );

  Widget _campoBusca() => AppSearchField(
    controller: _busca,
    hint: 'Buscar por paciente, tipo de ficha ou data',
    onChanged: (_) => setState(() => _limite = _porVez),
    suffix: _busca.text.isEmpty
        ? null
        : IconButton(
            tooltip: 'Limpar busca',
            onPressed: () => setState(() {
              _busca.clear();
              _limite = _porVez;
            }),
            icon: const Icon(Icons.close, size: 20),
          ),
  );

  Widget _conteudo(AtendimentoViewModel model) {
    final aba = _abas.index == 0 ? null : _status[_abas.index - 1].$1;
    final itens = [
      for (final item in model.myAttendances)
        if ((aba == null || item.status == aba) &&
            _encontrado(item, _busca.text))
          item,
    ];
    final erro = model.isLoadingMine ? null : model.myAttendancesError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (context.isExpanded)
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: _campoBusca(),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              _botaoNovo(),
            ],
          )
        else
          _campoBusca(),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTabBar(
                controller: _abas,
                tabs: [
                  AppTab('Todos', count: model.myAttendances.length),
                  for (final (api, status, nome) in _status)
                    AppTab.status(
                      nome,
                      status,
                      count: model.countForStatus(api),
                    ),
                ],
              ),
              if (erro != null)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: AppErrorState(
                    title: model.myAttendances.isEmpty
                        ? 'Não foi possível carregar os atendimentos'
                        : 'Não foi possível atualizar os atendimentos',
                    message: erro,
                    onRetry: _recarregar,
                  ),
                ),
              if (model.isLoadingMine && model.myAttendances.isEmpty)
                const AppListSkeleton()
              else if (itens.isNotEmpty)
                _lista(itens.take(_limite).toList())
              else if (erro == null || model.myAttendances.isNotEmpty)
                const AppEmptyState(
                  icon: Icons.assignment_outlined,
                  title: 'Nenhum atendimento encontrado',
                  message: 'Tente outro filtro ou inicie um novo atendimento.',
                ),
              if (itens.length > _limite)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: TextButton(
                    onPressed: () => setState(() => _limite += _porVez),
                    child: const Text('Mostrar mais'),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _lista(
    List<MeuAtendimentoModel> itens,
  ) => AppDataTable<MeuAtendimentoModel>(
    items: itens,
    embedded: true,
    minTableWidth: 900,
    onRowTap: _abrirProntuario,
    rowDetail: (_, item) => _observacao(item),
    columns: [
      AppDataColumn(
        label: 'Paciente',
        flex: 5,
        cell: (_, item) => AppNameCell(_nome(item)),
      ),
      AppDataColumn(
        label: 'Tipo de ficha',
        flex: 3,
        cell: (_, item) => Text(_tipo(item)),
      ),
      AppDataColumn(
        label: 'Data',
        flex: 3,
        cell: (_, item) => Text(_data(item)),
      ),
      AppDataColumn(
        label: 'Prontuário',
        flex: 2,
        cell: (_, item) => Text(_prontuario(item)),
      ),
      AppDataColumn(
        label: 'Status',
        flex: 4,
        cell: (_, item) => switch (_chip(item)) {
          null => const Text('Sem ficha'),
          final status => AppStatusChip(status),
        },
      ),
      AppDataColumn(
        label: 'Ações',
        flex: 3,
        alignEnd: true,
        cell: (_, item) {
          final menu = _menu(item);
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [?_acao(item), if (menu.isNotEmpty) AppMoreMenu(menu)],
          );
        },
      ),
    ],
    listItemBuilder: (_, item) {
      final status = _chip(item);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppListItem(
            title: _nome(item),
            line1: status == null ? '${_tipo(item)} · Sem ficha' : _tipo(item),
            line2: '${_data(item)} · Prontuário ${_prontuario(item)}',
            status: status,
            action: _acao(item),
            menu: _menu(item),
            onTap: () => _abrirProntuario(item),
          ),
          ?_observacao(item),
        ],
      );
    },
  );

  static bool _editavel(MeuAtendimentoModel item) =>
      item.status == StatusFicha.rascunho ||
      item.status == StatusFicha.correcaoSolicitada;

  Widget? _acao(MeuAtendimentoModel item) {
    final editavel = _editavel(item);
    if (!editavel && item.atendimento.fichaId == null) return null;
    return IconButton(
      tooltip: editavel ? 'Editar ficha' : 'Visualizar ficha',
      onPressed: () => _abrirFicha(item, editar: editavel),
      icon: Icon(
        editavel ? Icons.edit_outlined : Icons.visibility_outlined,
        size: 20,
      ),
    );
  }

  List<AppMenuAction> _menu(MeuAtendimentoModel item) => [
    if (_editavel(item) && item.atendimento.fichaId != null)
      AppMenuAction('Visualizar ficha', () => _abrirFicha(item, editar: false)),
    if (item.status == StatusFicha.rascunho)
      AppMenuAction(
        'Excluir rascunho',
        () => _excluirRascunho(item),
        destructive: true,
      ),
    if (item.status == null)
      AppMenuAction(
        'Excluir atendimento',
        () => _excluirAtendimento(item),
        destructive: true,
      ),
  ];

  Widget? _observacao(MeuAtendimentoModel item) {
    final texto = item.atendimento.observacaoCorrecao?.trim() ?? '';
    if (texto.isEmpty) return null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: AppNotice(title: 'Observação do professor', message: texto),
    );
  }
}
