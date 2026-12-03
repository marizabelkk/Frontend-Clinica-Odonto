import 'package:flutter/material.dart';

class AppDangerButton extends StatelessWidget {
  const AppDangerButton({
    required this.label,
    required this.onPressed,
    this.icon,
    super.key,
  }) : _filled = false;

  /// Somente dentro de diálogo de confirmação.
  const AppDangerButton.filled({
    required this.label,
    required this.onPressed,
    this.icon,
    super.key,
  }) : _filled = true;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool _filled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final iconWidget = icon == null ? null : Icon(icon, size: 20);
    return _filled
        ? FilledButton.icon(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            icon: iconWidget,
            label: Text(label),
          )
        : OutlinedButton.icon(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: scheme.error,
              side: BorderSide(color: scheme.error),
            ),
            icon: iconWidget,
            label: Text(label),
          );
  }
}
