import 'package:flutter/foundation.dart';

/// Dados de uma única sessão: ao sair da conta, são descartados.
abstract class SessaoViewModel extends ChangeNotifier {
  int sessao = 0;
  bool _descartado = false;

  /// Uma resposta do servidor pode chegar depois da saída: é ignorada.
  @override
  void notifyListeners() {
    if (!_descartado) super.notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}
