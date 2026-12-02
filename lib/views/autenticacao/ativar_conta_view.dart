import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/institutional_email.dart';
import '../../view_models/autenticacao_view_model.dart';
import 'entrar_view.dart';
import 'widgets/estrutura_autenticacao.dart';

/// Tela aberta pelo link exclusivo enviado por e-mail quando a Coordenação cadastra
/// um Aluno/Professor: o usuário informa a conta institucional e define a senha.
class AtivarContaView extends StatefulWidget {
  const AtivarContaView({required this.token, super.key});

  final String token;

  @override
  State<AtivarContaView> createState() => _AtivarContaViewState();
}

class _AtivarContaViewState extends State<AtivarContaView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscure = true;
  bool _isSaving = false;
  bool _activated = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    final error = await context.read<AutenticacaoViewModel>().activateAccount(
      token: widget.token,
      email: _emailController.text.trim(),
      senha: _passwordController.text,
    );
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _error = error;
      _activated = error == null;
    });
  }

  void _goToLogin() => Navigator.of(context).pushAndRemoveUntil<void>(
    MaterialPageRoute<void>(builder: (_) => const EntrarView()),
    (_) => false,
  );

  @override
  Widget build(BuildContext context) => EstruturaAutenticacao(
    child: _activated ? _success(context) : _form(context),
  );

  Widget _success(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(
          Icons.verified_outlined,
          size: 44,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 12),
        Text(
          'Conta ativada com sucesso',
          textAlign: TextAlign.center,
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          'Enviamos um e-mail de confirmação. Você já pode entrar na plataforma com sua nova senha.',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          style: EstruturaAutenticacao.buttonStyle(context),
          onPressed: _goToLogin,
          child: const Text('Ir para o login'),
        ),
      ],
    );
  }

  Widget _form(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.how_to_reg_outlined, size: 44, color: colors.primary),
          const SizedBox(height: 12),
          Text(
            'Ativar conta',
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Informe sua conta institucional e defina a senha de acesso à plataforma.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 22),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            decoration: EstruturaAutenticacao.decoration(
              context,
              label: 'E-mail institucional',
              hint: InstitutionalEmail.example,
              icon: Icons.mail_outline,
            ),
            validator: InstitutionalEmail.validator,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscure,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            decoration: EstruturaAutenticacao.decoration(
              context,
              label: 'Nova senha',
              hint: 'Mínimo de 8 caracteres',
              icon: Icons.lock_outline,
              suffix: IconButton(
                tooltip: _obscure ? 'Mostrar senha' : 'Ocultar senha',
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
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
          const SizedBox(height: 14),
          TextFormField(
            controller: _confirmController,
            obscureText: _obscure,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            decoration: EstruturaAutenticacao.decoration(
              context,
              label: 'Confirmar senha',
              icon: Icons.lock_outline,
            ),
            validator: (value) => value == _passwordController.text
                ? null
                : 'As senhas não coincidem.',
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              key: const Key('activation-error'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.error,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: 18),
          ElevatedButton(
            style: EstruturaAutenticacao.buttonStyle(context),
            onPressed: _isSaving ? null : _submit,
            child: _isSaving
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Ativar conta'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _isSaving ? null : _goToLogin,
            child: const Text('Ir para o login'),
          ),
        ],
      ),
    );
  }
}
