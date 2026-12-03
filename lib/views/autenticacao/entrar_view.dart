import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/storage/local_prefs.dart';
import '../../core/theme/app_theme.dart';
import '../../ui/components/app_icon_circle.dart';
import '../../ui/components/app_notice.dart';
import '../../ui/components/app_responsive.dart';
import '../../ui/components/app_text_field.dart';
import '../../ui/shell/app_logo.dart';
import '../../view_models/autenticacao_view_model.dart';
import '../../widgets/botao_alternar_tema.dart';
import 'direcionador_perfil_view.dart';
import 'recuperar_senha_view.dart';

const _rememberedEmailKey = 'remembered_email';
const _appVersion = 'Versão 1.0.0';

/// Só em desenvolvimento e com `--dart-define=CONTAS_TESTE=true`.
const _showTestAccounts = kDebugMode && bool.fromEnvironment('CONTAS_TESTE');

const _testAccounts = <({String label, String email, String senha})>[
  (label: 'Aluno', email: 'aluno@uninassau.edu.br', senha: 'aluno123'),
  (label: 'Professor', email: 'professor@uninassau.edu.br', senha: 'professor123'),
  (label: 'Recepção', email: 'recepcao@uninassau.edu.br', senha: 'recepcao123'),
  (label: 'Coordenadora (Admin)', email: 'coordenadora@uninassau.edu.br', senha: 'admin123'),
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
    final success = await auth.login(email: email, senha: _passwordController.text);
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
      MaterialPageRoute<void>(builder: (_) => DirecionadorPerfilView(usuario: usuario)),
      (_) => false,
    );
  }

  void _openForgotPassword() => Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => RecuperarSenhaView(initialEmail: _emailController.text.trim())),
      );

  void _openHelp() => ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Entre em contato com o suporte da clínica para obter ajuda.')),
      );

  void _fillTestAccount(String email, String senha) {
    setState(() { _emailController.text = email; _passwordController.text = senha; });
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: context.isExpanded ? _desktop() : _mobile());

  Widget _desktop() => Row(
    children: [
      const Expanded(flex: 45, child: _BrandPanel()),
      Expanded(
        flex: 55,
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  child: Column(
                    children: [
                      SizedBox(
                        width: 440,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(40),
                            child: _form(),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _footer(),
                    ],
                  ),
                ),
              ),
              const Positioned(
                top: AppSpacing.lg,
                right: AppSpacing.lg,
                child: BotaoAlternarTema(),
              ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _mobile() => SingleChildScrollView(
    child: Column(
      children: [
        const _BrandHeader(),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              children: [
                _form(),
                const SizedBox(height: AppSpacing.lg),
                _footer(),
              ],
            ),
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
        style: Theme.of(context).textTheme.bodySmall!.copyWith(
          color: context.brand.textSecondary,
        ),
      ),
    ],
  );

  Widget _form() {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Bem-vindo(a) de volta!', style: text.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Acesse sua conta para continuar.',
            style: text.bodyMedium!.copyWith(
              color: context.brand.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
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
          const SizedBox(height: AppSpacing.lg),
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
                      Checkbox(
                        value: _rememberMe,
                        onChanged: (v) =>
                            setState(() => _rememberMe = v ?? false),
                      ),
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
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                ),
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
          const SizedBox(height: AppSpacing.lg),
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
          const SizedBox(height: AppSpacing.xl),
          const AppNotice(
            title: 'Acesso restrito',
            message:
                'Este sistema é exclusivo para alunos, professores e funcionários da clínica. Use suas credenciais institucionais para acessar.',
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
    );
  }
}

/// Header do login no mobile: o único com base curva.
class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final curve = Radius.elliptical(MediaQuery.sizeOf(context).width / 2, 48);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(bottom: 56),
      decoration: BoxDecoration(
        color: context.brand.navy,
        borderRadius: BorderRadius.vertical(bottom: curve),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const Align(
              alignment: Alignment.centerRight,
              child: BotaoAlternarTema(color: Colors.white),
            ),
            const AppLogo(size: 72),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Clínica Odonto',
              textAlign: TextAlign.center,
              style: text.displaySmall!.copyWith(color: Colors.white),
            ),
            Text(
              'Prontuário Digital',
              style: text.bodyMedium!.copyWith(color: onNavySecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            const _GoldLine(),
          ],
        ),
      ),
    );
  }
}

/// Painel de marca do login no desktop.
class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  static const _benefits = [
    (Icons.assignment_outlined, 'Acompanhamento dos atendimentos'),
    (Icons.fact_check_outlined, 'Revisão e aprovação das fichas'),
    (Icons.description_outlined, 'Histórico completo dos pacientes'),
    (Icons.bar_chart_outlined, 'Mais organização para a clínica-escola'),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final brand = context.brand;
    return ColoredBox(
      color: brand.navy,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xxxl),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (box.maxHeight - AppSpacing.xxxl * 2).clamp(
                  0,
                  double.infinity,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const AppLogo(),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Clínica Odonto',
                              style: text.titleMedium!.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Prontuário Digital',
                              style: text.bodySmall!.copyWith(
                                color: onNavySecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xxl,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            TextSpan(
                              text: 'Ensino que transforma ',
                              children: [
                                TextSpan(
                                  text: 'sorrisos',
                                  style: TextStyle(color: brand.gold),
                                ),
                              ],
                            ),
                            style: text.displaySmall!.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            'Um sistema pensado para apoiar a formação acadêmica, integrando alunos, professores e pacientes em um só lugar.',
                            style: text.bodyLarge!.copyWith(
                              color: onNavySecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxl),
                          for (final (icon, label) in _benefits)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.lg,
                              ),
                              child: Row(
                                children: [
                                  AppIconCircle(
                                    icon,
                                    backgroundColor: AppBrandColors
                                        .light
                                        .navyLight
                                        .withValues(alpha: .15),
                                    foregroundColor: brand.gold,
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Text(
                                      label,
                                      style: text.bodyMedium!.copyWith(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _GoldLine(),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Cuidando de hoje,\nformando o amanhã.',
                        style: text.bodyLarge!.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GoldLine extends StatelessWidget {
  const _GoldLine();

  @override
  Widget build(BuildContext context) =>
      Container(width: 32, height: 3, color: context.brand.gold);
}
