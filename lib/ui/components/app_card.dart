import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'app_responsive.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.title,
    this.actionLabel = 'Ver todos',
    this.onAction,
    this.trailing,
    this.onTap,
    this.padding,
    super.key,
  });

  final Widget child;
  final String? title;
  final String actionLabel;
  final VoidCallback? onAction, onTap;

  /// Botão ao lado do título, quando não é um link.
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final inset = context.isExpanded ? 20.0 : AppSpacing.lg;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title != null) ...[
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: inset,
              vertical: AppSpacing.sm,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title!,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (onAction != null)
                    TextButton.icon(
                      onPressed: onAction,
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.chevron_right, size: 20),
                      label: Text(actionLabel),
                    ),
                  ?trailing,
                ],
              ),
            ),
          ),
          const Divider(),
        ],
        Padding(padding: padding ?? EdgeInsets.all(inset), child: child),
      ],
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}

/// Grade de KPIs e acessos rápidos: 4 colunas no desktop, 2 nas demais.
class AppCardGrid extends StatelessWidget {
  const AppCardGrid({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final columns = context.isExpanded ? 4 : 2;
    final gap = context.isExpanded ? AppSpacing.lg : AppSpacing.md;
    return Column(
      children: [
        for (var i = 0; i < children.length; i += columns) ...[
          if (i > 0) SizedBox(height: gap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = i; j < i + columns; j++) ...[
                  if (j > i) SizedBox(width: gap),
                  Expanded(
                    child: j < children.length
                        ? children[j]
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
