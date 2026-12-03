import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'app_avatar.dart';
import 'app_chips.dart';

class AppMenuAction {
  const AppMenuAction(this.label, this.onSelected, {this.destructive = false});
  final String label;
  final VoidCallback onSelected;

  /// Texto em `danger`.
  final bool destructive;
}

/// Menu `more_vert` com as ações extras de um item.
class AppMoreMenu extends StatelessWidget {
  const AppMoreMenu(this.actions, {super.key});

  final List<AppMenuAction> actions;

  @override
  Widget build(BuildContext context) => PopupMenuButton<AppMenuAction>(
    tooltip: 'Mais ações',
    icon: const Icon(Icons.more_vert),
    onSelected: (action) => action.onSelected(),
    itemBuilder: (_) => [
      for (final action in actions)
        PopupMenuItem(
          value: action,
          child: Text(
            action.label,
            style: action.destructive
                ? TextStyle(color: Theme.of(context).colorScheme.error)
                : null,
          ),
        ),
    ],
  );
}

class AppListItem extends StatelessWidget {
  const AppListItem({
    required this.title,
    this.line1,
    this.line2,
    this.status,
    this.action,
    this.menu = const [],
    this.onTap,
    this.asCard = false,
    super.key,
  });

  final String title;
  final String? line1, line2;
  final FichaStatus? status;

  /// No máximo uma ação visível; as demais vão em [menu].
  final Widget? action;
  final List<AppMenuAction> menu;
  final VoidCallback? onTap;

  /// Use em listas soltas, com espaço de 8 entre itens.
  final bool asCard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = context.brand.textSecondary;
    final meta = theme.textTheme.bodySmall!.copyWith(color: secondary);
    final content = InkWell(
      onTap: onTap,
      hoverColor: context.brand.navyLight.withValues(alpha: .5),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Em telas estreitas o status desce, para o nome caber.
            final narrow = constraints.maxWidth < 480;
            final chip = status == null ? null : AppStatusChip(status!);
            return Row(
              children: [
                AppAvatar(title),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                      if (line1 != null) Text(line1!, style: meta),
                      if (line2 != null) Text(line2!, style: meta),
                      if (chip != null && narrow) ...[
                        const SizedBox(height: AppSpacing.xs),
                        chip,
                      ],
                    ],
                  ),
                ),
                if (chip != null && !narrow) ...[
                  const SizedBox(width: AppSpacing.sm),
                  chip,
                ],
                if (action != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  action!,
                ],
                if (menu.isNotEmpty) AppMoreMenu(menu),
                if (onTap != null) Icon(Icons.chevron_right, color: secondary),
              ],
            );
          },
        ),
      ),
    );
    return asCard
        ? Card(clipBehavior: Clip.antiAlias, child: content)
        : Material(type: MaterialType.transparency, child: content);
  }
}
