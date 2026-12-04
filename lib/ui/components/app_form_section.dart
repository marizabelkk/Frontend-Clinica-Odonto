import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'app_card.dart';
import 'app_responsive.dart';

/// Menu "Ir para seção" das fichas.
class AppSectionMenu extends StatelessWidget {
  const AppSectionMenu({
    required this.sections,
    required this.onSelected,
    super.key,
  });

  /// Lido ao abrir o menu. `filled` nulo: a tela não sabe se há dados.
  final List<({String title, bool? filled})> Function() sections;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final cor = context.brand.royal;
    return PopupMenuButton<int>(
      tooltip: 'Ir para seção',
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final (i, secao) in sections().indexed)
          PopupMenuItem(
            value: i,
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 20,
                  child: switch (secao.filled) {
                    null => null,
                    final filled => Icon(
                      filled
                          ? Icons.check_circle_outline
                          : Icons.radio_button_unchecked,
                      size: 20,
                      color: context.brand.textSecondary,
                      semanticLabel: filled ? 'Preenchida' : 'Vazia',
                    ),
                  },
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: Text('${i + 1}. ${secao.title}')),
              ],
            ),
          ),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                'Ir para seção',
                style: Theme.of(
                  context,
                ).textTheme.labelLarge!.copyWith(color: cor),
              ),
            ),
            Icon(Icons.expand_more, size: 20, color: cor),
          ],
        ),
      ),
    );
  }
}

/// Seção numerada de uma ficha, que abre e fecha.
class AppSectionCard extends StatelessWidget {
  const AppSectionCard({
    required this.number,
    required this.title,
    required this.open,
    required this.onToggle,
    required this.child,
    super.key,
  });

  final int number;
  final String title;
  final bool open;
  final VoidCallback onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final inset = context.isExpanded ? 20.0 : AppSpacing.lg;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: open,
            child: InkWell(
              onTap: onToggle,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: inset,
                  vertical: AppSpacing.lg,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$number. $title',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    Icon(
                      open ? Icons.expand_less : Icons.expand_more,
                      color: context.brand.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open) ...[
            const Divider(),
            Padding(padding: EdgeInsets.all(inset), child: child),
          ],
        ],
      ),
    );
  }
}

/// Barra de ações fixa no rodapé das fichas.
class AppActionBar extends StatelessWidget {
  const AppActionBar({required this.children, this.notice, super.key});

  final List<Widget> children;

  /// Aviso acima dos botões (ex.: erro ao salvar).
  final Widget? notice;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: context.isExpanded
            ? AppSpacing.pageExpanded
            : AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Align(
        alignment: Alignment.center,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (notice != null) ...[
                notice!,
                const SizedBox(height: AppSpacing.md),
              ],
              Row(
                children: [
                  for (final (i, child) in children.indexed) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.md),
                    Expanded(child: child),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
