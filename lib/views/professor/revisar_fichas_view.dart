import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/aluno_inativo.dart';
import '../../core/utils/api_date.dart';
import '../../core/utils/historico_ficha.dart';
import '../../core/utils/paciente_formato.dart';
import '../../models/atendimento_model.dart';
import '../../models/decisao_ficha_model.dart';
import '../../models/ficha_semiologia_model.dart';
import '../../models/ficha_revisao_model.dart';
import '../../models/professor_ficha_model.dart';
import '../../models/usuario_model.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_destinations.dart';
import '../../ui/shell/app_headers.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../ui/shell/botao_alternar_tema.dart';
import '../../view_models/autenticacao_view_model.dart';
import '../../view_models/professor_view_model.dart';
import '../atendimentos/widgets/aviso_aluno_inativo.dart';
import '../atendimentos/widgets/aviso_anulacao.dart';
import '../atendimentos/widgets/aviso_reabertura.dart';
import '../atendimentos/widgets/lista_historico_ficha.dart';
import '../odontograma/odontograma_view.dart';
import '../pacientes/documentos/documentos_prontuario.dart';
import '../pacientes/prontuario/prontuario_view.dart';

part 'widgets/anular_ficha.dart';
part 'widgets/dados_ficha.dart';
part 'widgets/painel_decisao_ficha.dart';
part 'widgets/reabrir_ficha.dart';
part 'widgets/revisao_ficha_content.dart';
part 'widgets/revisao_ficha_historico.dart';

class RevisarFichasView extends StatefulWidget {
  const RevisarFichasView({super.key});

  @override
  State<RevisarFichasView> createState() => _RevisarFichasViewState();
}

