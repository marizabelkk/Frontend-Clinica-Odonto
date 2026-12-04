part of '../inicio_administrador_view.dart';

class _DadosUsuario {
  const _DadosUsuario({
    required this.nome,
    required this.email,
    required this.perfil,
    this.senha,
    this.matricula,
  });

  final String nome;
  final String email;
  final PerfilUsuario perfil;
  final String? senha;
  final String? matricula;

  /// Sem senha = cadastro de Aluno/Professor por convite enviado por e-mail.
  bool get enviaConvite => senha == null && perfilRecebeConvite(perfil);
}

/// Aluno e Professor definem a própria senha pelo link de ativação.
bool perfilRecebeConvite(PerfilUsuario perfil) =>
    perfil == PerfilUsuario.aluno || perfil == PerfilUsuario.professor;

/// Janela no tablet e no computador; tela inteira no celular.
class _UsuarioForm extends StatefulWidget {
  const _UsuarioForm({
    required this.podeAlterarPerfil,
    required this.telaInteira,
    this.usuario,
  });

  final UsuarioModel? usuario;
  final bool podeAlterarPerfil, telaInteira;

  @override
  State<_UsuarioForm> createState() => _UsuarioFormState();
}

class _UsuarioFormState extends State<_UsuarioForm> {
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  final _matricula = TextEditingController();
  late PerfilUsuario _perfil;
  bool _obscure = true;

  bool get _editando => widget.usuario != null;
  bool get _convite => !_editando && perfilRecebeConvite(_perfil);

  @override
  void initState() {
    super.initState();
    final usuario = widget.usuario;
    _perfil = usuario?.perfil ?? PerfilUsuario.aluno;
    _nome.text = usuario?.nome ?? '';
    _email.text = usuario?.email ?? '';
    _matricula.text = usuario?.matricula ?? '';
  }

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _senha.dispose();
    _matricula.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final titulo = _editando ? 'Editar usuário' : 'Adicionar usuário';
    final salvar = FilledButton(
      onPressed: _salvar,
      child: Text(
        _editando
            ? 'Salvar alterações'
            : _convite
            ? 'Enviar convite'
            : 'Cadastrar',
      ),
    );
    if (!widget.telaInteira) {
      return AlertDialog(
        title: Text(titulo),
        content: SizedBox(
          width: _larguraDialogo,
          child: SingleChildScrollView(child: _campos()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          salvar,
        ],
      );
    }
    return AppOpenForm(
      child: Scaffold(
        appBar: PageHeader(title: titulo),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.pageCompact),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _campos(),
                const SizedBox(height: AppSpacing.xl),
                salvar,
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _campos() => Form(
    key: _formKey,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: 'Nome completo',
          hint: 'Maria Souza',
          icon: Icons.person_outline,
          required: true,
          controller: _nome,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          validator: _obrigatorio,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: 'E-mail institucional',
          hint: InstitutionalEmail.example,
          icon: Icons.mail_outline,
          required: true,
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          validator: (value) {
            if (_convite) return InstitutionalEmail.validator(value);
            if (value == null || value.trim().isEmpty) {
              return 'Informe o e-mail.';
            }
            if (!value.contains('@')) return 'Informe um e-mail válido.';
            return null;
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Perfil', style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 6),
        DropdownButtonFormField<PerfilUsuario>(
          initialValue: _perfil,
          isExpanded: true,
          style: Theme.of(context).textTheme.bodyLarge,
          items: [
            for (final perfil in const [
              PerfilUsuario.aluno,
              PerfilUsuario.professor,
              PerfilUsuario.recepcao,
              PerfilUsuario.responsavelTecnica,
              PerfilUsuario.admin,
            ])
              DropdownMenuItem(value: perfil, child: Text(nomePerfil(perfil))),
          ],
          onChanged: widget.podeAlterarPerfil
              ? (value) {
                  if (value != null) setState(() => _perfil = value);
                }
              : null,
        ),
        if (_perfil == PerfilUsuario.aluno) ...[
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            key: const Key('campo-matricula'),
            label: 'Matrícula (opcional)',
            hint: 'OD2026A',
            icon: Icons.badge_outlined,
            controller: _matricula,
          ),
        ],
        if (!_editando && !_convite) ...[
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            key: const Key('campo-senha'),
            label: 'Senha',
            hint: 'Mínimo de 8 caracteres',
            icon: Icons.lock_outline,
            required: true,
            controller: _senha,
            obscureText: _obscure,
            suffix: BotaoMostrarSenha(
              obscure: _obscure,
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
            validator: _validarSenha,
          ),
        ],
        if (_convite) ...[
          const SizedBox(height: AppSpacing.lg),
          const AppNotice(
            title: 'Convite por e-mail',
            message:
                'Um link exclusivo de ativação será enviado ao e-mail institucional informado. '
                'O próprio usuário define a senha de acesso.',
          ),
        ],
      ],
    ),
  );

  String? _obrigatorio(String? value) =>
      value == null || value.trim().length < 2
      ? 'Informe pelo menos 2 caracteres.'
      : null;

  /// Fora do perfil Aluno o campo fica escondido: mantém o que já estava salvo.
  String? _matriculaParaSalvar() {
    if (_perfil != PerfilUsuario.aluno) return widget.usuario?.matricula;
    final texto = _matricula.text.trim();
    return texto.isEmpty ? null : texto;
  }

  void _salvar() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _DadosUsuario(
        nome: _nome.text.trim(),
        email: _email.text.trim(),
        perfil: _perfil,
        // senha digitada antes de trocar para Aluno/Professor é descartada no convite
        senha: _editando || _convite ? null : _senha.text,
        matricula: _matriculaParaSalvar(),
      ),
    );
  }
}
