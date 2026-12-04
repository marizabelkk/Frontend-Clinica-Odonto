import 'dart:typed_data';

import '../models/documento_model.dart';
import '../services/repositories/documento_repository.dart';
import 'sessao_view_model.dart';

/// Documentos, exames e termo de consentimento de um prontuário.
class DocumentosViewModel extends SessaoViewModel {
  DocumentosViewModel({required this.repository});

  final DocumentoRepository repository;

  int? _prontuarioId;
  int _pedido = 0;
  DocumentosProntuario? _dados;
  String? _erro;
  bool _isLoading = false;
  bool _indisponivel = false;
  double? _progresso;
  bool _ocupado = false;

  List<DocumentoModel> get documentos => _dados?.documentos ?? const [];
  TermoConsentimentoModel? get termo => _dados?.termo;
  String? get erro => _erro;
  bool get isLoading => _isLoading;

  /// O servidor ainda não guarda documentos: só o termo em branco funciona.
  bool get indisponivel => _indisponivel;

  /// De 0 a 1 enquanto um arquivo sobe; null fora do envio.
  double? get progresso => _progresso;
  bool get enviando => _progresso != null;

  /// Os dados na tela são deste prontuário.
  bool mostra(int prontuarioId) =>
      _prontuarioId == prontuarioId && (_dados != null || _indisponivel);

  DocumentoModel? documento(int? id) {
    for (final d in documentos) {
      if (d.id == id) return d;
    }
    return null;
  }

  Future<void> load(int prontuarioId) async {
    final pedido = ++_pedido;
    if (_prontuarioId != prontuarioId) {
      _dados = null;
      _indisponivel = false;
    }
    _prontuarioId = prontuarioId;
    _isLoading = true;
    _erro = null;
    notifyListeners();
    try {
      final dados = await repository.listar(prontuarioId);
      if (pedido != _pedido) return;
      _dados = dados;
      _indisponivel = false;
    } on DocumentosIndisponiveis {
      if (pedido != _pedido) return;
      _dados = null;
      _indisponivel = true;
    } catch (error) {
      if (pedido != _pedido) return;
      _erro = DocumentoRepository.mensagem(
        error,
        fallback: 'Não foi possível carregar os documentos.',
      );
    } finally {
      if (pedido == _pedido) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Null quando deu certo; senão, a mensagem do erro.
  Future<String?> enviar(NovoDocumento novo) async {
    final prontuarioId = _prontuarioId;
    if (prontuarioId == null) return 'Prontuário não carregado.';
    if (_ocupado) return 'Aguarde o envio anterior terminar.';
    final problema = problemaDoArquivo(novo.nomeArquivo, novo.bytes.length);
    if (problema != null) return problema;
    _ocupado = true;
    _progresso = 0;
    notifyListeners();
    try {
      await repository.enviar(
        prontuarioId,
        novo,
        onProgresso: (valor) {
          _progresso = valor;
          notifyListeners();
        },
      );
    } catch (error) {
      if (error is DocumentosIndisponiveis) _indisponivel = true;
      return DocumentoRepository.mensagem(
        error,
        fallback: 'Não foi possível enviar o arquivo.',
      );
    } finally {
      _ocupado = false;
      _progresso = null;
      notifyListeners();
    }
    if (_prontuarioId == prontuarioId) await load(prontuarioId);
    return null;
  }

  /// Os bytes do arquivo, ou a mensagem do erro.
  Future<(Uint8List?, String?)> baixar(DocumentoModel documento) async {
    try {
      return (await repository.baixar(documento.id), null);
    } catch (error) {
      return (
        null,
        DocumentoRepository.mensagem(
          error,
          fallback: 'Não foi possível abrir o arquivo.',
        ),
      );
    }
  }

  Future<String?> remover(
    DocumentoModel documento, {
    required String motivo,
  }) async {
    final prontuarioId = _prontuarioId;
    if (_ocupado || prontuarioId == null) {
      return 'Aguarde a ação anterior terminar.';
    }
    _ocupado = true;
    try {
      await repository.remover(documento.id, motivo: motivo);
    } catch (error) {
      return DocumentoRepository.mensagem(
        error,
        fallback: 'Não foi possível remover o documento.',
      );
    } finally {
      _ocupado = false;
    }
    if (_prontuarioId == prontuarioId) await load(prontuarioId);
    return null;
  }
}
