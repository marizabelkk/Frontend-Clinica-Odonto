import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/institutional_email.dart';
import '../../core/theme/app_theme.dart';
import '../../ui/components/app_text_field.dart';
import '../../view_models/autenticacao_view_model.dart';
import 'widgets/estrutura_autenticacao.dart';
import 'redefinir_senha_view.dart';

/// Passo 1 da recuperação: pede o código de 6 dígitos, enviado por e-mail.
class RecuperarSenhaView extends StatefulWidget {
  const RecuperarSenhaView({this.initialEmail = '', super.key});

  final String initialEmail;

  @override
  State<RecuperarSenhaView> createState() => _RecuperarSenhaViewState();
}

class _RecuperarSenhaViewState extends State<RecuperarSenhaView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController = TextEditingController(
    text: widget.initialEmail,
  );
  bool _isSending = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSending = true;
      _error = null;
    });
    final email = _emailController.text.trim();
    final error = await context
        .read<AutenticacaoViewModel>()
        .requestPasswordReset(email);
    if (!mounted) return;
    setState(() {
      _isSending = false;
      _error = error;
    });
    if (error == null) _goToReset(email, codeSent: true);
  }

  void _goToReset(String email, {required bool codeSent}) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => RedefinirSenhaView(email: email, codeSent: codeSent),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return EstruturaAutenticacao(
      title: 'Recuperar senha',
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ApoioAutenticacao(
              'Informe o e-mail institucional da sua conta. Enviaremos um código de 6 dígitos para redefinir a senha.',
            ),
            const SizedBox(height: AppSpacing.xl),
            AppTextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              onFieldSubmitted: (_) => _send(),
              label: 'E-mail institucional',
              hint: InstitutionalEmail.example,
              icon: Icons.mail_outline,
              validator: InstitutionalEmail.validator,
            ),
            if (_error != null)
              ErroAutenticacao(_error!, key: const Key('forgot-error')),
            const SizedBox(height: AppSpacing.xl),
            BotaoEnviar(
              label: 'Enviar código',
              loading: _isSending,
              onPressed: _send,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: _isSending
                  ? null
                  : () => _goToReset(
                      _emailController.text.trim(),
                      codeSent: false,
                    ),
              child: const Text('Já tenho um código'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                EstruturaAutenticacao.dentroDoApp(context)
                    ? 'Voltar ao perfil'
                    : 'Voltar ao login',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
