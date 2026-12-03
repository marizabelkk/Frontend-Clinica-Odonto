import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/storage/local_prefs.dart';
import '../../core/theme/app_theme.dart';
import '../../ui/components/app_notice.dart';
import '../../ui/components/app_responsive.dart';
import '../../ui/components/app_text_field.dart';
import '../../view_models/autenticacao_view_model.dart';
import '../../widgets/botao_alternar_tema.dart';
import 'direcionador_perfil_view.dart';
import 'recuperar_senha_view.dart';
import 'widgets/login_marca.dart';

const _rememberedEmailKey = 'remembered_email';
const _appVersion = 'Versão 1.0.0';

/// Só em desenvolvimento e com `--dart-define=CONTAS_TESTE=true`.
const _showTestAccounts = kDebugMode && bool.fromEnvironment('CONTAS_TESTE');

const _testAccounts = <({String label, String email, String senha})>[
  (label: 'Aluno', email: 'aluno@uninassau.edu.br', senha: 'aluno123'),
  (
    label: 'Professor',
    email: 'professor@uninassau.edu.br',
    senha: 'professor123',
  ),
  (label: 'Recepção', email: 'recepcao@uninassau.edu.br', senha: 'recepcao123'),
  (
    label: 'Coordenadora (Admin)',
    email: 'coordenadora@uninassau.edu.br',
    senha: 'admin123',
  ),
];

class EntrarView extends StatefulWidget {
  const EntrarView({super.key});

  @override
  State<EntrarView> createState() => _LoginViewState();
}

