import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'app_count_badge.dart';
import 'app_responsive.dart';

class AppTab {
  const AppTab(this.label, {this.count})
    : status = null,
      icon = null,
      activeIcon = null;

  const AppTab.status(this.label, FichaStatus this.status, {this.count})
    : icon = null,
      activeIcon = null;

  /// Aba de seção, com o ícone acima do rótulo.
  const AppTab.icon(
    this.label, {
    required IconData this.icon,
    required IconData this.activeIcon,
  }) : count = null,
       status = null;

  final String label;
  final int? count;
  final FichaStatus? status;
  final IconData? icon, activeIcon;
}

/// Usa [controller] ou o `DefaultTabController` mais próximo.
class AppTabBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTabBar({required this.tabs, this.controller, super.key});

  final List<AppTab> tabs;
  final TabController? controller;

  @override
  Size get preferredSize => const Size.fromHeight(51);

  @override
  Widget build(BuildContext context) {
    if (tabs.first.icon != null) return _comIcones(context);
    return TabBar(
      controller: controller,
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      tabs: [
        for (final tab in tabs)
          Tab(
            height: 48,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    tab.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (tab.count case final count? when count > 0) ...[
                  const SizedBox(width: AppSpacing.sm),
                  AppCountBadge(count, status: tab.status),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _comIcones(BuildContext context) {
    final abas = controller ?? DefaultTabController.of(context);
    final compact = context.isCompact;
    return ListenableBuilder(
      listenable: abas,
      builder: (context, _) => TabBar(
        controller: abas,
        labelPadding: const EdgeInsets.symmetric(horizontal: 2),
        tabs: [
          for (final (i, tab) in tabs.indexed)
            Tab(
              height:
                  44 +
                  MediaQuery.textScalerOf(context).scale(compact ? 32 : 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(i == abas.index ? tab.activeIcon : tab.icon, size: 24),
                  const SizedBox(height: AppSpacing.xs),
                  // Encolhe só quando o texto ampliado não cabe.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      compact ? tab.label.replaceAll(' ', '\n') : tab.label,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
