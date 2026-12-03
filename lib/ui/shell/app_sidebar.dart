import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../components/app_avatar.dart';
import '../components/app_count_badge.dart';
import '../components/app_logout_button.dart';
import 'app_destinations.dart';
import 'app_logo.dart';

/// Menu lateral (opção B). Recolhido, é também a barra de ícones do tablet.
class AppSidebar extends StatelessWidget {
  const AppSidebar({
    required this.destinations,
    required this.current,
    required this.onSelect,
    required this.userName,
    required this.profileLabel,
    required this.onLogout,
    required this.collapsed,
    this.onToggle,
    this.badges = const {},
    super.key,
  });

  final List<AppDestination> destinations;
  final AppDestination current;
  final ValueChanged<AppDestination> onSelect;
  final String userName, profileLabel;
  final VoidCallback onLogout;
  final bool collapsed;

  /// Nulo no tablet: lá a barra não abre.
  final VoidCallback? onToggle;
  final Map<AppDestination, int> badges;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      child: SizedBox(
        width: collapsed ? 72 : 256,
        child: Column(
          children: [
            _brand(context),
            // A borda fica só no corpo, para não riscar o bloco azul.
            Expanded(
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  border: Border(
                    right: BorderSide(color: scheme.outlineVariant),
                  ),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.md,
                        ),
                        children: [
                          for (final destination in destinations)
                            _item(context, destination),
                        ],
                      ),
                    ),
                    const Divider(),
                    SafeArea(top: false, right: false, child: _footer(context)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _brand(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final toggle = onToggle == null
        ? null
        : IconButton(
            tooltip: collapsed ? 'Expandir menu' : 'Recolher menu',
            onPressed: onToggle,
            color: Colors.white,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            padding: EdgeInsets.zero,
            icon: Icon(collapsed ? Icons.chevron_right : Icons.chevron_left),
          );
    return Container(
      key: const Key('sidebar-brand'),
      width: double.infinity,
      color: context.brand.navy,
      child: SafeArea(
        bottom: false,
        right: false,
        child: SizedBox(
          height: 88,
          child: collapsed
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Compensa a folga de 4 do botão da seta.
                    if (toggle != null) const SizedBox(height: AppSpacing.xs),
                    const AppLogo(),
                    ?toggle,
                  ],
                )
              : Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.lg, right: 4),
                  child: Row(
                    children: [
                      const AppLogo(),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Clínica Odonto',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleMedium!.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Prontuário Digital',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall!.copyWith(
                                color: onNavySecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ?toggle,
                    ],
                  ),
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
        : theme.colorScheme.onSurface;
    final count = badges[destination] ?? 0;
    final icon = Icon(
      active ? destination.activeIcon : destination.icon,
      size: 24,
      color: color,
    );
    const radius = BorderRadius.horizontal(
      right: Radius.circular(AppRadius.md),
    );
    final item = Semantics(
      selected: active,
      button: true,
      child: Material(
        color: active ? context.brand.navyLight : Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onSelect(destination),
          hoverColor: context.brand.navyLight.withValues(alpha: .5),
          child: SizedBox(
            height: 44,
            child: Row(
              children: [
                Container(
                  width: 3,
                  decoration: BoxDecoration(
                    color: active ? context.brand.gold : Colors.transparent,
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(AppRadius.sm),
                    ),
                  ),
                ),
                if (collapsed)
                  Expanded(
                    child: Center(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          icon,
                          if (count > 0)
                            Positioned(
                              left: 12,
                              top: -8,
                              child: AppCountBadge(count),
                            ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  const SizedBox(width: AppSpacing.md),
                  icon,
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      destination.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium!.copyWith(
                        color: color,
                        fontWeight: active ? FontWeight.w500 : null,
                      ),
                    ),
                  ),
                  if (count > 0) AppCountBadge(count),
                  const SizedBox(width: AppSpacing.sm),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
      child: collapsed
          ? Tooltip(message: destination.label, child: item)
          : item,
    );
  }

  Widget _footer(BuildContext context) {
    if (collapsed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Column(
          children: [
            Tooltip(
              message: '$userName · $profileLabel',
              child: AppAvatar(userName, size: AppAvatarSize.small),
            ),
            const SizedBox(height: AppSpacing.xs),
            AppLogoutButton.rail(onLogout: onLogout),
          ],
        ),
      );
    }
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              children: [
                AppAvatar(userName, size: AppAvatarSize.small),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelLarge,
                      ),
                      Text(
                        profileLabel,
                        style: text.bodySmall!.copyWith(
                          color: context.brand.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          AppLogoutButton.menu(onLogout: onLogout),
        ],
      ),
    );
  }
}
