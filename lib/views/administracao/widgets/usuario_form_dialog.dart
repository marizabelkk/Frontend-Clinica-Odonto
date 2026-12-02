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

class _UsuarioFormDialog extends StatefulWidget {
  const _UsuarioFormDialog({this.usuario, required this.podeAlterarPerfil});

  final UsuarioModel? usuario;
  final bool podeAlterarPerfil;

  @override
  State<_UsuarioFormDialog> createState() => _UsuarioFormDialogState();
}

class _UsuarioFormDialogState extends State<_UsuarioFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  final _matricula = TextEditingController();
  late PerfilUsuario _perfil;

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
    final editando = widget.usuario != null;
    final convite = !editando && perfilRecebeConvite(_perfil);
    return AlertDialog(
      title: Text(editando ? 'Editar usuário' : 'Adicionar usuário'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nome,
                  decoration: const InputDecoration(labelText: 'Nome completo'),
                  textCapitalization: TextCapitalization.words,
                  validator: _obrigatorio,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _email,
                  decoration: const InputDecoration(labelText: 'E-mail'),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (convite) return InstitutionalEmail.validator(value);
                    if (value == null || value.trim().isEmpty) {
                      return 'Informe o e-mail.';
                    }
                    if (!value.contains('@')) {
                      return 'Informe um e-mail válido.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                if (!convite) ...[
                  TextFormField(
                    controller: _senha,
                    decoration: InputDecoration(
                      labelText: editando ? 'Nova senha (opcional)' : 'Senha',
                    ),
                    obscureText: true,
                    validator: (value) {
                      if (!editando && (value == null || value.length < 8)) {
                        return 'Use pelo menos 8 caracteres.';
                      }
                      if (editando &&
                          value != null &&
                          value.isNotEmpty &&
                          value.length < 8) {
                        return 'Use pelo menos 8 caracteres.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                ],
                TextFormField(
                  controller: _matricula,
                  decoration: const InputDecoration(
                    labelText: 'Matrícula (opcional)',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<PerfilUsuario>(
                  initialValue: _perfil,
                  decoration: const InputDecoration(labelText: 'Perfil'),
                  items: const [
                    DropdownMenuItem(
                      value: PerfilUsuario.aluno,
                      child: Text('Aluno'),
                    ),
                    DropdownMenuItem(
                      value: PerfilUsuario.professor,
                      child: Text('Professor'),
                    ),
                    DropdownMenuItem(
                      value: PerfilUsuario.recepcao,
                      child: Text('Recepção'),
                    ),
                    DropdownMenuItem(
                      value: PerfilUsuario.admin,
                      child: Text('Coordenação'),
                    ),
                  ],
                  onChanged: widget.podeAlterarPerfil
                      ? (value) {
                          if (value != null) setState(() => _perfil = value);
                        }
                      : null,
                ),
                if (convite) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Um link exclusivo de ativação será enviado ao e-mail institucional informado. '
                    'O próprio usuário define a senha de acesso.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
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
        FilledButton(
          onPressed: _salvar,
          child: Text(
            editando
                ? 'Salvar alterações'
                : convite
                ? 'Enviar convite'
                : 'Cadastrar',
          ),
        ),
      ],
    );
  }

  String? _obrigatorio(String? value) =>
      value == null || value.trim().length < 2
      ? 'Informe pelo menos 2 caracteres.'
      : null;

  void _salvar() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _DadosUsuario(
        nome: _nome.text.trim(),
        email: _email.text.trim(),
        perfil: _perfil,
        // senha digitada antes de trocar para Aluno/Professor é descartada no convite
        senha:
            _senha.text.isEmpty ||
                (widget.usuario == null && perfilRecebeConvite(_perfil))
            ? null
            : _senha.text,
        matricula: _matricula.text.trim().isEmpty
            ? null
            : _matricula.text.trim(),
      ),
    );
  }
}
