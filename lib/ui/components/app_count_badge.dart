import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class AppCountBadge extends StatelessWidget {
  const AppCountBadge(this.count, {this.status, super.key});

  final int count;

  /// Em abas de status, usa a cor de texto do status como fundo.
  final FichaStatus? status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 20, minWidth: 20),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: status == null
            ? context.brand.royal
            : context.status.of(status!).fg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        '$count',
        textAlign: TextAlign.center,
        // Branco no claro; navy no escuro, por contraste.
        style: theme.textTheme.labelSmall!.copyWith(
          color: theme.colorScheme.onPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
