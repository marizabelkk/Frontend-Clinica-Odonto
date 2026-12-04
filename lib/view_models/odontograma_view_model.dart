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
  List<OdontogramaRegistroModel> get selectedToothRegistros =>
      _registros.where((r) => r.numeroDente == _selectedTooth).toList()
        ..sort((a, b) => b.id.compareTo(a.id));

  Map<int, List<OdontogramaRegistroModel>> get registrosPorDente =>
      agrupar(_registros);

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
      final (registros, condicoes) = await (
        repository.listByProntuario(prontuarioId),
        repository.listCondicoes(),
      ).wait;
      if (pedido != _pedido) return;
      _registros = registros;
      _condicoes = condicoes;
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
    } catch (error) {
      _isSaving = false;
      notifyListeners();
      return apiErrorMessage(error, fallback: _saveFailed);
    }
    // Daqui em diante já está salvo: a falha da lista não é falha ao salvar.
    if (_prontuarioId == prontuarioId) {
      final pedido = ++_pedido;
      try {
        final registros = await repository.listByProntuario(prontuarioId);
        if (pedido == _pedido) {
          _registros = registros;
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

  static const _loadFailed = 'Não foi possível carregar o odontograma.';
  static const _saveFailed = 'Não foi possível salvar a alteração.';
}
