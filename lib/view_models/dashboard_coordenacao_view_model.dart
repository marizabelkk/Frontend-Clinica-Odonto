import '../core/utils/api_date.dart';
import '../models/dashboard_coordenacao_model.dart';
import '../services/repositories/dashboard_repository.dart';
import 'sessao_view_model.dart';

const _meses = [
  'janeiro',
  'fevereiro',
  'março',
  'abril',
  'maio',
  'junho',
  'julho',
  'agosto',
  'setembro',
  'outubro',
  'novembro',
  'dezembro',
];

/// Ex.: "outubro de 2026".
String nomeMes(DateTime data) => '${_meses[data.month - 1]} de ${data.year}';

/// Período escolhido pela Coordenação: meses inteiros ou datas exatas.
/// [inicio] e [fim] são dias, e os dois entram no período.
class IntervaloPainel {
  IntervaloPainel({
    required DateTime inicio,
    required DateTime fim,
    this.porMes = false,
  }) : inicio = DateTime(inicio.year, inicio.month, inicio.day),
       fim = DateTime(fim.year, fim.month, fim.day) {
    if (this.fim.isBefore(this.inicio)) {
      throw ArgumentError('O fim do período vem antes do início.');
    }
  }

  /// Do primeiro dia do mês de [de] ao último dia do mês de [ate].
  factory IntervaloPainel.meses(DateTime de, DateTime ate) => IntervaloPainel(
    inicio: DateTime(de.year, de.month),
    fim: DateTime(ate.year, ate.month + 1, 0),
    porMes: true,
  );

  final DateTime inicio, fim;
  final bool porMes;

  /// Primeiro instante fora do período (o dia seguinte ao [fim]).
  DateTime get fimExclusivo => DateTime(fim.year, fim.month, fim.day + 1);

  /// Ex.: "janeiro a outubro de 2026" ou "01/10/2026 a 15/11/2026".
  String get rotulo {
    if (!porMes) {
      return inicio == fim
          ? formatarData(inicio)
          : '${formatarData(inicio)} a ${formatarData(fim)}';
    }
    final mesmoMes = inicio.year == fim.year && inicio.month == fim.month;
    if (mesmoMes) return nomeMes(inicio);
    if (inicio.year == fim.year) {
      return '${_meses[inicio.month - 1]} a ${nomeMes(fim)}';
    }
    return '${nomeMes(inicio)} a ${nomeMes(fim)}';
  }

  @override
  bool operator ==(Object other) =>
      other is IntervaloPainel &&
      other.inicio == inicio &&
      other.fim == fim &&
      other.porMes == porMes;

  @override
  int get hashCode => Object.hash(inicio, fim, porMes);
}

enum PeriodoPainel {
  mes('Este mês'),
  semestre('Semestre'),
  ano('Este ano'),
  tudo('Tudo'),
  personalizado('Personalizado');

  const PeriodoPainel(this.label);

  final String label;

  /// Opções de cada tela.
  static const doPainel = [mes, semestre, tudo, personalizado];
  static const doResumo = [mes, ano, tudo];

  /// Início do período no horário local. Null = sem filtro.
  /// O personalizado depende do intervalo escolhido: veja o view model.
  DateTime? desde(DateTime agora) => switch (this) {
    mes => DateTime(agora.year, agora.month),
    semestre => DateTime(agora.year, agora.month <= 6 ? 1 : 7),
    ano => DateTime(agora.year),
    tudo || personalizado => null,
  };
}

/// Números da clínica por período, usados no Início e no Painel.
class DashboardCoordenacaoViewModel extends SessaoViewModel {
  DashboardCoordenacaoViewModel({
    required this.repository,
    this.contarUsuarios,
    this.contarPacientes,
  });

  final DashboardRepository repository;

  /// Usados só quando a API não manda os totais em `estatisticas`.
  final Future<int> Function()? contarUsuarios, contarPacientes;

  final _dados = <PeriodoPainel, DashboardCoordenacaoModel>{};
  final _erros = <PeriodoPainel, String>{};
  final _pedidos = <PeriodoPainel, int>{};

  /// Falso quando o servidor não confirma o período: os números são de sempre.
  bool get filtroDisponivel => _filtroDisponivel;
  bool _filtroDisponivel = true;

  /// Falso quando o servidor não confirma a data final: os números vão do
  /// início escolhido até hoje.
  bool get fimDisponivel => _fimDisponivel;
  bool _fimDisponivel = true;