class _RevisarFichasViewState extends State<RevisarFichasView>
    with AppTabAware, SingleTickerProviderStateMixin {
  /// Com menos espaço que isto, a decisão vai para a barra de baixo.
  static const _larguraComPainel = 1000.0;
  static const _larguraPainel = 360.0;

  final _obs = TextEditingController();
  final _obsErro = ValueNotifier<String?>(null);
  final _motivoAnulacao = TextEditingController();
  final _motivoAnulacaoErro = ValueNotifier<String?>(null);
  final List<GlobalKey> _keys = List.generate(12, (_) => GlobalKey());
  final Set<int> _fechadas = {};
  late final _tabs = TabController(length: 4, vsync: this);

  /// Ficha desta tela: a decisão nunca vale para outra.
  ProfessorFichaModel? _ficha;

  @override
  void initState() {
    super.initState();
    _ficha = context.read<ProfessorViewModel>().selected;
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProfessorViewModel>().loadDetails();
    });
  }

  @override
  void dispose() {
    _obs.dispose();
    _obsErro.dispose();
    _motivoAnulacao.dispose();
    _motivoAnulacaoErro.dispose();
    _tabs.dispose();
    super.dispose();
  }

  @override
  void onTabResumed() {
    final model = context.read<ProfessorViewModel>();
    final ficha = _ficha;
    if (ficha != null && model.selected?.id != ficha.id) {
      model.reselect(ficha);
      model.loadDetails();
    }
  }

  void _abrirProntuario(Object? pacienteId) {
    if (pacienteId is! int) {
      AppShellScope.of(context).select(AppDestination.pacientes);
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProntuarioView(pacienteId: pacienteId),
      ),
    );
  }

  void _irParaSecao(int index) {
    setState(() => _fechadas.remove(index));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final secao = _keys[index].currentContext;
      if (secao == null) return;
      Scrollable.ensureVisible(
        secao,
        duration: const Duration(milliseconds: 300),
        alignment: .05,
      );
    });
  }

  Future<void> _decidir(DecisaoProfessor decisao) async {
    final model = context.read<ProfessorViewModel>();
    if (model.selected?.id != _ficha?.id) return;
    final observacao = _obs.text.trim();

    if (decisao == DecisaoProfessor.correcaoSolicitada) {
      if (observacao.isEmpty) {
        _obsErro.value = 'Escreva o que o aluno precisa corrigir.';
        return;
      }
      _obsErro.value = null;
    } else {
      final confirmou = await showAppConfirm(
        context,
        title: 'Aprovar ficha?',
        message: 'A ficha será finalizada conforme as regras do sistema.',
        confirmLabel: 'Aprovar',
        destructive: false,
      );
      if (!confirmou || !mounted) return;
    }

    final salvou = await model.decide(
      decisao: decisao,
      observacao: observacao.isEmpty ? null : observacao,
    );
    if (!mounted || !salvou) return;
    showAppSnackBar(
      context,
      decisao == DecisaoProfessor.aprovada
          ? 'Ficha aprovada.'
          : 'Correção solicitada.',
    );
    // No celular, o painel de decisão está aberto por cima desta tela.
    final tela = ModalRoute.of(context);
    Navigator.of(context)
      ..popUntil((rota) => rota == tela)
      ..pop();
  }

  Future<void> _reabrir() async {
    final model = context.read<ProfessorViewModel>();
    if (model.selected?.id != _ficha?.id) return;
    final motivo = _obs.text.trim();
    if (motivo.isEmpty) {
      _obsErro.value = 'Escreva o motivo da reabertura.';
      return;
    }
    _obsErro.value = null;
    final inativo = model.selected?.alunoAtivo == false;
    final confirmou = await showAppConfirm(
      context,
      title: 'Reabrir ficha?',
      message:
          'A ficha deixa de estar aprovada e volta para o aluno corrigir. '
          'A aprovação anterior, o seu nome e o motivo ficam no histórico.'
          '${inativo ? ' Atenção: o aluno está com a conta inativa, então a '
                    'correção fica parada até a Coordenação reativar a conta.' : ''}',
      confirmLabel: 'Reabrir',
      destructive: false,
    );
    if (!confirmou || !mounted) return;
    if (!await model.reabrir(motivo) || !mounted) return;
    showAppSnackBar(context, 'Ficha reaberta para correção.');
    final tela = ModalRoute.of(context);
    Navigator.of(context)
      ..popUntil((rota) => rota == tela)
      ..pop();
  }

  Future<void> _anular() async {
    final model = context.read<ProfessorViewModel>();
    if (model.selected?.id != _ficha?.id) return;
    final motivo = _motivoAnulacao.text.trim();
    if (motivo.length < _motivoMinimo) {
      _motivoAnulacaoErro.value =
          'Explique o motivo com pelo menos $_motivoMinimo caracteres.';
      return;
    }
    _motivoAnulacaoErro.value = null;
    final confirmou = await showAppConfirm(
      context,
      title: 'Anular ficha?',
      message:
          'A ficha deixa de valer e não pode mais ser editada nem avaliada. '
          'Esta ação não pode ser desfeita.',
      confirmLabel: 'Anular',
    );
    if (!confirmou || !mounted) return;
    if (!await model.anular(motivo) || !mounted) return;
    showAppSnackBar(context, 'Ficha anulada.');
    final tela = ModalRoute.of(context);
    Navigator.of(context)
      ..popUntil((rota) => rota == tela)
      ..pop();
  }

  void _abrirAnulacao() {
    context.read<ProfessorViewModel>().clearError();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AnularSheet(
        motivo: _motivoAnulacao,
        erro: _motivoAnulacaoErro,
        onConfirmar: _anular,
      ),
    );
  }

  void _abrirReabertura() {
    context.read<ProfessorViewModel>().clearError();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ReabrirSheet(
        motivo: _obs,
        erro: _obsErro,
        onConfirmar: _reabrir,
        aviso: _avisoAluno(_ficha),
      ),
    );
  }

  void _abrirDecisao(DecisaoProfessor decisao) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _DecisaoSheet(
      decisao: decisao,
      observacao: _obs,
      erro: _obsErro,
      onConfirmar: () => _decidir(decisao),
    ),
  );

  Widget? _avisoAluno(ProfessorFichaModel? ficha) => ficha == null
      ? null
      : AvisoAlunoInativo.para(
          ativo: ficha.alunoAtivo,
          status: ficha.status,
          nome: ficha.alunoNome == '—'
              ? 'O aluno responsável'
              : ficha.alunoNome,
        );

  bool get _coordenacao =>
      context.read<AutenticacaoViewModel>().usuario?.perfil ==
      PerfilUsuario.admin;

  @override
  Widget build(BuildContext context) => AppOpenForm(
    enabled: _ficha?.status == 'AGUARDANDO_APROVACAO',
    child: Scaffold(
      appBar: context.isExpanded
          ? AppTopBar(
              title: 'Revisar ficha',
              parentTitle: _coordenacao ? 'Fichas aprovadas' : 'Revisões',
              themeButton: const BotaoAlternarTema(),
            )
          : PageHeader(
              title: 'Revisar ficha',
              actions: [
                if (!context.isCompact)
                  const BotaoAlternarTema(color: Colors.white),
              ],
            ),
      body: SafeArea(top: false, child: _corpo(context)),
    ),
  );

  Widget _corpo(BuildContext context) {
    final model = context.watch<ProfessorViewModel>();
    // Outra ficha pode ter sido aberta em outro destino do menu.
    final ficha = model.selected?.id == _ficha?.id
        ? model.selected
        : model.isSubmittingDecision
        ? _ficha
        : null;
    if (ficha == null) {
      return Center(
        child: AppEmptyState(
          icon: Icons.description_outlined,
          title: model.errorMessage ?? 'Ficha indisponível.',
        ),
      );
    }
    // A Coordenação consulta e reabre; quem decide é o professor.
    final pendente = ficha.status == 'AGUARDANDO_APROVACAO' && !_coordenacao;
    final aprovada = ficha.status == 'APROVADA';
    final anulavel = _coordenacao && _anulaveis.contains(ficha.status);
    return LayoutBuilder(
      builder: (context, box) {
        final comPainel = box.maxWidth >= _larguraComPainel;
        final margem = context.isExpanded
            ? AppSpacing.pageExpanded
            : AppSpacing.pageCompact;
        final resumo = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            _ResumoDecisao(decisoes: model.details?.decisoes),
            if (aprovada)
              _ReabrirCard(
                ocupado: model.isSubmittingDecision,
                onReabrir: _abrirReabertura,
              ),
            if (anulavel)
              _AnularCard(
                ocupado: model.isSubmittingDecision,
                onAnular: _abrirAnulacao,
              ),
          ],
        );
        final rolagem = SingleChildScrollView(
          child: AppPageBody(
            child: Padding(
              padding: EdgeInsets.only(
                right: comPainel ? _larguraPainel + AppSpacing.xl : 0,
              ),
              child: _ficharia(
                ficha,
                model.details,
                topo: comPainel || pendente ? null : resumo,
              ),
            ),
          ),
        );
        if (!comPainel) {
          return Column(
            children: [
              Expanded(child: rolagem),
              if (pendente)
                _BarraDecisao(
                  ocupado: model.isSubmittingDecision,
                  onEscolher: _abrirDecisao,
                ),
            ],
          );
        }
        return Stack(
          children: [
            rolagem,
            // Fica parado enquanto a ficha rola por baixo.
            Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: margem),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSpacing.maxContentWidth,
                  ),
                  child: Align(
                    alignment: Alignment.topRight,
                    child: SizedBox(
                      width: _larguraPainel,
                      child: SingleChildScrollView(
                        primary: false,
                        padding: EdgeInsets.symmetric(vertical: margem),
                        child: pendente
                            ? _PainelDecisao(
                                observacao: _obs,
                                erro: _obsErro,
                                onDecidir: _decidir,
                              )
                            : resumo,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _ficharia(
    ProfessorFichaModel ficha,
    FichaDetalhesModel? details, {
    Widget? topo,
  }) {
    final info = _Info(ficha.data);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CartaoPaciente(
          info: info,
          status: ficha.status,
          onProntuario: () => _abrirProntuario(info.paciente['id']),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_avisoAluno(ficha) case final aviso?) ...[
          aviso,
          const SizedBox(height: AppSpacing.lg),
        ],
        if (ficha.status == StatusFicha.anulada.apiValue) ...[
          AvisoAnulacao(ficha.anulacao),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (ficha.reabertura case final r?) ...[
          AvisoReabertura(r),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (topo != null) ...[topo, const SizedBox(height: AppSpacing.lg)],
        AppTabBar(
          controller: _tabs,
          tabs: const [
            AppTab('Ficha preenchida'),
            AppTab('Odontograma'),
            AppTab('Documentos'),
            AppTab('Histórico da ficha'),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        switch (_tabs.index) {
          1 => _OdontogramaAba(info: info, details: details),
          2 => _DocumentosAba(info: info),
          3 => _HistoricoCard(
            details: details,
            alunoInativoId: ficha.alunoAtivo == false ? ficha.alunoId : null,
          ),
          _ => _SecoesFicha(
            secoes: info.sections(details?.sinaisVitais),
            keys: _keys,
            fechadas: _fechadas,
            onAlternar: (i) => setState(() {
              if (!_fechadas.add(i)) _fechadas.remove(i);
            }),
            onIrPara: _irParaSecao,
          ),
        },
      ],
    );
  }
}
