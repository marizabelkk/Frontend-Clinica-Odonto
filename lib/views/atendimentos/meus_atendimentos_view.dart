import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/atendimento_formato.dart';
import '../../core/utils/historico_ficha.dart';
import '../../core/utils/paciente_formato.dart';
import '../../core/utils/status_ficha.dart';
import '../../models/atendimento_model.dart';
import '../../models/decisao_ficha_model.dart';
import '../../models/ficha_semiologia_model.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_headers.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../ui/shell/botao_alternar_tema.dart';
import '../../view_models/atendimento_view_model.dart';
import '../../view_models/semiologia_view_model.dart';
import '../pacientes/buscar_paciente_view.dart';
import '../pacientes/prontuario/prontuario_view.dart';
import 'cancelar_envio.dart';
import 'semiologia/formulario_semiologia_view.dart';
import 'widgets/botao_corrigir.dart';

part 'widgets/tabela_atendimentos.dart';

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

  /// Ficha devolvida abre direto na correção.
  void _abrir(MeuAtendimentoModel item) => _devolvida(item)
      ? _abrirFicha(item, editar: true)
      : _abrirProntuario(item);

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
          teacherComment: item.atendimento.comentarioProfessor,
        ),
      ),
    );
    if (mounted && mudou == true) _recarregar();
  }

  Future<bool> _confirmarExclusao(String descricao) async =>
      await showAppConfirm(
        context,
        title: 'Confirmar exclusão',
        message: 'Tem certeza que você quer excluir? $descricao',
        confirmLabel: 'Excluir',
      );

  Future<void> _excluirRascunho(MeuAtendimentoModel item) async {
    final fichaId = item.atendimento.fichaId;
    if (fichaId == null) return;
    final confirmou = await _confirmarExclusao(avisoExclusaoRascunho);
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

  Future<void> _cancelarEnvio(MeuAtendimentoModel item) async {
    final fichaId = item.atendimento.fichaId;
    if (fichaId == null) return;
    if (await cancelarEnvio(context, fichaId) && mounted) await _recarregar();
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
                  child: AppPageBody(
                    child: _conteudo(context.watch<AtendimentoViewModel>()),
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
                _TabelaAtendimentos(
                  itens: itens.take(_limite).toList(),
                  onAbrir: _abrir,
                  acao: _acao,
                  corrigir: _corrigir,
                  menu: _menu,
                )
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

  static bool _editavel(MeuAtendimentoModel item) =>
      item.status == StatusFicha.rascunho ||
      item.status == StatusFicha.correcaoSolicitada;

  static bool _devolvida(MeuAtendimentoModel item) =>
      item.status == StatusFicha.correcaoSolicitada &&
      item.atendimento.fichaId != null;

  Widget? _corrigir(MeuAtendimentoModel item) => _devolvida(item)
      ? BotaoCorrigir(onPressed: () => _abrirFicha(item, editar: true))
      : null;

  Widget? _acao(MeuAtendimentoModel item) {
    if (_devolvida(item)) return null;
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
    if (_devolvida(item))
      AppMenuAction('Abrir prontuário', () => _abrirProntuario(item)),
    if (item.status == StatusFicha.aguardandoAprovacao &&
        item.atendimento.fichaId != null)
      AppMenuAction('Cancelar envio', () => _cancelarEnvio(item)),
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
}
