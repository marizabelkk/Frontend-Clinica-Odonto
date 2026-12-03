import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../components/app_count_badge.dart';
import 'app_destinations.dart';

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    required this.destinations,
    required this.current,
    required this.onSelect,
    this.badges = const {},
    super.key,
  });

  final List<AppDestination> destinations;
  final AppDestination current;
  final ValueChanged<AppDestination> onSelect;
  final Map<AppDestination, int> badges;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      shape: Border(top: BorderSide(color: scheme.outlineVariant)),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (final destination in destinations)
                Expanded(child: _item(context, destination)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, AppDestination destination) {
    final theme = Theme.of(context);
    final active = destination == current;
    final color = active
        ? theme.colorScheme.primary
        : context.brand.textSecondary;
    final count = badges[destination] ?? 0;
    return Semantics(
      selected: active,
      button: true,
      child: InkWell(
        onTap: () => onSelect(destination),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (active)
              Positioned(
                top: 0,
                child: Container(width: 32, height: 3, color: context.brand.gold),
              ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      active ? destination.activeIcon : destination.icon,
                      size: 24,
                      color: color,
                    ),
                    if (count > 0)
                      Positioned(left: 14, top: -6, child: AppCountBadge(count)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall!.copyWith(
                    color: color,
                    fontWeight: active ? FontWeight.w600 : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