  IntervaloPainel? get personalizado => _personalizado;
  IntervaloPainel? _personalizado;

  /// Totais gerais calculados no app, quando a API não os manda.
  int? get usuariosContados => _usuariosContados;
  int? get pacientesContados => _pacientesContados;
  int? _usuariosContados, _pacientesContados;

  PeriodoPainel efetivo(PeriodoPainel periodo) =>
      _filtroDisponivel ? periodo : PeriodoPainel.tudo;

  DashboardCoordenacaoModel? dashboard(PeriodoPainel periodo) =>
      _dados[efetivo(periodo)];

  String? erro(PeriodoPainel periodo) => _erros[periodo];

  /// Início (incluído) e fim (excluído) do pedido. O fim só vai quando o
  /// período termina antes de hoje: até hoje, ele não muda nada.
  (DateTime?, DateTime?) intervalo(PeriodoPainel periodo, DateTime agora) {
    if (periodo != PeriodoPainel.personalizado) {
      return (periodo.desde(agora), null);
    }
    final escolhido = _personalizado;
    if (escolhido == null) return (null, null);
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final fim = escolhido.fimExclusivo;
    return (escolhido.inicio, fim.isAfter(hoje) ? null : fim);
  }

  /// Nome do período, igual na tela e no relatório.
  /// Ex.: "dezembro de 2026" ou "janeiro a outubro de 2026".
  String rotulo(PeriodoPainel periodo, DateTime agora) => switch (periodo) {
    PeriodoPainel.mes => nomeMes(agora),
    PeriodoPainel.semestre =>
      agora.month <= 6
          ? 'janeiro a junho de ${agora.year}'
          : 'julho a dezembro de ${agora.year}',
    PeriodoPainel.ano => 'ano de ${agora.year}',
    PeriodoPainel.tudo => 'todo o período',
    PeriodoPainel.personalizado => _personalizado?.rotulo ?? 'todo o período',
  };

  /// Período personalizado que termina antes de hoje, sem a data final
  /// confirmada pelo servidor: os números vão do início até hoje.
  bool semDataFinal(PeriodoPainel periodo, DateTime agora) =>
      efetivo(periodo) == PeriodoPainel.personalizado &&
      !_fimDisponivel &&
      intervalo(PeriodoPainel.personalizado, agora).$2 != null;

  /// Escolhe outro período personalizado e carrega os números dele.
  Future<void> escolherPersonalizado(IntervaloPainel intervalo) {
    if (intervalo != _personalizado) _dados.remove(PeriodoPainel.personalizado);
    _personalizado = intervalo;
    return load(PeriodoPainel.personalizado);
  }

  Future<void> load(PeriodoPainel periodo) async {
    // Só vale a resposta do último pedido de cada período.
    final pedido = _pedidos[periodo] = (_pedidos[periodo] ?? 0) + 1;
    _erros.remove(periodo);
    notifyListeners();
    final (desde, ate) = intervalo(periodo, DateTime.now());
    try {
      final resposta = await repository.getCoordenacao(desde: desde, ate: ate);
      if (pedido != _pedidos[periodo]) return;
      if (desde != null) _filtroDisponivel = resposta.desde != null;
      if (ate != null) _fimDisponivel = resposta.ate != null;
      _dados[efetivo(periodo)] = resposta;
      await _contarTotais(resposta.estatisticas);
    } catch (error) {
      if (pedido != _pedidos[periodo]) return;
      // Não mantém números antigos na tela.
      _dados.remove(efetivo(periodo));
      _erros[periodo] = DashboardRepository.userMessageFor(error);
    }
    notifyListeners();
  }

  /// Conta usuários e pacientes pelo app só se a API não mandou os totais.
  /// Uma falha aqui deixa o total em branco, sem esconder o resto do painel.
  Future<void> _contarTotais(EstatisticasClinicaModel estatisticas) async {
    Future<int?> contar(Future<int> Function()? contagem) async {
      if (contagem == null) return null;
      try {
        return await contagem();
      } catch (_) {
        return null;
      }
    }

    final (usuarios, pacientes) = await (
      estatisticas.usuariosTotal == null
          ? contar(contarUsuarios)
          : Future.value(_usuariosContados),
      estatisticas.pacientesTotal == null
          ? contar(contarPacientes)
          : Future.value(_pacientesContados),
    ).wait;
    _usuariosContados = usuarios;
    _pacientesContados = pacientes;
  }
}
