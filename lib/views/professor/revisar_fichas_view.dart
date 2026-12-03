import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/api_date.dart';
import '../../core/utils/paciente_formato.dart';
import '../../models/atendimento_model.dart';
import '../../models/ficha_revisao_model.dart';
import '../../models/professor_ficha_model.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_destinations.dart';
import '../../ui/shell/app_headers.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../view_models/professor_view_model.dart';
import '../../widgets/botao_alternar_tema.dart';
import '../odontograma/odontograma_view.dart';
import '../pacientes/prontuario/prontuario_view.dart';

part 'widgets/painel_decisao_ficha.dart';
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
  final List<GlobalKey> _keys = List.generate(12, (_) => GlobalKey());
  final Set<int> _fechadas = {};
  late final _tabs = TabController(length: 3, vsync: this);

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
      final confirmou = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Aprovar ficha?'),
          content: const Text(
            'A ficha será finalizada conforme as regras do sistema.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Aprovar'),
            ),
          ],
        ),
      );
      if (confirmou != true || !mounted) return;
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

  @override
  Widget build(BuildContext context) => AppOpenForm(
    enabled: _ficha?.status == 'AGUARDANDO_APROVACAO',
    child: Scaffold(
      appBar: context.isExpanded
          ? const AppTopBar(
              title: 'Revisar ficha',
              parentTitle: 'Revisões',
              themeButton: BotaoAlternarTema(),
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
    final pendente = ficha.status == 'AGUARDANDO_APROVACAO';
    return LayoutBuilder(
      builder: (context, box) {
        final comPainel = box.maxWidth >= _larguraComPainel;
        final margem = context.isExpanded
            ? AppSpacing.pageExpanded
            : AppSpacing.pageCompact;
        final resumo = _ResumoDecisao(decisoes: model.details?.decisoes);
        final rolagem = SingleChildScrollView(
          padding: EdgeInsets.all(margem),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.maxContentWidth,
              ),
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
        if (topo != null) ...[topo, const SizedBox(height: AppSpacing.lg)],
        AppTabBar(
          controller: _tabs,
          tabs: const [
            AppTab('Ficha preenchida'),
            AppTab('Odontograma'),
            AppTab('Histórico de versões'),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        switch (_tabs.index) {
          1 => _OdontogramaCard(info: info),
          2 => _HistoricoCard(details: details),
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

// ---------------------------------------------------------------------------
// Dados da ficha
// ---------------------------------------------------------------------------

class _Secao {
  const _Secao(this.title, this.fields);
  final String title;
  final Map<String, dynamic> fields;

  List<MapEntry<String, dynamic>> get preenchidos => [
    for (final e in fields.entries)
      if (e.value != null &&
          (e.value is! String || (e.value as String).trim().isNotEmpty))
        e,
  ];

  bool get filled => preenchidos.isNotEmpty;
}

class _Info {
  _Info(this.data);
  final Map<String, dynamic> data;

  Map<String, dynamic> _map(Object? v) =>
      v is Map ? Map<String, dynamic>.from(v) : const <String, dynamic>{};

  Map<String, dynamic> get paciente => _map(data['paciente']);
  Map<String, dynamic> get aluno =>
      _map(data['aluno'] ?? data['aluno_responsavel']);
  Map<String, dynamic> get semiologia => _map(data['semiologia']);

  String get nome => paciente['nome_completo']?.toString() ?? 'Paciente';

  String get cpf => 'CPF ${mascararCpf(paciente['cpf']?.toString())}';

  String get nascimentoEIdade {
    final raw = paciente['data_nascimento']?.toString();
    final d = raw == null ? null : DateTime.tryParse(raw);
    if (d == null) return '';
    final now = DateTime.now();
    var age = now.year - d.year;
    if (now.month < d.month || (now.month == d.month && now.day < d.day)) age--;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ($age anos)';
  }

  String get sexo => switch (paciente['sexo']?.toString().toUpperCase()) {
    'F' || 'FEMININO' => 'Feminino',
    'M' || 'MASCULINO' => 'Masculino',
    _ => '',
  };

  String get tipo => data['tipo'] == 'SEMIOLOGIA'
      ? 'Semiologia'
      : _humanize(data['tipo']?.toString() ?? 'Ficha');
  String get subtipo =>
      (data['subtipo'] ?? data['procedimento'] ?? data['descricao'] ?? '')
          .toString();
  String get alunoNome => aluno['nome']?.toString() ?? '—';
  String get alunoMatricula =>
      (aluno['matricula'] ?? aluno['turma'] ?? '').toString();

  String get enviadaEm {
    final d = parseApiDate(data['enviada_em']);
    return d == null ? '—' : formatarDataHora(d);
  }

  String get atendimento =>
      (data['atendimento_codigo'] ??
              (data['atendimento_id'] != null
                  ? '#${data['atendimento_id']}'
                  : '—'))
          .toString();

  List<_Secao> sections(List<SinaisVitaisModel>? vitals) {
    final s = semiologia;
    const known = {
      'queixa_principal',
      'historia_doenca_atual',
      'antecedentes_familiares',
      'medicamentos_alergias',
      'habitos_historia_odontologica',
      'observacoes_gerais',
      'diagnostico',
      'plano_tratamento',
      'necessita_encaminhamento',
      'especialidade_encaminhamento_id',
      'especialidade_encaminhamento_nome',
      'motivo_encaminhamento',
    };
    final others = {
      for (final e in s.entries)
        if (!known.contains(e.key)) _humanize(e.key): e.value,
    };
    return [
      _Secao('Queixa e história atual', {
        'Queixa principal': s['queixa_principal'],
        'História da doença atual': s['historia_doenca_atual'],
      }),
      _Secao('Histórico médico', {
        'Antecedentes familiares': s['antecedentes_familiares'],
      }),
      _Secao('Medicamentos e alergias', {
        'Medicamentos e alergias': s['medicamentos_alergias'],
      }),
      _Secao('Hábitos e história odontológica', {
        'Descrição registrada': s['habitos_historia_odontologica'],
      }),
      _Secao('Exame físico e sinais vitais', _vitalFields(vitals)),
      _Secao('Diagnóstico e plano', {
        'Diagnóstico': s['diagnostico'],
        'Plano de tratamento': s['plano_tratamento'],
      }),
      _Secao('Encaminhamento', {
        'Necessita encaminhamento': s['necessita_encaminhamento'],
        'Especialidade de destino': s['especialidade_encaminhamento_nome'],
        'Motivo do encaminhamento': s['motivo_encaminhamento'],
      }),
      _Secao('Observações gerais', {'Observações': s['observacoes_gerais']}),
      if (others.isNotEmpty) _Secao('Outras informações', others),
    ];
  }
}

/// Registro de sinais vitais mais recente do atendimento.
Map<String, dynamic> _vitalFields(List<SinaisVitaisModel>? records) {
  if (records == null || records.isEmpty) return const {};
  final v = records.last;
  String? unit(num? value, String suffix) =>
      value == null ? null : '$value $suffix';
  return {
    'Pressão arterial':
        v.pressaoSistolica == null && v.pressaoDiastolica == null
        ? null
        : '${v.pressaoSistolica ?? '—'}/${v.pressaoDiastolica ?? '—'} mmHg',
    'Pulso': unit(v.pulso, 'bpm'),
    'Frequência respiratória': unit(v.frequenciaRespiratoria, 'irpm'),
    'Temperatura': unit(v.temperatura, '°C'),
    'Peso': unit(v.peso, 'kg'),
    'Altura': unit(v.altura, 'm'),
    'Glicemia capilar': unit(v.glicemia, 'mg/dL'),
  };
}

String _humanize(String value) => value
    .replaceAll('_', ' ')
    .split(' ')
    .where((w) => w.isNotEmpty)
    .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
    .join(' ');
