import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/institutional_email.dart';
import '../../core/theme/app_theme.dart';
import '../../models/dashboard_coordenacao_model.dart';
import '../../models/usuario_model.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_destinations.dart';
import '../../ui/shell/app_headers.dart';
import '../../ui/shell/app_shell_scope.dart';
import '../../view_models/administracao_usuarios_view_model.dart';
import '../../view_models/autenticacao_view_model.dart';
import '../../view_models/dashboard_coordenacao_view_model.dart';
import '../../widgets/botao_alternar_tema.dart';
import '../autenticacao/widgets/estrutura_autenticacao.dart'
    show BotaoMostrarSenha;
import '../perfil/perfil_view.dart' show nomePerfil;
import 'widgets/fichas_por_status.dart';

part 'widgets/admin_user_components.dart';
part 'widgets/resumo_clinica.dart';
part 'widgets/usuario_form_dialog.dart';

/// Início da Coordenação: resumo da clínica e usuários.
class InicioAdministradorView extends StatefulWidget {
  const InicioAdministradorView({super.key});

  @override
  State<InicioAdministradorView> createState() =>
      _InicioAdministradorViewState();
}

class _InicioAdministradorViewState extends State<InicioAdministradorView>
    with AppTabAware {
  final _busca = TextEditingController();
  PerfilUsuario? _perfilSelecionado;
  bool _mostrarTodas = false;

  static const _limite = 5;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _carregar();
    });
  }

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  @override
  void onTabResumed() => _carregar();

  void _carregar() {
    _carregarResumo();
    _carregarUsuarios();
  }

  Future<void> _carregarResumo() =>
      context.read<DashboardCoordenacaoViewModel>().load(PeriodoPainel.mes);

  Future<void> _carregarUsuarios() =>
      context.read<AdministracaoUsuariosViewModel>().loadUsers();

  Future<void> _alterarStatus(UsuarioModel usuario, bool ativo) async {
    final viewModel = context.read<AdministracaoUsuariosViewModel>();
    if (!ativo) {
      final confirmado = await _confirmar(
        titulo: 'Desativar usuário?',
        texto:
            '${usuario.nome} não poderá entrar no sistema até ser ativado de novo.',
        acao: 'Desativar',
      );
      if (!confirmado || !mounted) return;
    }
    if (viewModel.usuariosAtualizando.contains(usuario.id)) return;
    await viewModel.updateUserStatus(usuario.id, ativo: ativo);
    if (mounted) _showOperationFeedback(viewModel);
  }

  Future<void> _adicionarUsuario() async {
    final dados = await _abrirFormulario();
    if (dados == null || !mounted) return;
    final viewModel = context.read<AdministracaoUsuariosViewModel>();
    if (dados.enviaConvite) {
      await viewModel.inviteUser(
        nome: dados.nome,
        email: dados.email,
        perfil: dados.perfil,
        matricula: dados.matricula,
      );
    } else {
      await viewModel.createUser(
        nome: dados.nome,
        email: dados.email,
        senha: dados.senha!,
        perfil: dados.perfil,
        matricula: dados.matricula,
      );
    }
    if (mounted) _showOperationFeedback(viewModel);
  }

  Future<void> _editarUsuario(UsuarioModel usuario) async {
    final actorId = context.read<AutenticacaoViewModel>().usuario?.id;
    final dados = await _abrirFormulario(
      usuario: usuario,
      podeAlterarPerfil: actorId != usuario.id,
    );
    if (dados == null || !mounted) return;
    final viewModel = context.read<AdministracaoUsuariosViewModel>();
    await viewModel.updateUser(
      id: usuario.id,
      nome: dados.nome,
      email: dados.email,
      perfil: dados.perfil,
      matricula: dados.matricula,
    );
    if (mounted) _showOperationFeedback(viewModel);
  }

  Future<void> _redefinirSenha(UsuarioModel usuario) async {
    final senha = await showDialog<String>(
      context: context,
      builder: (_) => _RedefinirSenhaDialog(usuario: usuario),
    );
    if (senha == null || !mounted) return;
    final viewModel = context.read<AdministracaoUsuariosViewModel>();
    await viewModel.updateUser(
      id: usuario.id,
      nome: usuario.nome,
      email: usuario.email,
      perfil: usuario.perfil,
      matricula: usuario.matricula,
      senha: senha,
    );
    if (mounted) {
      _showOperationFeedback(viewModel, sucesso: 'Senha redefinida.');
    }
  }

  Future<_DadosUsuario?> _abrirFormulario({
    UsuarioModel? usuario,
    bool podeAlterarPerfil = true,
  }) {
    final telaInteira = context.isCompact;
    Widget form(BuildContext _) => _UsuarioForm(
      usuario: usuario,
      podeAlterarPerfil: podeAlterarPerfil,
      telaInteira: telaInteira,
    );
    return telaInteira
        ? Navigator.of(
            context,
          ).push(MaterialPageRoute<_DadosUsuario>(builder: form))
        : showDialog<_DadosUsuario>(context: context, builder: form);
  }

  Future<bool> _confirmar({
    required String titulo,
    required String texto,
    required String acao,
  }) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(titulo),
          content: Text(texto),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            AppDangerButton.filled(
              label: acao,
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _excluirUsuario(UsuarioModel usuario) async {
    final confirmado = await _confirmar(
      titulo: 'Excluir usuário',
      texto:
          'Tem certeza que deseja excluir ${usuario.nome}? Essa ação não pode ser desfeita. Usuários com registros vinculados devem ser inativados.',
      acao: 'Excluir',
    );
    if (!confirmado || !mounted) return;
    final viewModel = context.read<AdministracaoUsuariosViewModel>();
    await viewModel.deleteUser(usuario.id);
    if (mounted) _showOperationFeedback(viewModel);
  }

  void _showOperationFeedback(
    AdministracaoUsuariosViewModel viewModel, {
    String? sucesso,
  }) {
    // Ativar, desativar ou excluir muda as contas somadas no resumo.
    if (viewModel.operationErrorMessage == null) _carregarResumo();
    final message =
        viewModel.operationErrorMessage ?? sucesso ?? viewModel.successMessage;
    if (message != null) showAppSnackBar(context, message);
    viewModel.clearOperationFeedback();
  }

  static const _perfis = <(PerfilUsuario?, String)>[
    (null, 'Todos'),
    (PerfilUsuario.aluno, 'Alunos'),
    (PerfilUsuario.professor, 'Professores'),
    (PerfilUsuario.recepcao, 'Recepção'),
    (PerfilUsuario.admin, 'Coordenação'),
  ];

  List<AppMenuAction> _menu(UsuarioModel usuario) => [
    AppMenuAction('Editar', () => _editarUsuario(usuario)),
    AppMenuAction('Redefinir senha', () => _redefinirSenha(usuario)),
    AppMenuAction(
      usuario.ativo ? 'Desativar' : 'Ativar',
      () => _alterarStatus(usuario, !usuario.ativo),
    ),
    AppMenuAction('Excluir', () => _excluirUsuario(usuario), destructive: true),
  ];

  List<UsuarioModel> _listaFiltrada(List<UsuarioModel> usuarios) {
    final termo = _semAcento(_busca.text.trim());
    return usuarios
        .where(
          (usuario) =>
              (_perfilSelecionado == null ||
                  usuario.perfil == _perfilSelecionado) &&
              [
                usuario.nome,
                usuario.email,
                usuario.matricula ?? '',
              ].any((campo) => _semAcento(campo).contains(termo)),
        )
        .toList(growable: false);
  }

  static String _semAcento(String texto) {
    const com = 'áàâãäéèêëíìîïóòôõöúùûüç';
    const sem = 'aaaaaeeeeiiiiooooouuuuc';
    return texto.toLowerCase().split('').map((letra) {
      final i = com.indexOf(letra);
      return i < 0 ? letra : sem[i];
    }).join();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AdministracaoUsuariosViewModel>();
    final nome =
        context.watch<AutenticacaoViewModel>().usuario?.nome.split(' ').first ??
        'Coordenação';
    const linhaPerfil = 'Coordenação · Clínica-escola de Odontologia';
    final expanded = context.isExpanded, compact = context.isCompact;
    final resumo = _ResumoClinica(onTentarNovamente: _carregarResumo);

    return Scaffold(
      appBar: expanded
          ? AppTopBar(
              title: 'Olá, $nome!',
              themeButton: Row(
                mainAxisSize: MainAxisSize.min,
                children: [_atualizar(), const BotaoAlternarTema()],
              ),
            )
          : compact
          ? null
          : PageHeader(
              title: 'Olá, $nome!',
              subtitle: linhaPerfil,
              actions: [
                _atualizar(color: Colors.white),
                const BotaoAlternarTema(color: Colors.white),
              ],
            ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            if (compact)
              HeroHeader(
                firstName: nome,
                profileLine: linhaPerfil,
                overlap: resumo,
              ),
            Padding(
              padding: EdgeInsets.all(
                expanded ? AppSpacing.pageExpanded : AppSpacing.pageCompact,
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSpacing.maxContentWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (expanded) ...[
                        Text(
                          linhaPerfil,
                          style: Theme.of(context).textTheme.bodyMedium!
                              .copyWith(color: context.brand.textSecondary),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      if (!compact) ...[
                        resumo,
                        const SizedBox(height: AppSpacing.xl),
                      ],
                      _usuarios(viewModel),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _atualizar({Color? color}) => IconButton(
    tooltip: 'Atualizar',
    onPressed: _carregar,
    color: color,
    icon: const Icon(Icons.refresh),
  );

  Widget _usuarios(AdministracaoUsuariosViewModel viewModel) {
    final text = Theme.of(context).textTheme;
    // Ao recarregar, a lista atual continua na tela.
    final carregando = viewModel.isLoading && viewModel.usuarios.isEmpty;
    final erro = viewModel.loadErrorMessage;
    final temLista = !carregando && erro == null;
    final encontrados = temLista
        ? _listaFiltrada(viewModel.usuarios)
        : const <UsuarioModel>[];
    final filtrando = _perfilSelecionado != null || _busca.text.isNotEmpty;
    // A busca mostra tudo o que encontrou.
    final cortar =
        !_mostrarTodas && _busca.text.isEmpty && encontrados.length > _limite;
    int total(PerfilUsuario? perfil) => perfil == null
        ? viewModel.usuarios.length
        : viewModel.usuarios.where((u) => u.perfil == perfil).length;
    final filtros = [
      for (final (perfil, label) in _perfis)
        ChoiceChip(
          label: Text(temLista ? '$label · ${total(perfil)}' : label),
          selected: _perfilSelecionado == perfil,
          onSelected: (_) => setState(() => _perfilSelecionado = perfil),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Usuários', style: text.titleLarge),
                  if (temLista)
                    Text(
                      contagem(
                        viewModel.usuarios.length,
                        'conta cadastrada',
                        'contas cadastradas',
                      ),
                      style: text.bodyMedium!.copyWith(
                        color: context.brand.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            if (context.isCompact) _atualizar(),
            const SizedBox(width: AppSpacing.sm),
            FilledButton.icon(
              onPressed: viewModel.isSaving ? null : _adicionarUsuario,
              icon: const Icon(Icons.person_add_alt_1, size: 20),
              label: const Text('Adicionar'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _TabelaUsuarios(
          usuarios: cortar ? encontrados.take(_limite).toList() : encontrados,
          atualizando: viewModel.usuariosAtualizando,
          onStatusChanged: _alterarStatus,
          menu: _menu,
          search: AppSearchField(
            controller: _busca,
            hint: 'Buscar por nome, e-mail ou matrícula',
            onChanged: (_) => setState(() {}),
          ),
          filters: context.isExpanded
              ? filtros
              : [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(spacing: AppSpacing.sm, children: filtros),
                  ),
                ],
        ),
        if (cortar) ...[
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: () => setState(() => _mostrarTodas = true),
            child: Text('Ver as ${encontrados.length} contas'),
          ),
        ],
        if (carregando)
          const AppListSkeleton()
        else if (erro != null)
          AppErrorState(title: erro, onRetry: _carregarUsuarios)
        else if (encontrados.isEmpty)
          AppEmptyState(
            icon: Icons.manage_accounts_outlined,
            title: 'Nenhum usuário encontrado.',
            message: filtrando ? 'Confira a busca ou o filtro.' : null,
          ),
      ],
    );
  }
}
