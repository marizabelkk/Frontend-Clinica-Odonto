import 'package:flutter/foundation.dart';

import '../models/dashboard_coordenacao_model.dart';
import '../services/repositories/dashboard_repository.dart';

class DashboardCoordenacaoViewModel extends ChangeNotifier {
  DashboardCoordenacaoViewModel({required this.repository});

  final DashboardRepository repository;

  DashboardCoordenacaoModel? _dashboard;
  String? _errorMessage;
  bool _isLoading = false;

  DashboardCoordenacaoModel? get dashboard => _dashboard;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _dashboard = await repository.getCoordenacao();
    } catch (error) {
      // Não mantém números antigos na tela (podem ser de outra sessão).
      _dashboard = null;
      _errorMessage = DashboardRepository.userMessageFor(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
