import 'package:flutter/material.dart';

class BotaoVoltar extends StatelessWidget {
  const BotaoVoltar({this.color, super.key});

  final Color? color;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Voltar',
    color: color,
    onPressed: () => Navigator.maybePop(context),
    icon: const Icon(Icons.arrow_back),
  );
}
