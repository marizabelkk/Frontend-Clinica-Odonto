import '../models/atendimento_model.dart';
import '../models/ficha_revisao_model.dart';
import '../models/ficha_semiologia_model.dart';
import '../models/paciente_model.dart';
import '../models/professor_ficha_model.dart';
import '../services/repositories/professor_repository.dart';
import 'sessao_view_model.dart';

class ProfessorViewModel extends SessaoViewModel {
  ProfessorViewModel({required this.repository});

  final ProfessorRepository repository;
  List<ProfessorFichaModel> _pending = const [];
  ProfessorFichaModel? _selected;
  String? _errorMessage;
  bool _isLoading = false;
  bool _isSubmittingDecision = false;
  List<ProfessorFichaModel>? _approved;
  List<ProfessorFichaModel>? _returned;
  List<PacienteModel>? _patients;
  FichaDetalhesModel? _details;
  String? _overviewError;
  bool _isLoadingOverview = false;

  /// Null enquanto não carregadas (ou se o carregamento falhar).
  List<ProfessorFichaModel>? get approved => _approved;
  List<ProfessorFichaModel>? get returned => _returned;
  List<PacienteModel>? get patients => _patients;
  FichaDetalhesModel? get details => _details;
  String? get overviewError => _overviewError;
  bool get isLoadingOverview => _isLoadingOverview;

  /// Tudo o que a tela inicial do professor mostra.
  Future<void> loadDashboard() => Future.wait([loadPending(), loadOverview()]);

  /// Fichas aprovadas, devolvidas e pacientes cadastrados.
  Future<void> loadOverview() => _loadOverviewData(() async {
    final approved = repository.listByStatus(StatusFicha.aprovada);
    final returned = repository.listByStatus(StatusFicha.correcaoSolicitada);
    final patients = repository.listPatients();
    await Future.wait<Object>([approved, returned, patients]);
    _approved = [...await approved]
      ..sort((a, b) => _recentFirst(a.aprovadaEm, b.aprovadaEm));
    _returned = [...await returned]
      ..sort((a, b) => _recentFirst(a.enviadaEm, b.enviadaEm));
    _patients = await patients;
  }, onError: () => _approved = _returned = _patients = null);

  /// Só as aprovadas: é o que a Coordenação acompanha.
  Future<void> loadApproved() => _loadOverviewData(() async {
    _approved = [...await repository.listByStatus(StatusFicha.aprovada)]
      ..sort((a, b) => _recentFirst(a.aprovadaEm, b.aprovadaEm));
  }, onError: () => _approved = null);

  /// Decisões, histórico e sinais vitais da ficha selecionada.
  Future<void> loadDetails() async {
    final ficha = _selected;
    if (ficha == null) return;
    Future<T?> optional<T>(Future<T> request) async {
      try {
        return await request;
      } catch (_) {
        return null;
      }
    }

    final atendimentoId = ficha.data['atendimento_id'];
    final decisions = optional(repository.listDecisions(ficha.id));
    final history = optional(repository.listHistory(ficha.id));
    final vitals = atendimentoId is int
        ? optional(repository.listVitalSigns(atendimentoId))
        : Future<List<SinaisVitaisModel>?>.value();
    final details = FichaDetalhesModel(
      decisoes: await decisions,
      historico: await history,
      sinaisVitais: await vitals,
    );
    if (_selected?.id != ficha.id) return;
    _details = details;
    notifyListeners();
  }

  Future<void> _loadOverviewData(
    Future<void> Function() load, {
    required void Function() onError,
  }) async {
    _isLoadingOverview = true;
    _overviewError = null;
    notifyListeners();
    try {
      await load();
    } catch (error) {
      onError();
      _overviewError = ProfessorRepository.userMessageFor(error);
    } finally {
      _isLoadingOverview = false;
      notifyListeners();
    }
  }

  static int _recentFirst(DateTime? a, DateTime? b) =>
      (b ?? DateTime(0)).compareTo(a ?? DateTime(0));

  List<ProfessorFichaModel> get pending => _pending;
  ProfessorFichaModel? get selected => _selected;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get isSubmittingDecision => _isSubmittingDecision;

  Future<void> loadPending() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _pending = await repository.listPending();
    } catch (error) {
      _errorMessage = ProfessorRepository.userMessageFor(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> loadFicha(int id) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _selected = await repository.getFicha(id);
      // Só aqui: se falhar, a ficha já aberta mantém os seus detalhes.
      _details = null;
      return true;
    } catch (error) {
      _errorMessage = ProfessorRepository.userMessageFor(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> decide({
    required DecisaoProfessor decisao,
    String? observacao,
  }) async {
    final ficha = _selected;
    if (ficha == null) return false;
    _isSubmittingDecision = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await repository.registerDecision(
        fichaId: ficha.id,
        decisao: decisao,
        observacao: observacao,
      );
      _selected = null;
      await loadPending();
      return true;
    } catch (error) {
      _errorMessage = ProfessorRepository.userMessageFor(error);
      return false;
    } finally {
      _isSubmittingDecision = false;
      notifyListeners();
    }
  }

  /// A ficha aprovada volta para o aluno corrigir.
  Future<bool> reabrir(String motivo) async {
    final ficha = _selected;
    if (ficha == null) return false;
    _isSubmittingDecision = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await repository.reabrir(fichaId: ficha.id, motivo: motivo);
      return true;
    } catch (error) {
      _errorMessage = ProfessorRepository.userMessageFor(error);
      return false;
    } finally {
      _isSubmittingDecision = false;
      notifyListeners();
    }
  }

  /// Fichas anuladas, para a Coordenação. Null enquanto não carregadas.
  List<ProfessorFichaModel>? get anuladas => _anuladas;
  List<ProfessorFichaModel>? _anuladas;

  /// O servidor ainda não conhece o status `ANULADA`.
  bool get anuladasIndisponivel => _anuladasIndisponivel;
  bool _anuladasIndisponivel = false;

  Future<void> loadAnuladas() => _loadOverviewData(() async {
    try {
      final lista = await repository.listByStatus(StatusFicha.anulada);
      _anuladasIndisponivel = false;
      // Um servidor que ignore o filtro não mistura outras fichas.
      _anuladas =
          [
            for (final ficha in lista)
              if (ficha.status == StatusFicha.anulada.apiValue) ficha,
          ]..sort(
            (a, b) =>
                _recentFirst(a.anulacao?.anuladaEm, b.anulacao?.anuladaEm),
          );
    } catch (error) {
      if (!ProfessorRepository.statusRecusado(error)) rethrow;
      _anuladasIndisponivel = true;
      _anuladas = const [];
    }
  }, onError: () => _anuladas = null);

  /// Anula a ficha aberta. Falso se não deu; a mensagem fica em
  /// [errorMessage].
  Future<bool> anular(String motivo) async {
    final ficha = _selected;
    if (ficha == null) return false;
    _isSubmittingDecision = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await repository.anular(fichaId: ficha.id, motivo: motivo);
      return true;
    } catch (error) {
      _errorMessage = ProfessorRepository.mensagemAoAnular(error);
      return false;
    } finally {
      _isSubmittingDecision = false;
      notifyListeners();
    }
  }

  /// Volta para uma ficha já carregada.
  void reselect(ProfessorFichaModel ficha) {
    _selected = ficha;
    _details = null;
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
