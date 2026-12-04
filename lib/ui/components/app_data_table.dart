import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'app_avatar.dart';
import 'app_card.dart';
import 'app_chips.dart';
import 'app_responsive.dart';

class AppDataColumn<T> {
  const AppDataColumn({
    required this.label,
    required this.cell,
    this.flex = 1,
    this.alignEnd = false,
  });

  final String label;
  final Widget Function(BuildContext context, T item) cell;
  final int flex;

  /// Use na última coluna, a de ações.
  final bool alignEnd;
}

/// Primeira coluna padrão: avatar, nome e linha secundária.
class AppNameCell extends StatelessWidget {
  const AppNameCell(this.name, {this.subtitle, super.key});

  final String name;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        AppAvatar(name, size: AppAvatarSize.small),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleMedium,
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall!.copyWith(
                    color: context.brand.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Coluna de status: chip e, se houver, uma linha secundária.
class AppStatusCell extends StatelessWidget {
  const AppStatusCell(this.status, {this.subtitle, super.key});

  final FichaStatus status;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final chip = AppStatusChip(status);
    if (subtitle == null) return chip;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xs,
        children: [
          chip,
          Text(
            subtitle!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodySmall!.copyWith(color: context.brand.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Tabela no desktop; lista de `AppListItem` nas telas menores.
///
/// Não rola sozinha: coloque dentro da rolagem da página.
class AppDataTable<T> extends StatelessWidget {
  const AppDataTable({
    required this.columns,
    required this.items,
    required this.listItemBuilder,
    this.onRowTap,
    this.rowDetail,
    this.search,
    this.filters = const [],
    this.primaryAction,
    this.minTableWidth = 0,
    this.embedded = false,
    super.key,
  });

  final List<AppDataColumn<T>> columns;
  final List<T> items;
  final Widget Function(BuildContext context, T item) listItemBuilder;
  final ValueChanged<T>? onRowTap;
  final Widget? search, primaryAction;

  /// Na tabela, aparece abaixo da linha (ex.: observação do professor).
  final Widget? Function(BuildContext context, T item)? rowDetail;
  final List<Widget> filters;

  /// Com menos espaço que isto, vira lista mesmo no desktop.
  final double minTableWidth;

  /// Dentro de um `AppCard`: sem borda própria, com divisores entre os itens.
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final expanded = context.isExpanded;
    final hasToolbar =
        search != null || filters.isNotEmpty || primaryAction != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasToolbar) ...[
          expanded ? _wideToolbar() : _narrowToolbar(),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (expanded)
          LayoutBuilder(
            builder: (context, box) => box.maxWidth >= minTableWidth
                ? _table(context)
                : _list(context),
          )
        else
          _list(context),
      ],
    );
  }

  Widget _chips() => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.sm,
    children: filters,
  );

  Widget _wideToolbar() => LayoutBuilder(
    builder: (context, box) {
      // Sem espaço para tudo em uma linha, os filtros descem.
      final oneLine = box.maxWidth >= 1000;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (oneLine) ...[
                if (search != null) ...[
                  SizedBox(width: 320, child: search),
                  const SizedBox(width: AppSpacing.lg),
                ],
                Expanded(child: _chips()),
              ] else
                // A busca encolhe se o botão crescer com o texto ampliado.
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320),
                      child: search,
                    ),
                  ),
                ),
              if (primaryAction != null) ...[
                const SizedBox(width: AppSpacing.lg),
                primaryAction!,
              ],
            ],
          ),
          if (!oneLine && filters.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _chips(),
          ],
        ],
      );
    },
  );

  Widget _narrowToolbar() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: [?search, if (filters.isNotEmpty) _chips(), ?primaryAction],
  );

  Widget _list(BuildContext context) => Column(
    children: [
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0)
          embedded ? const Divider() : const SizedBox(height: AppSpacing.sm),
        listItemBuilder(context, items[i]),
      ],
    ],
  );

  Widget _table(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final header = text.labelMedium!.copyWith(
      color: context.brand.textSecondary,
    );
    final table = Column(
      children: [
        ColoredBox(
          color: context.brand.bg,
          child: _row(
            minHeight: 44,
            cell: (column) => Text(column.label, style: header),
          ),
        ),
        for (final item in items) ...[
          const Divider(),
          InkWell(
            onTap: onRowTap == null ? null : () => onRowTap!(item),
            hoverColor: context.brand.navyLight.withValues(alpha: .5),
            child: _row(
              minHeight: 56,
              cell: (column) => DefaultTextStyle.merge(
                style: text.bodyMedium,
                child: column.cell(context, item),
              ),
            ),
          ),
          ?rowDetail?.call(context, item),
        ],
      ],
    );
    return embedded ? table : AppCard(padding: EdgeInsets.zero, child: table);
  }

  Widget _row({
    required double minHeight,
    required Widget Function(AppDataColumn<T> column) cell,
  }) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: minHeight),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: Row(
        children: [
          for (final column in columns)
            Expanded(
              flex: column.flex,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Align(
                  alignment: column.alignEnd
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  heightFactor: 1,
                  child: cell(column),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
