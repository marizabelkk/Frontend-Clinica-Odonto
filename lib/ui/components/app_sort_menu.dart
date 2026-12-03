import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'app_responsive.dart';

/// Escolha da ordem de uma lista.
class AppSortMenu<T> extends StatelessWidget {
  const AppSortMenu({
    required this.value,
    required this.options,
    required this.onChanged,
    super.key,
  });

  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final color = context.brand.royal;
    return PopupMenuButton<T>(
      tooltip: 'Ordenar',
      initialValue: value,
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final option in options.entries)
          PopupMenuItem(value: option.key, child: Text(option.value)),
      ],
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: context.controlHeight),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                'Ordenar: ${options[value]}',
                style: Theme.of(
                  context,
                ).textTheme.labelLarge!.copyWith(color: color),
              ),
            ),
            Icon(Icons.expand_more, size: 20, color: color),
          ],
        ),
      ),
    );
  }
}
