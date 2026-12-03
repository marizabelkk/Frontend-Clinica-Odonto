part of '../inicio_administrador_view.dart';

/// Tabela no computador; lista nas telas menores.
class _TabelaUsuarios extends StatelessWidget {
  const _TabelaUsuarios({
    required this.usuarios,
    required this.atualizando,
    required this.onStatusChanged,
    required this.menu,
    required this.search,
    required this.filters,
    required this.primaryAction,
  });

  final List<UsuarioModel> usuarios;
  final Set<int> atualizando;
  final void Function(UsuarioModel usuario, bool ativo) onStatusChanged;
  final List<AppMenuAction> Function(UsuarioModel usuario) menu;
  final Widget search, primaryAction;
  final List<Widget> filters;

  Widget _chave(UsuarioModel usuario) => Semantics(
    label: 'Acesso de ${usuario.nome}',
    child: Switch(
      value: usuario.ativo,
      onChanged: atualizando.contains(usuario.id)
          ? null
          : (ativo) => onStatusChanged(usuario, ativo),
    ),
  );

  @override
  Widget build(BuildContext context) => AppDataTable<UsuarioModel>(
    items: usuarios,
    search: search,
    filters: filters,
    primaryAction: primaryAction,
    columns: [
      AppDataColumn(
        label: 'Nome',
        flex: 5,
        cell: (_, usuario) => AppNameCell(usuario.nome),
      ),
      AppDataColumn(
        label: 'Identificação',
        flex: 5,
        cell: (_, usuario) => Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Text(_identificacao(usuario)),
        ),
      ),
      AppDataColumn(
        label: 'Perfil',
        flex: 4,
        cell: (_, usuario) => AppIdChip(nomePerfil(usuario.perfil)),
      ),
      AppDataColumn(
        label: 'Status',
        flex: 4,
        cell: (_, usuario) => Wrap(
          spacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [_chave(usuario), Text(_status(usuario))],
        ),
      ),
      AppDataColumn(
        label: 'Ações',
        flex: 2,
        alignEnd: true,
        cell: (_, usuario) => AppMoreMenu(menu(usuario)),
      ),
    ],
    listItemBuilder: (_, usuario) => AppListItem(
      title: usuario.nome,
      line1: _identificacao(usuario),
      line2: '${nomePerfil(usuario.perfil)} · ${_status(usuario)}',
      action: _chave(usuario),
      menu: menu(usuario),
      asCard: true,
    ),
  );
}

String _status(UsuarioModel usuario) => usuario.ativo ? 'Ativo' : 'Inativo';

String _identificacao(UsuarioModel usuario) => [
  usuario.email,
  if (usuario.matricula?.isNotEmpty ?? false) 'Matrícula: ${usuario.matricula}',
].join('\n');

/// Nova senha de um usuário, definida pela Coordenação.
class _RedefinirSenhaDialog extends StatefulWidget {
  const _RedefinirSenhaDialog({required this.usuario});

  final UsuarioModel usuario;

  @override
  State<_RedefinirSenhaDialog> createState() => _RedefinirSenhaDialogState();
}

class _RedefinirSenhaDialogState extends State<_RedefinirSenhaDialog> {
  final _formKey = GlobalKey<FormState>();
  final _senha = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _senha.dispose();
    super.dispose();
  }

  void _salvar() {
    if (_formKey.currentState!.validate()) Navigator.pop(context, _senha.text);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Redefinir senha'),
    content: Form(
      key: _formKey,
      child: SizedBox(
        width: _larguraDialogo,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Defina a nova senha de ${widget.usuario.nome}.'),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                label: 'Nova senha',
                hint: 'Mínimo de 8 caracteres',
                icon: Icons.lock_outline,
                required: true,
                controller: _senha,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _salvar(),
                suffix: BotaoMostrarSenha(
                  obscure: _obscure,
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
                validator: _validarSenha,
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _salvar, child: const Text('Salvar senha')),
    ],
  );
}

const _larguraDialogo = 420.0;

String? _validarSenha(String? value) =>
    value == null || value.length < 8 ? 'Use pelo menos 8 caracteres.' : null;
