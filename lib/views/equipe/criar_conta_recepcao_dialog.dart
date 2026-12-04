import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../ui/components/components.dart';
import '../../view_models/equipe_view_model.dart';

/// Cria uma conta da Recepção já ativa. Verdadeiro quando a conta foi criada.
Future<bool> criarContaRecepcao(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<EquipeViewModel>(),
        child: const CriarContaRecepcaoDialog(),
      ),
    ) ??
    false;

class CriarContaRecepcaoDialog extends StatefulWidget {
  const CriarContaRecepcaoDialog({super.key});

  @override
  State<CriarContaRecepcaoDialog> createState() =>
      _CriarContaRecepcaoDialogState();
}

class _CriarContaRecepcaoDialogState extends State<CriarContaRecepcaoDialog> {
  final _form = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  bool _oculta = true;
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _criar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _erro = null);
    final erro = await context.read<EquipeViewModel>().criarRecepcao(
      nome: _nome.text.trim(),
      email: _email.text.trim(),
      senha: _senha.text,
    );
    if (!mounted) return;
    if (erro == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _erro = erro);
    }
  }

  @override
  Widget build(BuildContext context) {
    final criando = context.watch<EquipeViewModel>().criandoConta;
    return AlertDialog(
      title: const Text('Criar conta da Recepção'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.lg,
              children: [
                AppTextField(
                  label: 'Nome completo',
                  icon: Icons.person_outline,
                  required: true,
                  controller: _nome,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (valor) => valor == null || valor.trim().length < 2
                      ? 'Informe pelo menos 2 caracteres.'
                      : null,
                ),
                AppTextField(
                  label: 'E-mail',
                  icon: Icons.mail_outline,
                  required: true,
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: (valor) {
                    if (valor == null || valor.trim().isEmpty) {
                      return 'Informe o e-mail.';
                    }
                    return valor.contains('@')
                        ? null
                        : 'Informe um e-mail válido.';
                  },
                ),
                AppTextField(
                  label: 'Senha inicial',
                  hint: 'Mínimo de 8 caracteres',
                  icon: Icons.lock_outline,
                  required: true,
                  controller: _senha,
                  obscureText: _oculta,
                  suffix: BotaoMostrarSenha(
                    obscure: _oculta,
                    onPressed: () => setState(() => _oculta = !_oculta),
                  ),
                  validator: (valor) => valor == null || valor.length < 8
                      ? 'Use pelo menos 8 caracteres.'
                      : null,
                ),
                const AppNotice(
                  title: 'Somente Recepção',
                  message:
                      'A conta só cadastra e edita pacientes. Entregue a '
                      'senha inicial à pessoa, que pode trocá-la depois.',
                ),
                if (_erro != null)
                  Text(
                    _erro!,
                    style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: criando ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: criando ? null : _criar,
          child: const Text('Criar conta'),
        ),
      ],
    );
  }
}
