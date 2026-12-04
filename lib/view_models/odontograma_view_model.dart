import 'dart:async';

import '../core/network/api_errors.dart';
import '../models/odontograma_model.dart';
import '../services/repositories/odontograma_repository.dart';
import 'sessao_view_model.dart';

class OdontogramaViewModel extends SessaoViewModel {
  OdontogramaViewModel({required this.repository});

  final OdontogramaRepository repository;

  int? _prontuarioId;
  int? _atendimentoId;
  int? _selectedTooth;
  List<OdontogramaRegistroModel> _registros = const [];
  List<CondicaoOdontologicaModel> _condicoes = const [];
  String? _errorMessage;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _carregado = false;
  bool _listaDesatualizada = false;

  /// Só a resposta do último pedido vale.
  int _pedido = 0;

  List<EventoOdontogramaModel> _historico = const [];

  /// Null enquanto não se sabe; falso quando o servidor não tem o histórico
  /// ou ele falhou ao carregar (o mapa continua funcionando).
  bool? get historicoDisponivel => _historicoDisponivel;
  bool? _historicoDisponivel;

  /// Versões de todas as marcas, da mais antiga para a mais nova.
  List<EventoOdontogramaModel> get historico => _historico;

  /// Mudanças de condições aprovadas: falso depois que o servidor mostrou
  /// não ter a rota.
  bool get mudancaAprovadaDisponivel => _mudancaAprovadaDisponivel;
  bool _mudancaAprovadaDisponivel = true;

  int? get selectedTooth => _selectedTooth;
  List<OdontogramaRegistroModel> get registros => _registros;
  List<CondicaoOdontologicaModel> get condicoes => _condicoes;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;

  /// Salvou, mas a lista na tela ainda é a anterior.
  bool get listaDesatualizada => _listaDesatualizada;

  /// Os dados na tela são deste prontuário.
  bool mostra(int prontuarioId) => _carregado && _prontuarioId == prontuarioId;

  /// Registros do dente selecionado, do mais recente para o mais antigo.
  /// Ficam de fora as marcas já substituídas e as remoções já aprovadas:
  /// essas estão no histórico.
  List<OdontogramaRegistroModel> get selectedToothRegistros =>
      _atuais.where((r) => r.numeroDente == _selectedTooth).toList()
        ..sort((a, b) => b.id.compareTo(a.id));

  /// O que o mapa desenha: as condições valendo agora e as novas ainda em
  /// revisão. Uma mudança de condição aprovada só vale quando aprovada.
  Map<int, List<OdontogramaRegistroModel>> get registrosPorDente =>
      agrupar(vigentes);

  List<OdontogramaRegistroModel> get vigentes => [
    for (final r in _atuais)
      if (r.tipo == TipoRegistro.marca) r,
  ];

  Iterable<OdontogramaRegistroModel> get _atuais => _registros.where(
    (r) =>
        _substituidaPorAprovada(r) == null &&
        !(r.tipo == TipoRegistro.remocao &&
            r.situacao == SituacaoMarca.aprovada),
  );

  /// A mudança aprovada que tirou [registro] do mapa, se houver.
  OdontogramaRegistroModel? _substituidaPorAprovada(
    OdontogramaRegistroModel registro,
  ) {
    for (final r in _registros) {
      if (r.substituiId == registro.id &&
          r.situacao == SituacaoMarca.aprovada) {
        return r;
      }
    }
    return null;
  }

  /// A mudança ainda não aprovada de [registro], se houver.
  OdontogramaRegistroModel? mudancaPendente(OdontogramaRegistroModel registro) {
    for (final r in _registros) {
      if (r.substituiId == registro.id &&
          r.situacao != SituacaoMarca.aprovada) {
        return r;
      }
    }
    return null;
  }

