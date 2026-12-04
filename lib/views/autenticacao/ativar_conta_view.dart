import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/institutional_email.dart';
import '../../core/theme/app_theme.dart';
import '../../ui/components/app_states.dart';
import '../../ui/components/app_text_field.dart';
import '../../ui/components/botao_enviar.dart';
import '../../ui/components/botao_mostrar_senha.dart';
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
    title: 'Ativar conta',
    subtitle: _activated
        ? null
        : 'Informe sua conta institucional e defina a senha de acesso à plataforma.',
    child: _activated ? _success() : _form(),
  );

  Widget _success() => AppEmptyState(
    icon: Icons.verified_outlined,
    title: 'Conta ativada com sucesso',
    message:
        'Enviamos um e-mail de confirmação. Você já pode entrar na plataforma com sua nova senha.',
    action: FilledButton(
      onPressed: _goToLogin,
      child: const Text('Ir para o login'),
    ),
  );

  Widget _form() {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            label: 'E-mail institucional',
            hint: InstitutionalEmail.example,
            icon: Icons.mail_outline,
            validator: InstitutionalEmail.validator,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            controller: _passwordController,
            obscureText: _obscure,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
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
            label: 'Confirmar senha',
            icon: Icons.lock_outline,
            validator: (value) => value == _passwordController.text
                ? null
                : 'As senhas não coincidem.',
          ),
          if (_error != null)
            ErroAutenticacao(_error!, key: const Key('activation-error')),
          const SizedBox(height: AppSpacing.xl),
          BotaoEnviar(
            label: 'Ativar conta',
            loading: _isSaving,
            onPressed: _submit,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: _isSaving ? null : _goToLogin,
            child: const Text('Ir para o login'),
          ),
        ],
      ),
    );
  }
}
