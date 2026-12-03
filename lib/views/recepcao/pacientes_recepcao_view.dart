import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/paciente_formato.dart';
import '../../models/paciente_model.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_headers.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../view_models/paciente_view_model.dart';
import '../../widgets/botao_alternar_tema.dart';
import '../pacientes/cadastrar_paciente_view.dart';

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
    _model.clearError();
    final salvo = await Navigator.of(context).push<PacienteModel>(
      MaterialPageRoute<PacienteModel>(
        builder: (_) => CadastrarPacienteView(paciente: paciente),
      ),
    );
    if (!mounted) return;
    await _recarregar();
    if (!mounted || salvo == null) return;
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
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir paciente'),
        content: Text(
          'Tem certeza que deseja excluir ${paciente.nomeCompleto ?? 'este paciente'}? Esta ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          AppDangerButton.filled(
            label: 'Excluir',
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) return;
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
                padding: EdgeInsets.all(
                  expanded ? AppSpacing.pageExpanded : AppSpacing.pageCompact,
                ),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppSpacing.maxContentWidth,
                    ),
                    child: _conteudo(context.watch<PacienteViewModel>()),
                  ),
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
    final carregando = model.isLoading && model.pacientes.isEmpty;
    final pacientes = [...model.pacientes];
    if (_porNome) {
      pacientes.sort(
        (a, b) => (a.nomeCompleto ?? '').compareTo(b.nomeCompleto ?? ''),
      );
    }
    final erro = model.errorMessage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppNotice(
          title: 'Permissões da Recepção',
          message:
              'A recepção pode cadastrar e editar pacientes. A exclusão fica disponível para cadastros sem atendimentos vinculados.',
        ),
        const SizedBox(height: AppSpacing.lg),
        AppDataTable<PacienteModel>(
          items: pacientes.take(_limite).toList(),
          onRowTap: _abrirFormulario,
          search: AppSearchField(
            controller: _busca,
            focusNode: _foco,
            onChanged: _aoDigitar,
            suffix: _busca.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Limpar busca',
                    onPressed: () {
                      _busca.clear();
                      _aoDigitar('');
                    },
                    icon: const Icon(Icons.close, size: 20),
                  ),
          ),
          filters: [_ordenar()],
          primaryAction: context.isExpanded
              ? FilledButton.icon(
                  onPressed: _abrirFormulario,
                  icon: const Icon(Icons.add, size: 20),
                  label: const Text('Cadastrar paciente'),
                )
              : null,
          columns: [
            AppDataColumn(
              label: 'Nome',
              flex: 4,
              cell: (_, p) => AppNameCell(p.nomeCompleto ?? 'Paciente'),
            ),
            AppDataColumn(
              label: 'CPF',
              flex: 3,
              cell: (_, p) => Text(mascararCpf(p.cpf)),
            ),
            AppDataColumn(
              label: 'Nascimento',
              flex: 3,
              cell: (_, p) => Text(formatarNascimento(p.dataNascimento)),
            ),
            AppDataColumn(
              label: 'Prontuário',
              flex: 3,
              cell: (_, p) => Text(formatarProntuario(p.prontuarioId)),
            ),
            AppDataColumn(
              label: 'Telefone',
              flex: 3,
              cell: (_, p) =>
                  Text((p.celular ?? '').isEmpty ? '—' : p.celular!),
            ),
            AppDataColumn(
              label: 'Ações',
              flex: 2,
              alignEnd: true,
              cell: (_, p) => AppMoreMenu(_menu(p, editar: true)),
            ),
          ],
          listItemBuilder: (_, p) => AppListItem(
            title: p.nomeCompleto ?? 'Paciente',
            line1: 'CPF ${mascararCpf(p.cpf)}',
            line2:
                'Nasc. ${formatarNascimento(p.dataNascimento)} · Prontuário ${formatarProntuario(p.prontuarioId)}',
            action: IconButton(
              tooltip: 'Editar paciente',
              onPressed: () => _abrirFormulario(p),
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
            menu: _menu(p),
            onTap: () => _abrirFormulario(p),
            asCard: true,
          ),
        ),
        if (carregando)
          const AppListSkeleton()
        else if (erro != null)
          AppErrorState(
            title: 'Não foi possível carregar os pacientes',
            message: erro,
            onRetry: _recarregar,
          )
        else if (pacientes.isEmpty)
          const AppEmptyState(
            icon: Icons.manage_search,
            title: 'Nenhum paciente encontrado',
            message:
                'Verifique os dados digitados ou cadastre um novo paciente.',
          )
        else if (pacientes.length > _limite)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: TextButton(
              onPressed: () => setState(() => _limite += _porVez),
              child: const Text('Mostrar mais'),
            ),
          ),
      ],
    );
  }

  Widget _ordenar() => PopupMenuButton<bool>(
    tooltip: 'Ordenar',
    initialValue: _porNome,
    onSelected: (valor) => setState(() => _porNome = valor),
    itemBuilder: (_) => const [
      PopupMenuItem(value: false, child: Text('Relevância')),
      PopupMenuItem(value: true, child: Text('Nome A–Z')),
    ],
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: context.controlHeight),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              'Ordenar: ${_porNome ? 'Nome A–Z' : 'Relevância'}',
              style: Theme.of(
                context,
              ).textTheme.labelLarge!.copyWith(color: context.brand.royal),
            ),
          ),
          Icon(Icons.expand_more, size: 20, color: context.brand.royal),
        ],
      ),
    ),
  );
}
