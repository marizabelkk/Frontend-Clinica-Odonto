import 'package:dio/dio.dart';

import '../models/atendimento_model.dart';
import '../models/especialidade_model.dart';
import '../models/ficha_semiologia_model.dart';
import '../models/paciente_model.dart';
import '../services/repositories/atendimento_repository.dart';
import '../services/repositories/paciente_repository.dart';
import '../services/repositories/semiologia_repository.dart';
import 'sessao_view_model.dart';

/// Rascunho de Semiologia que o aluno já tem para um paciente.
class RascunhoSemiologia {
  const RascunhoSemiologia({required this.atendimento, required this.ficha});

  final AtendimentoModel atendimento;
  final FichaSemiologiaModel ficha;
}

class AtendimentoViewModel extends SessaoViewModel {
  AtendimentoViewModel({
    required this.atendimentoRepository,
    required this.semiologiaRepository,
    this.patientRepository,
  });

  final AtendimentoRepository atendimentoRepository;
  final SemiologiaRepository semiologiaRepository;
  final PacienteRepository? patientRepository;

  AtendimentoModel? _atendimento;
  FichaSemiologiaModel? _ficha;
  int? _activeProntuarioId;
  List<EspecialidadeModel> _especialidades = const [];
  String? _specialtyErrorMessage;
  String? _errorMessage;
  bool _isLoading = false;
  bool _isLoadingSpecialties = false;
  List<MeuAtendimentoModel> _myAttendances = const [];
  String? _myAttendancesError;
  bool _isLoadingMine = false;

  AtendimentoModel? get atendimento => _atendimento;
  FichaSemiologiaModel? get ficha => _ficha;
  int? get activeProntuarioId => _activeProntuarioId;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  List<EspecialidadeModel> get especialidades => _especialidades;
  String? get specialtyErrorMessage => _specialtyErrorMessage;
  bool get isLoadingSpecialties => _isLoadingSpecialties;
  List<MeuAtendimentoModel> get myAttendances => _myAttendances;
  String? get myAttendancesError => _myAttendancesError;
  bool get isLoadingMine => _isLoadingMine;

  int countForStatus(StatusFicha status) =>
      _myAttendances.where((item) => item.status == status).length;

  Future<void> loadMyAttendances() async {
    _isLoadingMine = true;
    _myAttendancesError = null;
    notifyListeners();
    try {
      final all = await atendimentoRepository.listMine();

      Map<int, PacienteModel> patientsByRecord = {};
      try {
        final patients = patientRepository == null
            ? const <PacienteModel>[]
            : await patientRepository!.searchPatients();
        patientsByRecord = {
          for (final patient in patients)
            if (patient.prontuarioId != null) patient.prontuarioId!: patient,
        };
      } catch (_) {
        // A lista de atendimentos continua útil mesmo quando os dados de paciente falham.
      }

      _myAttendances = all
          .map((attendance) {
            return MeuAtendimentoModel(
              atendimento: attendance,
              status: attendance.status,
              paciente: attendance.prontuarioId == null
                  ? null
                  : patientsByRecord[attendance.prontuarioId],
            );
          })
          .toList(growable: false);
    } catch (error) {
      _myAttendancesError = AtendimentoRepository.userMessageFor(error);
    } finally {
      _isLoadingMine = false;
      notifyListeners();
    }
  }

  Future<String?> deleteAttendance(int attendanceId) async {
    try {
      await atendimentoRepository.deleteAttendance(attendanceId);
      await loadMyAttendances();
      return null;
    } catch (error) {
      return AtendimentoRepository.userMessageFor(error);
    }
  }

  Future<List<SinaisVitaisModel>> listVitalSigns(int attendanceId) =>
      atendimentoRepository.listVitalSigns(attendanceId);
  int? get semiologiaEspecialidadeId {
    final matches = _especialidades.where(
      (item) => item.ativo && item.nome.trim().toLowerCase() == 'semiologia',
    );
    return matches.length == 1 ? matches.single.id : null;
  }

  Future<void> loadEspecialidades() async {
    _isLoadingSpecialties = true;
    _specialtyErrorMessage = null;
    notifyListeners();
    try {
      _especialidades = await atendimentoRepository.listEspecialidades();
    } catch (error) {
      _especialidades = const [];
      _specialtyErrorMessage = AtendimentoRepository.userMessageFor(error);
    } finally {
      _isLoadingSpecialties = false;
      notifyListeners();
    }
  }

