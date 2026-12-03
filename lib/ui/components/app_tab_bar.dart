import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'app_count_badge.dart';

class AppTab {
  const AppTab(this.label, {this.count}) : status = null;

  const AppTab.status(this.label, FichaStatus this.status, {this.count});

  final String label;
  final int? count;
  final FichaStatus? status;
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
}
