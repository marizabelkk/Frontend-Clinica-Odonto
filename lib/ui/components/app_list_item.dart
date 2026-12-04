import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'app_avatar.dart';
import 'app_chips.dart';
import 'app_icon_circle.dart';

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
    this.icon,
    this.status,
    this.action,
    this.textAction,
    this.menu = const [],
    this.onTap,
    this.asCard = false,
    this.statusBesideFrom = 480,
    super.key,
  });

  final String title;
  final String? line1, line2;

  /// No lugar das iniciais, quando o item não é uma pessoa.
  final IconData? icon;
  final FichaStatus? status;

  /// No máximo uma ação visível; as demais vão em [menu].
  final Widget? action;

  /// Botão com texto, abaixo dos dados para não apertar o nome.
  final Widget? textAction;
  final List<AppMenuAction> menu;
  final VoidCallback? onTap;

  /// Use em listas soltas, com espaço de 8 entre itens.
  final bool asCard;

  /// Largura a partir da qual o status fica ao lado do nome.
  final double statusBesideFrom;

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
            final narrow =
                constraints.maxWidth <
                MediaQuery.textScalerOf(context).scale(statusBesideFrom);
            final chip = status == null ? null : AppStatusChip(status!);
            return Row(
              children: [
                icon == null ? AppAvatar(title) : AppIconCircle(icon!),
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
                      if (textAction != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        textAction!,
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