  /// Cada aluno tem no máximo um rascunho de cada tipo de ficha por paciente.
  ///
  /// Devolve o rascunho de Semiologia que o aluno já tem para este
  /// prontuário, ou null quando não há nenhum. Se a busca falhar, também
  /// devolve null, mas preenche [errorMessage]: nesse caso não crie outra
  /// ficha, porque pode já existir um rascunho.
  Future<RascunhoSemiologia?> procurarRascunhoSemiologia(
    int prontuarioId,
  ) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final especialidadeId = semiologiaEspecialidadeId;
      final rascunhos = await atendimentoRepository.listMine(
        status: StatusFicha.rascunho,
      );
      // Filtra de novo aqui: o status vem da ficha mais recente do atendimento.
      final candidatos =
          rascunhos
              .where(
                (item) =>
                    item.prontuarioId == prontuarioId &&
                    item.fichaId != null &&
                    item.status == StatusFicha.rascunho &&
                    (especialidadeId == null ||
                        item.especialidadeId == null ||
                        item.especialidadeId == especialidadeId),
              )
              .toList()
            ..sort(
              (a, b) => (b.iniciadoEm ?? DateTime(0)).compareTo(
                a.iniciadoEm ?? DateTime(0),
              ),
            );
      if (candidatos.isEmpty) return null;
      final atendimento = candidatos.first;
      final ficha = await semiologiaRepository.getFicha(atendimento.fichaId!);
      // Pode ter sido enviada ou excluída em outro aparelho.
      if (ficha.status != StatusFicha.rascunho) return null;
      return RascunhoSemiologia(atendimento: atendimento, ficha: ficha);
    } catch (error) {
      _errorMessage =
          'Não foi possível verificar se você já tem um rascunho para este '
          'paciente. ${AtendimentoRepository.userMessageFor(error)}';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<FichaSemiologiaModel?> startSemiologia({
    required int prontuarioId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    var criouAtendimento = false;
    try {
      final especialidadeId = semiologiaEspecialidadeId;
      if (especialidadeId == null) {
        throw const FormatException(
          'A API não retornou uma especialidade Semiologia ativa e única.',
        );
      }
      if (_atendimento == null ||
          _activeProntuarioId != prontuarioId ||
          _ficha != null) {
        _atendimento = await atendimentoRepository.create(
          prontuarioId: prontuarioId,
          especialidadeId: especialidadeId,
        );
        _activeProntuarioId = prontuarioId;
        _ficha = null;
        criouAtendimento = true;
      }
      _ficha = await semiologiaRepository.createFicha(_atendimento!.id);
      return _ficha;
    } catch (error) {
      // A API recusou com 409: já existe um rascunho deste tipo (ex.: criado
      // em outro aparelho). O atendimento novo ficaria vazio, então é desfeito.
      if (criouAtendimento &&
          error is DioException &&
          error.response?.statusCode == 409) {
        await _desfazerAtendimentoVazio();
      }
      _errorMessage = error is FormatException
          ? AtendimentoRepository.userMessageFor(error)
          : SemiologiaRepository.userMessageFor(error);
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _desfazerAtendimentoVazio() async {
    final atendimento = _atendimento;
    _atendimento = null;
    _activeProntuarioId = null;
    if (atendimento == null) return;
    try {
      await atendimentoRepository.deleteAttendance(atendimento.id);
    } catch (_) {
      // Sem fichas, ele não aparece para ninguém; a API pode limpar depois.
    }
  }

  Future<bool> saveVitalSigns(
    SinaisVitaisModel sinaisVitais, {
    int? atendimentoId,
  }) async {
    final targetId = atendimentoId ?? _atendimento?.id;
    if (targetId == null) {
      _errorMessage = 'Inicie um atendimento antes de salvar sinais vitais.';
      notifyListeners();
      return false;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await atendimentoRepository.saveVitalSigns(
        atendimentoId: targetId,
        sinaisVitais: sinaisVitais,
      );
      return true;
    } catch (error) {
      _errorMessage = AtendimentoRepository.userMessageFor(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Devolve a mensagem de erro, ou null se apagou.
  Future<String?> clearVitalSigns(int attendanceId) async {
    try {
      await atendimentoRepository.clearVitalSigns(attendanceId);
      return null;
    } catch (error) {
      return AtendimentoRepository.userMessageFor(error);
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  String nomeEspecialidade(int id) {
    for (final item in especialidades) {
      if (item.id == id) return item.nome;
    }
    return 'Especialidade #$id';
  }
}
