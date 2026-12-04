import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/paciente_model.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_headers.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../ui/shell/botao_alternar_tema.dart';
import '../../view_models/paciente_view_model.dart';
import '../pacientes/cadastrar_paciente_view.dart';
import '../pacientes/widgets/lista_pacientes.dart';

/// Pacientes da Recepção: só dados cadastrais, sem acesso ao prontuário.
class PacientesRecepcaoView extends StatefulWidget {
  const PacientesRecepcaoView({required this.pedidoBusca, super.key});

  /// Ligado quando o Início pede para abrir a tela já na busca.
  final ValueNotifier<bool> pedidoBusca;

  @override
  State<PacientesRecepcaoView> createState() => _PacientesRecepcaoViewState();
}

class _PacientesRecepcaoViewState extends State<PacientesRecepcaoView>
    with AppTabAware {
  static const _porVez = 50;

  final _busca = TextEditingController();
  final _foco = FocusNode();
  Timer? _espera;
  bool _porNome = false;
  int _limite = _porVez;

  PacienteViewModel get _model => context.read<PacienteViewModel>();

  @override
  void initState() {
    super.initState();
    widget.pedidoBusca.addListener(_agendarFoco);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _recarregar();
    });
    _agendarFoco();
  }

  @override
  void dispose() {
    widget.pedidoBusca.removeListener(_agendarFoco);
    _espera?.cancel();
    _busca.dispose();
    _foco.dispose();
    super.dispose();
  }

  /// Espera a troca de tela terminar para o campo poder receber o foco.
  void _agendarFoco() {
    if (!widget.pedidoBusca.value) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.pedidoBusca.value = false;
      if (ModalRoute.of(context)?.isCurrent ?? true) _foco.requestFocus();
    });
  }

  @override
  void onTabResumed() {
    // O formulário aberto por cima usa o mesmo estado.
    if (ModalRoute.of(context)?.isCurrent ?? true) _recarregar();
  }

  Future<void> _recarregar() => _model.loadPatients(query: _busca.text);

  void _aoDigitar(String _) {
    setState(() => _limite = _porVez);
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _recarregar();
    });
  }

  Future<void> _abrirFormulario([PacienteModel? paciente]) async {
    final salvo = await Navigator.of(context).push<PacienteModel>(
      MaterialPageRoute<PacienteModel>(
        builder: (_) => CadastrarPacienteView(paciente: paciente),
      ),
    );
    if (!mounted || salvo == null) return;
    await _recarregar();
    if (!mounted) return;
    showAppSnackBar(
      context,
      paciente == null
          ? 'Paciente cadastrado com sucesso.'
          : 'Cadastro atualizado.',
    );
  }

  Future<void> _excluir(PacienteModel paciente) async {
    final id = paciente.pacienteId;
    if (id == null || _model.isDeleting) return;
    final confirmado = await showAppConfirm(
      context,
      title: 'Excluir paciente',
      message:
          'Tem certeza que deseja excluir ${paciente.nomeCompleto ?? 'este paciente'}? Esta ação não pode ser desfeita.',
      confirmLabel: 'Excluir',
    );
    if (!confirmado || !mounted) return;
    final model = _model;
    final excluido = await model.deletePatient(id);
    if (!mounted) return;
    showAppSnackBar(
      context,
      excluido
          ? 'Paciente excluído.'
          : model.errorMessage ?? 'Não foi possível excluir o paciente.',
    );
    // A exclusão recusada não é erro da lista.
    if (!excluido) model.clearError();
  }

  List<AppMenuAction> _menu(PacienteModel paciente, {bool editar = false}) => [
    if (editar) AppMenuAction('Editar', () => _abrirFormulario(paciente)),
    AppMenuAction('Excluir', () => _excluir(paciente), destructive: true),
  ];

  @override
  Widget build(BuildContext context) {
    final expanded = context.isExpanded;
    return Scaffold(
      appBar: expanded
          ? const AppTopBar(
              title: 'Pacientes',
              themeButton: BotaoAlternarTema(),
            )
          : PageHeader(
              title: 'Pacientes',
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
              child: SingleChildScrollView(
                child: AppPageBody(
                  child: _conteudo(context.watch<PacienteViewModel>()),
                ),
              ),
            ),
            if (!expanded)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.pageCompact),
                child: FilledButton.icon(
                  onPressed: _abrirFormulario,
                  icon: const Icon(Icons.add, size: 20),
                  label: const Text('Cadastrar novo paciente'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _conteudo(PacienteViewModel model) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppNotice(
          title: 'Permissões da Recepção',
          message:
              'A recepção pode cadastrar e editar pacientes. A exclusão fica disponível para cadastros sem atendimentos vinculados.',
        ),
        const SizedBox(height: AppSpacing.lg),
        ListaPacientes(
          model: model,
          busca: _busca,
          foco: _foco,
          onBuscar: _aoDigitar,
          porNome: _porNome,
          onOrdenar: (valor) => setState(() => _porNome = valor),
          limite: _limite,
          onMostrarMais: () => setState(() => _limite += _porVez),
          onAbrir: _abrirFormulario,
          onRecarregar: _recarregar,
          onCadastrar: _abrirFormulario,
          colunaAcoes: AppDataColumn(
            label: 'Ações',
            flex: 2,
            alignEnd: true,
            cell: (_, p) => AppMoreMenu(_menu(p, editar: true)),
          ),
          acao: (p) => IconButton(
            tooltip: 'Editar paciente',
            onPressed: () => _abrirFormulario(p),
            icon: const Icon(Icons.edit_outlined, size: 20),
          ),
          menu: _menu,
        ),
      ],
    );
  }
}
