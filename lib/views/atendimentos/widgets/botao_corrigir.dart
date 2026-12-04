import 'package:flutter/material.dart';

/// Leva o aluno dono à correção da ficha devolvida.
class BotaoCorrigir extends StatelessWidget {
  const BotaoCorrigir({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.tonal(
    style: FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 12),
    ),
    onPressed: onPressed,
    child: const Text('Corrigir ficha', textAlign: TextAlign.center),
  );
}
