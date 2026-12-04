import 'package:flutter/material.dart';

import 'app_destinations.dart';

/// Navegação do `AppShell`, disponível para as telas dentro dele.
class AppShellScope extends InheritedWidget {
  const AppShellScope({
    required this.select,
    required this.logout,
    required super.child,
    super.key,
  });

  /// Muda de destino sem fechar o que estiver aberto nele.
  final ValueChanged<AppDestination> select;
  final VoidCallback logout;

  static AppShellScope of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppShellScope>()!;

  @override
  bool updateShouldNotify(AppShellScope oldWidget) => false;
}

/// Destino (aba) em que a tela está.
class AppTabScope extends InheritedWidget {
  const AppTabScope({
    required this.isActive,
    required this.openForms,
    required super.child,
    super.key,
  });

  final bool isActive;

  /// Formulários em edição abertos neste destino.
  final ValueNotifier<int> openForms;

  static AppTabScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppTabScope>();

  @override
  bool updateShouldNotify(AppTabScope oldWidget) =>
      isActive != oldWidget.isActive;
}

/// Avisa a tela quando o usuário volta para o destino dela.
mixin AppTabAware<T extends StatefulWidget> on State<T> {
  bool? _wasActive;

  void onTabResumed();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = AppTabScope.maybeOf(context)?.isActive ?? true;
    if (active && _wasActive == false) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) onTabResumed();
      });
    }
    _wasActive = active;
  }
}

/// Marca uma tela com dados em edição: o menu pede confirmação antes de fechá-la.
class AppOpenForm extends StatefulWidget {
  const AppOpenForm({required this.child, this.enabled = true, super.key});

  final Widget child;
  final bool enabled;

  @override
  State<AppOpenForm> createState() => _AppOpenFormState();
}

class _AppOpenFormState extends State<AppOpenForm> {
  ValueNotifier<int>? _forms;

  @override
  void didUpdateWidget(AppOpenForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    _registrar();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _registrar();
  }

  void _registrar() {
    if (_forms != null || !widget.enabled) return;
    _forms = AppTabScope.maybeOf(context)?.openForms;
    _forms?.value++;
  }

  @override
  void dispose() {
    _forms?.value--;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
