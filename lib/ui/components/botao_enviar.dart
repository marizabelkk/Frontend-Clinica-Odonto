import 'package:flutter/material.dart';

/// Botão principal, com indicador enquanto envia.
class BotaoEnviar extends StatelessWidget {
  const BotaoEnviar({
    required this.label,
    required this.loading,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: loading ? null : onPressed,
    child: loading
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              semanticsLabel: 'Enviando',
            ),
          )
        : Text(label),
  );
}
