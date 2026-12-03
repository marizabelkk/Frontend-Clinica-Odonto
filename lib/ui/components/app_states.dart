import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'app_icon_circle.dart';
import 'app_notice.dart';

class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    required this.icon,
    required this.title,
    this.message,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIconCircle(icon, size: 64),
          const SizedBox(height: AppSpacing.lg),
          Text(title, textAlign: TextAlign.center, style: text.titleMedium),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: text.bodyMedium!.copyWith(
                color: context.brand.textSecondary,
              ),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: AppSpacing.lg),
            action!,
          ],
        ],
      ),
    );
  }
}

class AppErrorState extends StatelessWidget {
  const AppErrorState({
    required this.title,
    required this.onRetry,
    this.message,
    super.key,
  });

  final String title;
  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => AppNotice.error(
    title: title,
    message: message,
    action: OutlinedButton(
      onPressed: onRetry,
      child: const Text('Tentar novamente'),
    ),
  );
}

/// Bloco de carregamento: combine vários na forma do componente final.
class AppSkeleton extends StatelessWidget {
  const AppSkeleton({
    this.width,
    this.height = 16,
    this.radius = AppRadius.sm,
    super.key,
  });

  const AppSkeleton.circle({double size = 44, super.key})
    : width = size,
      height = size,
      radius = AppRadius.pill;

  final double? width;
  final double height, radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: .5),
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

/// Lista em carregamento, na forma de `AppListItem`.
class AppListSkeleton extends StatelessWidget {
  const AppListSkeleton({this.itemCount = 4, super.key});

  final int itemCount;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Carregando',
    child: Column(
      children: [
        for (var i = 0; i < itemCount; i++)
          const Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                AppSkeleton.circle(),
                SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppSkeleton(width: 160),
                      SizedBox(height: AppSpacing.sm),
                      AppSkeleton(height: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

/// Aviso rápido de ação concluída.
void showAppSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
