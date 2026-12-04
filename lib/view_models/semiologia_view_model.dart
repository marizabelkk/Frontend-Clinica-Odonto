import '../core/utils/historico_ficha.dart';
import '../models/ficha_semiologia_model.dart';
import '../services/repositories/semiologia_repository.dart';
import 'sessao_view_model.dart';

class SemiologiaViewModel extends SessaoViewModel {
  SemiologiaViewModel({required this.repository});

  final SemiologiaRepository repository;

  String? _errorMessage;

  String? get errorMessage => _errorMessage;

  Future<FichaSemiologiaModel?> loadFicha(int fichaId) async {
    _errorMessage = null;
    notifyListeners();
    try {
      return await repository.getFicha(fichaId);
    } catch (error) {
      _errorMessage = SemiologiaRepository.userMessageFor(error);
      return null;
    } finally {
      notifyListeners();
    }
  }

  /// Null quando não pôde ser carregado.
  Future<List<ItemHistorico>?> loadHistorico(
    int fichaId, {
    int? alunoInativoId,
  }) async {
    try {
      final (historico, decisoes) = await (
        repository.listHistorico(fichaId),
        repository.listDecisoes(fichaId),
      ).wait;
      return montarHistorico(
        historico,
        decisoes,
        alunoInativoId: alunoInativoId,
      );
    } catch (_) {
      return null;
    }
  }

  /// Status para onde a ficha voltou, ou null se não deu certo.
  Future<StatusFicha?> cancelarEnvio(int fichaId) async {
    _errorMessage = null;
    notifyListeners();
    try {
      return await repository.cancelarEnvio(fichaId);
    } catch (error) {
      _errorMessage = SemiologiaRepository.userMessageFor(error);
      return null;
    } finally {
      notifyListeners();
    }
  }

  Future<bool> deleteDraft({
    required int fichaId,
    required StatusFicha status,
  }) async {
    if (status != StatusFicha.rascunho) {
      _errorMessage = 'Somente fichas em rascunho podem ser excluídas.';
      notifyListeners();
      return false;
    }
    _errorMessage = null;
    notifyListeners();
    try {
      await repository.deleteDraft(fichaId);
      return true;
    } catch (error) {
      _errorMessage = SemiologiaRepository.userMessageFor(error);
      return false;
    } finally {
      notifyListeners();
    }
  }

  Future<bool> saveDraft({
    required int fichaId,
    required SemiologiaDraftModel draft,
    required StatusFicha currentStatus,
  }) async {
    if (currentStatus != StatusFicha.rascunho &&
        currentStatus != StatusFicha.correcaoSolicitada) {
      _errorMessage = 'A ficha não está em um estado editável pelo aluno.';
      notifyListeners();
      return false;
    }
    _errorMessage = null;
    notifyListeners();
    try {
      await repository.saveDraft(fichaId: fichaId, draft: draft);
      return true;
    } catch (error) {
      _errorMessage = SemiologiaRepository.userMessageFor(error);
      return false;
    } finally {
      notifyListeners();
    }
  }

  Future<bool> submit({
    required int fichaId,
    required StatusFicha currentStatus,
  }) async {
    if (currentStatus != StatusFicha.rascunho &&
        currentStatus != StatusFicha.correcaoSolicitada) {
      _errorMessage = 'A ficha não pode ser enviada no estado atual.';
      notifyListeners();
      return false;
    }
    _errorMessage = null;
    notifyListeners();
    try {
      final status = await repository.submit(fichaId);
      return status == StatusFicha.aguardandoAprovacao;
    } catch (error) {
      _errorMessage = SemiologiaRepository.userMessageFor(error);
      return false;
    } finally {
      notifyListeners();
    }
  }
}
