import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/paciente_model.dart';
import '../../models/usuario_model.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_headers.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../ui/shell/botao_alternar_tema.dart';
import '../../view_models/autenticacao_view_model.dart';
import '../../view_models/paciente_view_model.dart';
import '../atendimentos/iniciar_atendimento_view.dart';
import 'cadastrar_paciente_view.dart';
import 'excluir_paciente.dart';
import 'prontuario/prontuario_view.dart';
import 'widgets/lista_pacientes.dart';

/// Pacientes do Aluno e do Professor, que só consulta.
class BuscarPacienteView extends StatefulWidget {
  const BuscarPacienteView({
    this.openAttendanceSelectorAfterSelection = false,
    this.pedidoBusca,
    super.key,
  });

  /// Escolher o paciente inicia um atendimento em vez de abrir o prontuário.
  final bool openAttendanceSelectorAfterSelection;

  /// Ligado quando o Início pede para abrir a tela já na busca.
  final ValueNotifier<bool>? pedidoBusca;

  @override
  State<BuscarPacienteView> createState() => _BuscarPacienteViewState();
}

class _BuscarPacienteViewState extends State<BuscarPacienteView>
    with AppTabAware {
  static const _porVez = 50;

  final _searchController = TextEditingController();
  final _foco = FocusNode();
  Timer? _searchDebounce;
  bool _porNome = false;
  int _limite = _porVez;

  @override
  void initState() {
    super.initState();
    widget.pedidoBusca?.addListener(_agendarFoco);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PacienteViewModel>().loadPatients();
    });
    _agendarFoco();
  }

  @override
  void dispose() {
    widget.pedidoBusca?.removeListener(_agendarFoco);
    _searchDebounce?.cancel();
    _searchController.dispose();
    _foco.dispose();
    super.dispose();
  }

  /// Espera a troca de tela terminar para o campo poder receber o foco.
  void _agendarFoco() {
    final pedido = widget.pedidoBusca;
    if (pedido == null || !pedido.value) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      pedido.value = false;
      if (ModalRoute.of(context)?.isCurrent ?? true) _foco.requestFocus();
    });
  }

  @override
  void onTabResumed() {
    // Com um prontuário aberto por cima, a lista não pode recarregar:
    // as duas telas usam o mesmo estado.
    if (ModalRoute.of(context)?.isCurrent ?? true) _recarregar();
  }

  Future<void> _recarregar() => context.read<PacienteViewModel>().loadPatients(
    query: _searchController.text,
  );

  void _onSearchChanged(String value) {
    setState(() => _limite = _porVez);
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) context.read<PacienteViewModel>().loadPatients(query: value);
    });
  }

  Future<void> _createPatient() async {
    final created = await Navigator.of(context).push<PacienteModel>(
      MaterialPageRoute<PacienteModel>(
        builder: (_) => const CadastrarPacienteView(),
      ),
    );
    if (!mounted || created?.pacienteId == null) return;
    await _recarregar();
    if (!mounted) return;
    await _openRecord(created!);
  }

  Future<void> _openRecord(PacienteModel paciente) async {
    final id = paciente.pacienteId;
    if (id == null) {
      showAppSnackBar(context, 'O paciente não possui paciente_id.');
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => widget.openAttendanceSelectorAfterSelection
            ? IniciarAtendimentoView(
                paciente: paciente,
                prontuarioId: paciente.prontuarioId,
              )
            : ProntuarioView(pacienteId: id),
      ),
    );
  }

  Future<void> _editPatient(PacienteModel paciente) async {
    final updated = await Navigator.of(context).push<PacienteModel>(
      MaterialPageRoute(
        builder: (_) => CadastrarPacienteView(paciente: paciente),
      ),
    );
    if (!mounted || updated == null) return;
    await _recarregar();
    if (!mounted) return;
    showAppSnackBar(context, 'Cadastro atualizado.');
  }

  @override
  Widget build(BuildContext context) {
    final expanded = context.isExpanded;
    final escolher = widget.openAttendanceSelectorAfterSelection;
    final perfil = context.watch<AutenticacaoViewModel>().usuario?.perfil;
    final somenteConsulta = !(perfil?.editaCadastroPaciente ?? false);
    final titulo = escolher ? 'Escolher paciente' : 'Pacientes';
    return Scaffold(
      appBar: expanded
          ? AppTopBar(
              title: titulo,
              parentTitle: escolher ? 'Atendimentos' : null,
              themeButton: const BotaoAlternarTema(),
            )
          : PageHeader(
              title: titulo,
              subtitle: 'Encontre um paciente por nome, CPF ou código.',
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
                  child: _conteudo(
                    context.watch<PacienteViewModel>(),
                    podeEditar: !somenteConsulta,
                    podeExcluir: perfil?.excluiPaciente ?? false,
                  ),
                ),
              ),
            ),
            if (!expanded && !somenteConsulta)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.pageCompact),
                child: FilledButton.icon(
                  onPressed: _createPatient,
                  icon: const Icon(Icons.add, size: 20),
                  label: const Text('Cadastrar novo paciente'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _editar(PacienteModel paciente) => IconButton(
    tooltip: 'Editar paciente',
    onPressed: () => _editPatient(paciente),
    icon: const Icon(Icons.edit_outlined, size: 20),
  );

  List<AppMenuAction> _menu(PacienteModel paciente) => [
    AppMenuAction('Editar', () => _editPatient(paciente)),
    AppMenuAction(
      'Excluir',
      () =>
          excluirPaciente(context, context.read<PacienteViewModel>(), paciente),
      destructive: true,
    ),
  ];

  Widget _conteudo(
    PacienteViewModel model, {
    required bool podeEditar,
    required bool podeExcluir,
  }) => ListaPacientes(
    model: model,
    busca: _searchController,
    foco: _foco,
    onBuscar: _onSearchChanged,
    porNome: _porNome,
    onOrdenar: (valor) => setState(() => _porNome = valor),
    limite: _limite,
    onMostrarMais: () => setState(() => _limite += _porVez),
    onAbrir: _openRecord,
    onRecarregar: _recarregar,
    onCadastrar: podeEditar ? _createPatient : null,
    colunaAcoes: podeEditar
        ? AppDataColumn(
            label: podeExcluir ? 'Ações' : 'Ação',
            flex: 2,
            alignEnd: true,
            cell: (_, p) => podeExcluir ? AppMoreMenu(_menu(p)) : _editar(p),
          )
        : null,
    acao: podeEditar ? _editar : null,
    menu: podeExcluir ? _menu : null,
  );
}
