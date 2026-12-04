import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../components/app_search_field.dart';
import 'app_logo.dart';

/// Header das telas iniciais no mobile.
class HeroHeader extends StatelessWidget {
  const HeroHeader({
    required this.firstName,
    required this.profileLine,
    this.overlap,
    super.key,
  });

  final String firstName, profileLine;

  /// Busca ou card sobreposto 24px à base.
  final Widget? overlap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final banner = Container(
      width: double.infinity,
      color: context.brand.navy,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        MediaQuery.paddingOf(context).top + AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Olá, $firstName!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.displaySmall!.copyWith(color: Colors.white),
                ),
                Text(
                  profileLine,
                  style: text.bodyMedium!.copyWith(color: onNavySecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          const AppLogo(size: 72),
        ],
      ),
    );
    if (overlap == null) return banner;
    return Column(
      children: [
        banner,
        Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: AppSpacing.xl,
              child: ColoredBox(color: context.brand.navy),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: overlap,
            ),
          ],
        ),
      ],
    );
  }
}

/// Header das telas internas no mobile e no tablet.
class PageHeader extends StatelessWidget implements PreferredSizeWidget {
  const PageHeader({
    required this.title,
    this.subtitle,
    this.actions = const [],
    super.key,
  });

  final String title;
  final String? subtitle;

  /// Até 2; o resto vai para o menu `more_vert`.
  final List<Widget> actions;

  @override
  Size get preferredSize => Size.fromHeight(subtitle == null ? 64 : 108);

  @override
  Widget build(BuildContext context) {
    final canPop = ModalRoute.canPopOf(context) ?? false;
    return AppBar(
      automaticallyImplyLeading: false,
      leading: canPop ? const _BackArrow(color: Colors.white) : null,
      titleSpacing: canPop ? 0 : AppSpacing.lg,
      // Com texto ampliado, o título encolhe em vez de ser cortado.
      title: FittedBox(fit: BoxFit.scaleDown, child: Text(title)),
      actions: actions,
      bottom: subtitle == null
          ? null
          : PreferredSize(
              preferredSize: const Size.fromHeight(44),
              child: Container(
                height: 44,
                alignment: Alignment.topLeft,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium!.copyWith(color: onNavySecondary),
                ),
              ),
            ),
    );
  }
}

/// Barra superior do desktop.
class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({
    required this.title,
    this.parentTitle,
    this.search,
    this.themeButton,
    super.key,
  });

  final String title;

  /// Em tela interna: forma o caminho "Pacientes / Anny Luiza".
  final String? parentTitle;
  final AppSearchField? search;
  final Widget? themeButton;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canPop = ModalRoute.canPopOf(context) ?? false;
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageExpanded),
      decoration: BoxDecoration(
        color: context.brand.bg,
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          if (canPop) const _BackArrow(),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  if (parentTitle != null)
                    TextSpan(
                      text: '$parentTitle / ',
                      style: TextStyle(color: context.brand.textSecondary),
                    ),
                  TextSpan(text: title),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.headlineSmall,
            ),
          ),
          if (search != null) ...[
            const SizedBox(width: AppSpacing.lg),
            SizedBox(width: 360, child: search),
          ],
          ?themeButton,
        ],
      ),
    );
  }
}

class _BackArrow extends StatelessWidget {
  const _BackArrow({this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Voltar',
    color: color,
    onPressed: () => Navigator.maybePop(context),
    icon: const Icon(Icons.arrow_back),
  );
}
