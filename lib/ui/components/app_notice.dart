import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class AppNotice extends StatelessWidget {
  const AppNotice({
    required this.title,
    this.message,
    this.onTap,
    this.action,
    super.key,
  }) : _error = false;

  const AppNotice.error({
    required this.title,
    this.message,
    this.onTap,
    this.action,
    super.key,
  }) : _error = true;

  final String title;
  final String? message;
  final VoidCallback? onTap;

  /// Botão opcional abaixo do texto.
  final Widget? action;
  final bool _error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.brand;
    return Material(
      color: _error ? brand.dangerBg : brand.navyLight,
      clipBehavior: Clip.antiAlias,
      borderRadius: const BorderRadius.horizontal(
        right: Radius.circular(AppRadius.md),
      ),
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: _error ? brand.danger : brand.gold,
                width: 3,
              ),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                _error ? Icons.error_outline : Icons.info_outline,
                color: _error ? brand.danger : theme.colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    if (message != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        message!,
                        style: theme.textTheme.bodyMedium!.copyWith(
                          color: brand.textSecondary,
                        ),
                      ),
                    ],
                    if (action != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      action!,
                    ],
                  ],
                ),
              ),
              if (onTap != null)
                Icon(Icons.chevron_right, color: brand.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
