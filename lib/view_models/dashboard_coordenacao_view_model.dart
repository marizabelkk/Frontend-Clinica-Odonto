import '../models/dashboard_coordenacao_model.dart';
import '../services/repositories/dashboard_repository.dart';
import 'sessao_view_model.dart';

enum PeriodoPainel {
  mes('Este mês'),
  semestre('Semestre'),
  ano('Este ano'),
  tudo('Tudo');

  const PeriodoPainel(this.label);

  final String label;

  /// Opções de cada tela.
  static const doPainel = [mes, semestre, tudo];
  static const doResumo = [mes, ano, tudo];

  /// Início do período no horário local. Null = sem filtro.
  DateTime? desde(DateTime agora) => switch (this) {
    mes => DateTime(agora.year, agora.month),
    semestre => DateTime(agora.year, agora.month <= 6 ? 1 : 7),
    ano => DateTime(agora.year),
    tudo => null,
  };
}

/// Números da clínica por período, usados no Início e no Painel.
class DashboardCoordenacaoViewModel extends SessaoViewModel {
  DashboardCoordenacaoViewModel({required this.repository});

  final DashboardRepository repository;

  final _dados = <PeriodoPainel, DashboardCoordenacaoModel>{};
  final _erros = <PeriodoPainel, String>{};
  final _pedidos = <PeriodoPainel, int>{};

  /// Falso quando o servidor não confirma o período: os números são de sempre.
  bool get filtroDisponivel => _filtroDisponivel;
  bool _filtroDisponivel = true;

  PeriodoPainel efetivo(PeriodoPainel periodo) =>
      _filtroDisponivel ? periodo : PeriodoPainel.tudo;

  DashboardCoordenacaoModel? dashboard(PeriodoPainel periodo) =>
      _dados[efetivo(periodo)];

  String? erro(PeriodoPainel periodo) => _erros[periodo];

  Future<void> load(PeriodoPainel periodo) async {
    // Só vale a resposta do último pedido de cada período.
    final pedido = _pedidos[periodo] = (_pedidos[periodo] ?? 0) + 1;
    _erros.remove(periodo);
    notifyListeners();
    final desde = periodo.desde(DateTime.now());
    try {
      final resposta = await repository.getCoordenacao(desde: desde);
      if (pedido != _pedidos[periodo]) return;
      if (desde != null) _filtroDisponivel = resposta.desde != null;
      _dados[efetivo(periodo)] = resposta;
    } catch (error) {
      if (pedido != _pedidos[periodo]) return;
      // Não mantém números antigos na tela.
      _dados.remove(efetivo(periodo));
      _erros[periodo] = DashboardRepository.userMessageFor(error);
    }
    notifyListeners();
  }
}
