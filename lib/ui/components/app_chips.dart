import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Única forma de mostrar o status de uma ficha.
class AppStatusChip extends StatelessWidget {
  const AppStatusChip(this.status, {this.label, super.key});

  final FichaStatus status;

  /// Troca o nome do status (ex.: "3 em correção").
  final String? label;

  @override
  Widget build(BuildContext context) {
    final style = context.status.of(status);
    return _Pill(
      icon: style.icon,
      label: label ?? style.label,
      foreground: style.fg,
      background: style.bg,
      weight: FontWeight.w600,
    );
  }
}

/// Código, matrícula, número de ficha ou perfil.
class AppIdChip extends StatelessWidget {
  const AppIdChip(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _Pill(
      label: label,
      foreground: scheme.onSurface,
      background: scheme.surface,
      border: scheme.outlineVariant,
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.foreground,
    required this.background,
    this.icon,
    this.border,
    this.weight,
  });

  final String label;
  final Color foreground, background;
  final IconData? icon;
  final Color? border;
  final FontWeight? weight;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 28),
    padding: const EdgeInsets.symmetric(
      horizontal: 10,
      vertical: AppSpacing.xs,
    ),
    decoration: BoxDecoration(
      color: background,
      border: border == null ? null : Border.all(color: border!),
      borderRadius: BorderRadius.circular(AppRadius.pill),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: foreground),
          const SizedBox(width: AppSpacing.xs),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium!.copyWith(
              color: foreground,
              fontWeight: weight,
            ),
          ),
        ),
      ],
    ),
  );
}