  /// O registro com este id, se ainda existir.
  OdontogramaRegistroModel? registro(int id) {
    for (final r in _registros) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// Pode ser alterada ou removida dentro de [atendimentoId]: aprovada, de
  /// outro atendimento e sem outra mudança esperando revisão.
  bool podeMudarAprovada(
    OdontogramaRegistroModel registro,
    int? atendimentoId,
  ) =>
      _mudancaAprovadaDisponivel &&
      atendimentoId != null &&
      registro.atendimentoId != atendimentoId &&
      registro.tipo == TipoRegistro.marca &&
      registro.situacao == SituacaoMarca.aprovada &&
      mudancaPendente(registro) == null;

  /// Versões de uma marca, da mais antiga para a mais nova.
  List<EventoOdontogramaModel> eventosDe(int registroId) => [
    for (final e in _historico)
      if (e.registroId == registroId) e,
  ];

  /// Versões das marcas de um dente, da mais nova para a mais antiga.
  List<EventoOdontogramaModel> eventosDoDente(int dente) => [
    for (final e in _historico.reversed)
      if (e.numeroDente == dente) e,
  ];

  /// O que o atendimento fez nas marcas, da mais antiga para a mais nova.
  List<EventoOdontogramaModel> eventosDoAtendimento(int atendimentoId) => [
    for (final e in _historico)
      if (e.atendimentoId == atendimentoId) e,
  ];

  /// Como a marca estava quando foi criada, se ela mudou depois.
  /// Null quando não houve edição (ou sem histórico).
  EstadoMarca? estadoOriginal(OdontogramaRegistroModel registro) {
    final eventos = eventosDe(registro.id);
    if (!eventos.any((e) => e.acao == AcaoOdontograma.editada)) return null;
    final criada = eventos
        .where((e) => e.acao == AcaoOdontograma.criada)
        .firstOrNull;
    return criada?.depois ??
        eventos.firstWhere((e) => e.acao == AcaoOdontograma.editada).antes;
  }

  static Map<int, List<OdontogramaRegistroModel>> agrupar(
    Iterable<OdontogramaRegistroModel> registros,
  ) {
    final map = <int, List<OdontogramaRegistroModel>>{};
    for (final registro in registros) {
      map.putIfAbsent(registro.numeroDente, () => []).add(registro);
    }
    return map;
  }

  List<OdontogramaRegistroModel> doAtendimento(int atendimentoId) => [
    for (final r in _registros)
      if (r.atendimentoId == atendimentoId) r,
  ];

  /// Marcas aprovadas antes de [registro], no mesmo dente e na mesma face:
  /// só as do atendimento mais recente.
  List<OdontogramaRegistroModel> aprovadasAntes(
    OdontogramaRegistroModel registro,
  ) {
    final antes = [
      for (final r in _registros)
        if (r.id < registro.id &&
            r.atendimentoId != registro.atendimentoId &&
            r.situacao == SituacaoMarca.aprovada &&
            r.numeroDente == registro.numeroDente &&
            r.face == registro.face)
          r,
    ]..sort((a, b) => a.id.compareTo(b.id));
    return [
      for (final r in antes)
        if (r.atendimentoId == antes.last.atendimentoId) r,
    ];
  }

  String condicaoNome(int condicaoId) {
    for (final condicao in _condicoes) {
      if (condicao.id == condicaoId) return condicao.nome;
    }
    return 'Condição #$condicaoId';
  }

  String? condicaoCodigo(int condicaoId) {
    for (final condicao in _condicoes) {
      if (condicao.id == condicaoId) return condicao.codigo;
    }
    return null;
  }

  void selectTooth(int? tooth) {
    _selectedTooth = tooth;
    notifyListeners();
  }

  /// [manterDente]: recarrega sem esconder o mapa nem perder a seleção.
  Future<void> load({
    required int prontuarioId,
    int? atendimentoId,
    bool manterDente = false,
  }) async {
    final pedido = ++_pedido;
    // Ao abrir, nunca sobra o odontograma anterior.
    if (!manterDente || !mostra(prontuarioId)) {
      _registros = const [];
      _historico = const [];
      _historicoDisponivel = null;
      // Ao abrir de novo, tenta outra vez: o servidor pode ter ganhado a rota.
      _mudancaAprovadaDisponivel = true;
      _selectedTooth = null;
      _carregado = false;
      _listaDesatualizada = false;
    }
    _prontuarioId = prontuarioId;
    _atendimentoId = atendimentoId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final historico = _buscarHistorico(prontuarioId);
      final (registros, condicoes) = await (
        repository.listByProntuario(prontuarioId),
        repository.listCondicoes(),
      ).wait;
      final eventos = await historico;
      if (pedido != _pedido) return;
      _registros = registros;
      _condicoes = condicoes;
      _aplicarHistorico(eventos);
      _carregado = true;
      _listaDesatualizada = false;
    } on ParallelWaitError<Object?, (AsyncError?, AsyncError?)> catch (error) {
      if (pedido != _pedido) return;
      final (a, b) = error.errors;
      _errorMessage = apiErrorMessage((a ?? b)!.error, fallback: _loadFailed);
    } finally {
      // Um pedido mais novo cuida do próprio carregamento.
      if (pedido == _pedido) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Cria (registro == null) ou atualiza um registro. Retorna a mensagem de erro, se houver.
  Future<String?> save(
    OdontogramaRegistroInput input, {
    OdontogramaRegistroModel? registro,
  }) async {
    final atendimentoId = registro?.atendimentoId ?? _atendimentoId;
    if (atendimentoId == null) {
      return 'Nenhum atendimento ativo para registrar.';
    }
    return _run(() async {
      if (registro == null) {
        await repository.create(atendimentoId: atendimentoId, input: input);
      } else {
        await repository.update(
          atendimentoId: atendimentoId,
          registroId: registro.id,
          input: input,
        );
      }
    });
  }

  /// Altera uma condição aprovada no atendimento aberto. A mudança vai para
  /// a revisão com a ficha.
  Future<String?> alterarAprovada(
    OdontogramaRegistroModel aprovada,
    OdontogramaRegistroInput input, {
    required String motivo,
  }) => _mudarAprovada(
    (atendimentoId) => repository.alterarAprovada(
      atendimentoId: atendimentoId,
      registroId: aprovada.id,
      input: input,
      motivo: motivo,
    ),
  );

  /// Pede a remoção de uma condição aprovada no atendimento aberto.
  Future<String?> removerAprovada(
    OdontogramaRegistroModel aprovada, {
    required String motivo,
  }) => _mudarAprovada(
    (atendimentoId) => repository.removerAprovada(
      atendimentoId: atendimentoId,
      registroId: aprovada.id,
      motivo: motivo,
    ),
  );

  Future<String?> _mudarAprovada(
    Future<void> Function(int atendimentoId) mudar,
  ) async {
    final atendimentoId = _atendimentoId;
    if (atendimentoId == null) {
      return 'Nenhum atendimento ativo para registrar.';
    }
    final erro = await _run(() async {
      try {
        await mudar(atendimentoId);
      } on OdontogramaRecursoIndisponivel {
        _mudancaAprovadaDisponivel = false;
        rethrow;
      }
    });
    return erro;
  }

  Future<String?> remove(OdontogramaRegistroModel registro) async {
    return _run(
      () => repository.delete(
        atendimentoId: registro.atendimentoId,
        registroId: registro.id,
      ),
    );
  }

  Future<String?> _run(Future<void> Function() action) async {
    // Um segundo toque gravaria em dobro.
    if (_isSaving) return 'Aguarde a alteração anterior terminar.';
    final prontuarioId = _prontuarioId!;
    _isSaving = true;
    notifyListeners();
    try {
      await action();
    } on OdontogramaRecursoIndisponivel {
      _isSaving = false;
      notifyListeners();
      return _semMudancaAprovada;
    } catch (error) {
      _isSaving = false;
      notifyListeners();
      return apiErrorMessage(error, fallback: _saveFailed);
    }
    // Daqui em diante já está salvo: a falha da lista não é falha ao salvar.
    if (_prontuarioId == prontuarioId) {
      final pedido = ++_pedido;
      try {
        final historico = _buscarHistorico(prontuarioId);
        final registros = await repository.listByProntuario(prontuarioId);
        final eventos = await historico;
        if (pedido == _pedido) {
          _registros = registros;
          _aplicarHistorico(eventos);
          _listaDesatualizada = false;
        }
      } catch (_) {
        if (pedido == _pedido) _listaDesatualizada = true;
      }
      if (pedido == _pedido) _isLoading = false;
    }
    _isSaving = false;
    notifyListeners();
    return null;
  }

  /// Null quando não veio (rota inexistente ou falha): o resto continua.
  Future<List<EventoOdontogramaModel>?> _buscarHistorico(
    int prontuarioId,
  ) async {
    try {
      return await repository.listHistorico(prontuarioId);
    } catch (_) {
      return null;
    }
  }

  void _aplicarHistorico(List<EventoOdontogramaModel>? eventos) {
    _historicoDisponivel = eventos != null;
    _historico = eventos ?? const [];
  }

  static const _semMudancaAprovada =
      'O servidor ainda não permite alterar ou remover condições aprovadas. '
      'Se a condição mudou, registre a condição atual como uma marca nova '
      'neste atendimento: o professor verá o antes e o agora.';

  static const _loadFailed = 'Não foi possível carregar o odontograma.';
  static const _saveFailed = 'Não foi possível salvar a alteração.';
}
