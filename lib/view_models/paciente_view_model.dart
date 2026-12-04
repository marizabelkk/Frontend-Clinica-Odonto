import '../core/network/api_errors.dart';
import '../models/paciente_model.dart';
import '../models/prontuario_model.dart';
import '../services/repositories/paciente_repository.dart';
import 'sessao_view_model.dart';

class PacienteViewModel extends SessaoViewModel {
  PacienteViewModel({required this.repository});

  final PacienteRepository repository;

  List<PacienteModel> _pacientes = const [];

  /// Só vale a resposta da última busca.
  int _ultimaBusca = 0;

  /// Só vale a resposta do último prontuário pedido.
  int _ultimoProntuario = 0;
  ProntuarioModel? _prontuario;
  String? _errorMessage;
  String? _saveErrorMessage;
  bool _isLoading = false;
  bool _isCreating = false;
  bool _isDeleting = false;

  List<PacienteModel> get pacientes => _pacientes;
  ProntuarioModel? get prontuario => _prontuario;
  String? get errorMessage => _errorMessage;

  /// Erro do formulário, separado do erro da lista e do prontuário.
  String? get saveErrorMessage => _saveErrorMessage;
  bool get isLoading => _isLoading;
  bool get isCreating => _isCreating;
  bool get isDeleting => _isDeleting;

  Future<void> loadPatients({String? query}) async {
    final busca = ++_ultimaBusca;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final normalizedQuery = query?.trim() ?? '';
      final List<PacienteModel> encontrados;
      if (normalizedQuery.isEmpty) {
        encontrados = await repository.searchPatients();
      } else if (_looksLikeCpf(normalizedQuery)) {
        final digits = normalizedQuery.replaceAll(RegExp(r'\D'), '');
        // A API só acha CPF completo; número menor é código do prontuário.
        encontrados = digits.isEmpty || digits.length >= 11
            ? await repository.searchPatients(cpf: normalizedQuery)
            : await repository.searchPatients(nome: digits);
      } else {
        encontrados = await repository.searchPatients(nome: normalizedQuery);
      }
      if (busca == _ultimaBusca) _pacientes = encontrados;
    } catch (error) {
      if (busca == _ultimaBusca) {
        _pacientes = const [];
        _errorMessage = PacienteRepository.userMessageFor(error);
      }
    } finally {
      if (busca == _ultimaBusca) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<PacienteModel?> createPatient(PacienteModel paciente) async {
    _isCreating = true;
    _saveErrorMessage = null;
    notifyListeners();

    try {
      final created = await repository.createPatient(paciente);
      if (created.pacienteId == null) {
        throw const FormatException(
          'A resposta não contém o identificador paciente_id.',
        );
      }
      return created;
    } catch (error) {
      _saveErrorMessage = PacienteRepository.userMessageFor(error);
      return null;
    } finally {
      _isCreating = false;
      notifyListeners();
    }
  }

  Future<PacienteModel?> updatePatient(PacienteModel paciente) async {
    _isCreating = true;
    _saveErrorMessage = null;
    notifyListeners();
    try {
      return await repository.updatePatient(paciente);
    } catch (error) {
      _saveErrorMessage = PacienteRepository.userMessageFor(error);
      return null;
    } finally {
      _isCreating = false;
      notifyListeners();
    }
  }

  Future<bool> deletePatient(int id) async {
    _isDeleting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await repository.deletePatient(id);
      _pacientes = _pacientes
          .where((patient) => patient.pacienteId != id)
          .toList();
      return true;
    } catch (error) {
      _errorMessage = PacienteRepository.userMessageFor(error);
      return false;
    } finally {
      _isDeleting = false;
      notifyListeners();
    }
  }

  Future<void> loadProntuario(int pacienteId) async {
    final pedido = ++_ultimoProntuario;
    _isLoading = true;
    _errorMessage = null;
    _prontuario = null;
    notifyListeners();

    try {
      final recebido = await repository.getProntuario(pacienteId);
      if (pedido == _ultimoProntuario) _prontuario = recebido;
    } catch (error) {
      if (pedido == _ultimoProntuario) {
        _errorMessage = PacienteRepository.userMessageFor(error);
      }
    } finally {
      if (pedido == _ultimoProntuario) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Recarrega sem esconder o que está na tela. False se falhou.
  Future<bool> atualizarProntuario(int pacienteId) async {
    final pedido = ++_ultimoProntuario;
    try {
      final recebido = await repository.getProntuario(pacienteId);
      if (pedido != _ultimoProntuario) return true;
      _prontuario = recebido;
      return true;
    } catch (_) {
      return pedido != _ultimoProntuario;
    } finally {
      if (pedido == _ultimoProntuario) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Devolvem a mensagem de erro, ou null se deu certo.
  Future<String?> salvarClinico(
    int pacienteId,
    TipoClinico tipo,
    Map<String, Object?> dados, {
    int? id,
  }) => _clinico(() => repository.saveClinico(pacienteId, tipo, dados, id: id));

  Future<String?> retirarClinico(int pacienteId, TipoClinico tipo, int id) =>
      _clinico(() => repository.removeClinico(pacienteId, tipo, id));

  Future<String?> _clinico(Future<void> Function() acao) async {
    try {
      await acao();
      return null;
    } catch (error) {
      return apiErrorMessage(
        error,
        fallback: 'Não foi possível salvar. Tente novamente.',
      );
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  bool _looksLikeCpf(String value) =>
      value.isNotEmpty && RegExp(r'^[\d.\-/\s]+$').hasMatch(value);
}
