import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'app_card.dart';
import 'app_icon_circle.dart';

class AppKpiCard extends StatelessWidget {
  const AppKpiCard({
    required IconData this.icon,
    required this.value,
    required this.label,
    this.caption,
    this.onTap,
    super.key,
  }) : status = null;

  /// Ícone e cores do círculo vêm de `context.status`.
  const AppKpiCard.status({
    required FichaStatus this.status,
    required this.value,
    required this.label,
    this.caption,
    this.onTap,
    super.key,
  }) : icon = null;

  final IconData? icon;
  final FichaStatus? status;
  final String value, label;
  final String? caption;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final style = status == null ? null : context.status.of(status!);
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIconCircle(
                style?.icon ?? icon!,
                backgroundColor: style?.bg,
                foregroundColor: style?.fg,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(value, style: text.displaySmall)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(label, style: text.titleMedium),
          if (caption != null)
            Text(
              caption!,
              style: text.bodySmall!.copyWith(
                color: context.brand.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}