class _LoginViewState extends State<EntrarView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = false;

  @override
  void initState() {
    super.initState();
    _loadRememberedEmail();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadRememberedEmail() async {
    final email = await LocalPrefs.getString(_rememberedEmailKey);
    if (!mounted || email == null || email.isEmpty) return;
    if (_emailController.text.isEmpty) _emailController.text = email;
    setState(() => _rememberMe = true);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AutenticacaoViewModel>();
    final email = _emailController.text.trim();
    final success = await auth.login(
      email: email,
      senha: _passwordController.text,
    );
    if (!success || !mounted) return;

    if (_rememberMe) {
      await LocalPrefs.setString(_rememberedEmailKey, email);
    } else {
      await LocalPrefs.remove(_rememberedEmailKey);
    }
    if (!mounted) return;

    final usuario = auth.usuario;
    if (usuario == null) return;
    await Navigator.of(context).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(
        builder: (_) => DirecionadorPerfilView(usuario: usuario),
      ),
      (_) => false,
    );
  }

  void _openForgotPassword() => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) =>
          RecuperarSenhaView(initialEmail: _emailController.text.trim()),
    ),
  );

  void _openHelp() => ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text(
        'Entre em contato com o suporte da clínica para obter ajuda.',
      ),
    ),
  );

  void _fillTestAccount(String email, String senha) {
    setState(() {
      _emailController.text = email;
      _passwordController.text = senha;
    });
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: context.isExpanded ? _desktop() : _mobile());

  Widget _desktop() => Row(
    children: [
      const Expanded(flex: 46, child: PainelLogin()),
      Expanded(
        flex: 54,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final baixo = box.maxHeight < LoginMedidas.alturaBaixa;
              return Stack(
                children: [
                  SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xxl,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: box.maxHeight,
                        minWidth: double.infinity,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SizedBox(height: baixo ? 72 : 80),
                          Container(
                            constraints: const BoxConstraints(
                              maxWidth: LoginMedidas.larguraCard,
                            ),
                            padding: EdgeInsets.all(
                              baixo ? AppSpacing.xxl : AppSpacing.xxxl,
                            ),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface,
                              border: Border.all(
                                color: Theme.of(
                                  context,
                                ).colorScheme.outlineVariant,
                              ),
                              borderRadius: BorderRadius.circular(
                                LoginMedidas.raioCard,
                              ),
                            ),
                            child: _form(desktop: true),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: AppSpacing.xl,
                            ),
                            child: RodapeLogin(versao: _appVersion),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Positioned(
                    top: AppSpacing.lg,
                    right: AppSpacing.xxl,
                    child: BotaoAlternarTema(),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ],
  );

  Widget _mobile() => SingleChildScrollView(
    child: Column(
      children: [
        const HeaderLogin(),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.lg,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(children: [_form(desktop: false), _footer()]),
          ),
        ),
      ],
    ),
  );

  Widget _footer() => Column(
    children: [
      TextButton(
        onPressed: _openHelp,
        child: const Text(
          'Precisa de ajuda? Fale com o suporte',
          textAlign: TextAlign.center,
        ),
      ),
      Text(
        _appVersion,
        style: Theme.of(
          context,
        ).textTheme.bodySmall!.copyWith(color: context.brand.textSecondary),
      ),
    ],
  );

  /// Campos e botão um pouco maiores, só no login.
  ThemeData _loginTheme(ThemeData theme, {required bool desktop}) {
    final altura = desktop ? 54.0 : 52.0;
    return theme.copyWith(
      // No computador o padrão é compacto e deixaria os campos mais baixos.
      visualDensity: VisualDensity.standard,
      textTheme: theme.textTheme.copyWith(
        labelMedium: theme.textTheme.labelMedium!.copyWith(
          fontSize: desktop ? 14 : 13,
        ),
      ),
      inputDecorationTheme: theme.inputDecorationTheme.copyWith(
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: (altura - 24) / 2,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: Size(64, altura),
          textStyle: theme.textTheme.titleMedium,
        ).merge(theme.filledButtonTheme.style),
      ),
    );
  }

  Widget _form({required bool desktop}) {
    final theme = _loginTheme(Theme.of(context), desktop: desktop);
    final text = theme.textTheme;
    final titulo = desktop ? 32.0 : 26.0;
    final gap = desktop ? 22.0 : 14.0;
    return Theme(
      data: theme,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Bem-vindo(a) de volta!',
              style: text.headlineSmall!.copyWith(
                fontSize: titulo,
                height: desktop ? 40 / 32 : 32 / 26,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Acesse sua conta para continuar.',
              style: text.bodyLarge!.copyWith(
                color: context.brand.textSecondary,
              ),
            ),
            SizedBox(height: gap),
            AppTextField(
              label: 'E-mail institucional',
              hint: 'nome@uninassau.edu.br',
              icon: Icons.mail_outline,
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.username],
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Informe seu e-mail.' : null,
            ),
            SizedBox(height: gap),
            AppTextField(
              label: 'Senha',
              hint: 'Digite sua senha',
              icon: Icons.lock_outline,
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _submit(),
              suffix: IconButton(
                tooltip: _obscurePassword ? 'Mostrar senha' : 'Ocultar senha',
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                ),
              ),
              validator: (v) =>
                  v == null || v.isEmpty ? 'Informe sua senha.' : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            // Wrap: com texto ampliado, o link passa para a linha de baixo.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                InkWell(
                  onTap: () => setState(() => _rememberMe = !_rememberMe),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: MergeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: 48,
                          width: 24,
                          child: Checkbox(
                            value: _rememberMe,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            onChanged: (v) =>
                                setState(() => _rememberMe = v ?? false),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text('Lembrar de mim', style: text.bodyMedium),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                      ],
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _openForgotPassword,
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  child: const Text('Esqueceu sua senha?'),
                ),
              ],
            ),
            Consumer<AutenticacaoViewModel>(
              builder: (context, auth, _) => auth.errorMessage == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Semantics(
                        liveRegion: true,
                        child: AppNotice.error(
                          key: const Key('login-error'),
                          title: auth.errorMessage!,
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: AppSpacing.md),
            Consumer<AutenticacaoViewModel>(
              builder: (context, auth, _) => FilledButton(
                onPressed: auth.isLoading ? null : _submit,
                child: auth.isLoading
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          semanticsLabel: 'Entrando',
                        ),
                      )
                    : const Text('Entrar'),
              ),
            ),
            SizedBox(height: gap),
            AppNotice(
              title: 'Acesso restrito',
              message: desktop
                  ? 'Este sistema é exclusivo para alunos, professores e funcionários da clínica. Use suas credenciais institucionais para acessar.'
                  : 'Exclusivo para alunos, professores e funcionários da clínica. Use suas credenciais institucionais.',
            ),
            if (_showTestAccounts) ...[
              const Divider(height: AppSpacing.xxl),
              Text(
                'Contas de teste',
                textAlign: TextAlign.center,
                style: text.labelSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final account in _testAccounts)
                    ActionChip(
                      label: Text(account.label),
                      onPressed: () =>
                          _fillTestAccount(account.email, account.senha),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
