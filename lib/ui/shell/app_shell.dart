import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../components/app_responsive.dart';
import 'app_bottom_nav.dart';
import 'app_destinations.dart';
import 'app_shell_scope.dart';
import 'app_sidebar.dart';

/// Estrutura única das telas autenticadas de todos os perfis.
///
/// Cada destino tem sua própria pilha de telas, criada na primeira visita e
/// mantida ao trocar de destino.
class AppShell extends StatefulWidget {
  const AppShell({
    required this.destinations,
    required this.pageBuilder,
    required this.userName,
    required this.profileLabel,
    required this.onLogout,
    this.badges = const {},
    this.tabWrapper,
    super.key,
  });

  final List<AppDestination> destinations;
  final Widget Function(AppDestination destination) pageBuilder;
  final String userName, profileLabel;
  final VoidCallback onLogout;
  final Map<AppDestination, int> badges;

  /// Isola o estado de cada destino (ex.: o paciente aberto).
  final Widget Function(Widget child)? tabWrapper;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _Tab {
  final navigator = GlobalKey<NavigatorState>();
  final openForms = ValueNotifier(0);
}

class _AppShellState extends State<AppShell> {
  late final Map<AppDestination, _Tab> _tabs = {
    for (final destination in widget.destinations) destination: _Tab(),
  };
  late AppDestination _current = widget.destinations.first;
  late final Set<AppDestination> _visited = {_current};
  final _contentKey = GlobalKey();
  bool _collapsed = false;

  @override
  void dispose() {
    for (final tab in _tabs.values) {
      tab.openForms.dispose();
    }
    super.dispose();
  }

  void _select(AppDestination destination) {
    if (destination == _current || !_tabs.containsKey(destination)) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _current = destination;
      _visited.add(destination);
    });
  }

  /// Tocar no destino atual volta para a tela raiz dele.
  Future<void> _onMenuTap(AppDestination destination) async {
    if (destination != _current) return _select(destination);
    final tab = _tabs[destination]!;
    final navigator = tab.navigator.currentState;
    if (navigator == null || !navigator.canPop()) return;
    if (tab.openForms.value > 0) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Sair do formulário?'),
          content: const Text('O que não foi salvo será perdido.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Continuar editando'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Sair do formulário'),
            ),
          ],
        ),
      );
      if (leave != true || !mounted) return;
    }
    navigator.popUntil((route) => route.isFirst);
  }

  /// Voltar do sistema: tela anterior, depois Início, depois sai do app.
  Future<void> _onBack() async {
    if (await _tabs[_current]!.navigator.currentState?.maybePop() ?? false) {
      return;
    }
    if (!mounted) return;
    if (_current != widget.destinations.first) {
      _select(widget.destinations.first);
    } else {
      await SystemNavigator.pop();
    }
  }

  Widget _tabContent(AppDestination destination) {
    if (!_visited.contains(destination)) return const SizedBox.shrink();
    final tab = _tabs[destination]!;
    final active = destination == _current;
    final navigator = Navigator(
      key: tab.navigator,
      onGenerateRoute: (settings) => MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => widget.pageBuilder(destination),
      ),
    );
    return TickerMode(
      enabled: active,
      child: ExcludeFocus(
        excluding: !active,
        child: AppTabScope(
          isActive: active,
          openForms: tab.openForms,
          child: widget.tabWrapper?.call(navigator) ?? navigator,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;
    final expanded = context.isExpanded;
    final content = IndexedStack(
      key: _contentKey,
      index: widget.destinations.indexOf(_current),
      sizing: StackFit.expand,
      children: [
        for (final destination in widget.destinations) _tabContent(destination),
      ],
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: AppShellScope(
        select: _select,
        logout: widget.onLogout,
        child: Scaffold(
          body: compact
              ? content
              : Row(
                  children: [
                    AppSidebar(
                      destinations: widget.destinations,
                      current: _current,
                      onSelect: _onMenuTap,
                      userName: widget.userName,
                      profileLabel: widget.profileLabel,
                      onLogout: widget.onLogout,
                      badges: widget.badges,
                      collapsed: !expanded || _collapsed,
                      onToggle: expanded
                          ? () => setState(() => _collapsed = !_collapsed)
                          : null,
                    ),
                    Expanded(
                      child: MediaQuery.removePadding(
                        context: context,
                        removeLeft: true,
                        child: content,
                      ),
                    ),
                  ],
                ),
          bottomNavigationBar: compact
              ? AppBottomNav(
                  destinations: widget.destinations,
                  current: _current,
                  onSelect: _onMenuTap,
                  badges: widget.badges,
                )
              : null,
        ),
      ),
    );
  }
}
