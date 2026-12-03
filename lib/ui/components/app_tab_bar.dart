import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'app_count_badge.dart';

class AppTab {
  const AppTab(this.label, {this.count})
    : status = null,
      icon = null,
      activeIcon = null;

  const AppTab.status(this.label, FichaStatus this.status, {this.count})
    : icon = null,
      activeIcon = null;

  /// Aba de seção, com ícone acima do rótulo.
  const AppTab.icon(
    this.label, {
    required IconData this.icon,
    required IconData this.activeIcon,
  }) : status = null,
       count = null;

  final String label;
  final int? count;
  final FichaStatus? status;
  final IconData? icon, activeIcon;
}

/// Usa [controller] ou o `DefaultTabController` mais próximo.
class AppTabBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTabBar({
    required this.tabs,
    this.controller,
    this.isScrollable = true,
    super.key,
  });

  final List<AppTab> tabs;
  final TabController? controller;
  final bool isScrollable;

  bool get _hasIcons => tabs.any((tab) => tab.icon != null);

  @override
  Size get preferredSize => Size.fromHeight(_hasIcons ? 75 : 51);

  @override
  Widget build(BuildContext context) {
    final active = controller ?? DefaultTabController.of(context);
    return ListenableBuilder(
      listenable: active,
      builder: (context, _) => TabBar(
        controller: active,
        isScrollable: isScrollable,
        tabAlignment: isScrollable ? TabAlignment.start : TabAlignment.fill,
        tabs: [
          for (final (i, tab) in tabs.indexed)
            Tab(
              height: _hasIcons ? 72 : 48,
              child: tab.icon != null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          active.index == i ? tab.activeIcon : tab.icon,
                          size: 24,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          tab.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    )
                  : Row(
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
      ),
    );
  }
}
