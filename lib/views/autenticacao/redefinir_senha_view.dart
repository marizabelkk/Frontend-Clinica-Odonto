import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/institutional_email.dart';
import '../../core/theme/app_theme.dart';
import '../../ui/components/app_notice.dart';
import '../../ui/components/app_text_field.dart';
import '../../ui/components/botao_enviar.dart';
import '../../ui/components/botao_mostrar_senha.dart';
import '../../view_models/autenticacao_view_model.dart';
import 'widgets/estrutura_autenticacao.dart';

/// Passo 2 da recuperação: código recebido por e-mail + nova senha.
class RedefinirSenhaView extends StatefulWidget {
  const RedefinirSenhaView({
    required this.email,
    this.codeSent = false,
    super.key,
  });

  final String email;

  /// True quando acabamos de pedir o código (mostra o aviso de envio).
  final bool codeSent;

  @override
  State<RedefinirSenhaView> createState() => _RedefinirSenhaViewState();
}

class _RedefinirSenhaViewState extends State<RedefinirSenhaView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController = TextEditingController(
    text: widget.email,
  );
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscure = true;
  bool _isSaving = false;
  bool _isResending = false;
  String? _error;
  String? _info;

  @override
  void initState() {
    super.initState();
    if (widget.codeSent) {
      _info =
          'Se o e-mail estiver cadastrado, o código chegará em instantes. Ele vale por poucos minutos.';
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    final error = await context.read<AutenticacaoViewModel>().resetPassword(
      email: _emailController.text.trim(),
      codigo: _codeController.text.trim(),
      novaSenha: _passwordController.text,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).popUntil((route) => route.isFirst);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Senha redefinida com sucesso. Entre com a nova senha.'),
      ),
    );
  }

  Future<void> _resend() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Informe o e-mail para reenviar o código.');
      return;
    }
    setState(() {
      _isResending = true;
      _error = null;
    });
    final error = await context
        .read<AutenticacaoViewModel>()
        .requestPasswordReset(email);
    if (!mounted) return;
    setState(() {
      _isResending = false;
      _error = error;
      _info = error == null
          ? 'Pedido enviado. Se já havia um código recente, aguarde 1 minuto para solicitar outro.'
          : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return EstruturaAutenticacao(
      title: 'Nova senha',
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_info != null) ...[
              AppNotice(
                key: const Key('reset-info'),
                title: 'Confira seu e-mail',
                message: _info,
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
            AppTextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              label: 'E-mail institucional',
              icon: Icons.mail_outline,
              validator: InstitutionalEmail.validator,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              controller: _codeController,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              label: 'Código de 6 dígitos',
              icon: Icons.pin_outlined,
              validator: (value) => (value ?? '').trim().length == 6
                  ? null
                  : 'Informe os 6 dígitos do código.',
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              controller: _passwordController,
              obscureText: _obscure,
              textInputAction: TextInputAction.next,
              label: 'Nova senha',
              hint: 'Mínimo de 8 caracteres',
              icon: Icons.lock_outline,
              suffix: BotaoMostrarSenha(
                obscure: _obscure,
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
              validator: (value) {
                final text = value ?? '';
                if (text.length < 8) return 'Use pelo menos 8 caracteres.';
                if (utf8.encode(text).length > 72) {
                  return 'A senha deve ter no máximo 72 bytes.';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              controller: _confirmController,
              obscureText: _obscure,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              label: 'Confirmar nova senha',
              icon: Icons.lock_outline,
              validator: (value) => value == _passwordController.text
                  ? null
                  : 'As senhas não coincidem.',
            ),
            if (_error != null)
              ErroAutenticacao(_error!, key: const Key('reset-error')),
            const SizedBox(height: AppSpacing.xl),
            BotaoEnviar(
              label: 'Redefinir senha',
              loading: _isSaving,
              onPressed: _submit,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: _isResending || _isSaving ? null : _resend,
              child: Text(_isResending ? 'Enviando...' : 'Reenviar código'),
            ),
          ],
        ),
      ),
    );
  }
}
