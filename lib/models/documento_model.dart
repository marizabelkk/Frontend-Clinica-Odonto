import '../core/utils/api_date.dart';

/// Para que serve o arquivo anexado ao prontuário.
enum TipoDocumento {
  termoConsentimento('TERMO_CONSENTIMENTO', 'Termo de consentimento'),
  exame('EXAME', 'Exame'),
  documento('DOCUMENTO', 'Documento'),

  /// Tipo que o app ainda não conhece.
  desconhecido('', 'Outro');

  const TipoDocumento(this.apiValue, this.label);

  final String apiValue;
  final String label;

  /// Os que o usuário pode escolher ao anexar.
  static const anexaveis = [exame, documento, termoConsentimento];

  static TipoDocumento tentar(Object? value) => values.firstWhere(
    (tipo) => tipo != desconhecido && tipo.apiValue == value,
    orElse: () => desconhecido,
  );
}

/// Formatos aceitos e o tamanho máximo de um anexo.
const extensoesDocumento = ['pdf', 'jpg', 'jpeg', 'png'];
const tamanhoMaximoDocumento = 10 * 1024 * 1024;

String? mimeDaExtensao(String nome) => switch (_extensao(nome)) {
  'pdf' => 'application/pdf',
  'jpg' || 'jpeg' => 'image/jpeg',
  'png' => 'image/png',
  _ => null,
};

String _extensao(String nome) {
  final ponto = nome.lastIndexOf('.');
  return ponto < 0 ? '' : nome.substring(ponto + 1).toLowerCase();
}

/// Ex.: "820 KB", "2,4 MB".
String formatarTamanho(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
  final mb = (bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',');
  return '$mb MB';
}

/// Por que o arquivo não pode ser enviado; null se pode.
String? problemaDoArquivo(String nome, int tamanho) {
  if (mimeDaExtensao(nome) == null) {
    return 'Formato não aceito. Use PDF, JPG ou PNG.';
  }
  if (tamanho == 0) return 'O arquivo está vazio.';
  if (tamanho > tamanhoMaximoDocumento) {
    return 'O arquivo tem ${formatarTamanho(tamanho)}. O limite é '
        '${formatarTamanho(tamanhoMaximoDocumento)}.';
  }
  return null;
}

/// Arquivo anexado ao prontuário (`GET prontuarios/{id}/documentos`).
class DocumentoModel {
  const DocumentoModel({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.nomeArquivo,
    this.atendimentoId,
    this.mimeType,
    this.tamanho,
    this.observacao,
    this.dataDocumento,
    this.assinadoPor,
    this.enviadoPor,
    this.enviadoPorId,
    this.enviadoEm,
  });

  final int id;
  final TipoDocumento tipo;
  final String titulo, nomeArquivo;
  final int? atendimentoId;
  final String? mimeType;
  final int? tamanho;
  final String? observacao;

  /// Data do exame ou da assinatura, que pode ser anterior ao envio.
  final DateTime? dataDocumento;

  /// No termo: quem assinou (o paciente ou o responsável).
  final String? assinadoPor;
  final String? enviadoPor;
  final int? enviadoPorId;
  final DateTime? enviadoEm;

  String get _mime => mimeType ?? mimeDaExtensao(nomeArquivo) ?? '';
  bool get imagem => _mime.startsWith('image/');
  bool get pdf => _mime == 'application/pdf';

  /// Null se faltar o mínimo para mostrar o item.
  static DocumentoModel? tentar(Object? json) {
    if (json is! Map) return null;
    final id = json['id'], nome = json['nome_arquivo'];
    if (id is! int || nome is! String || nome.trim().isEmpty) return null;
    String? texto(String campo) => switch (json[campo]) {
      final String valor when valor.trim().isNotEmpty => valor.trim(),
      _ => null,
    };
    return DocumentoModel(
      id: id,
      tipo: TipoDocumento.tentar(json['tipo']),
      titulo: texto('titulo') ?? nome,
      nomeArquivo: nome,
      atendimentoId: json['atendimento_id'] is int
          ? json['atendimento_id'] as int
          : null,
      mimeType: texto('mime_type'),
      tamanho: json['tamanho'] is int ? json['tamanho'] as int : null,
      observacao: texto('observacao'),
      dataDocumento: parseApiDate(json['data_documento']),
      assinadoPor: texto('assinado_por'),
      enviadoPor: texto('enviado_por'),
      enviadoPorId: json['enviado_por_id'] is int
          ? json['enviado_por_id'] as int
          : null,
      enviadoEm: parseApiDate(json['enviado_em']),
    );
  }
}

enum SituacaoTermo {
  assinado('ASSINADO'),
  pendente('PENDENTE'),

  /// O paciente retirou o consentimento.
  revogado('REVOGADO');

  const SituacaoTermo(this.apiValue);

  final String apiValue;
}

/// Situação do termo de consentimento do paciente.
class TermoConsentimentoModel {
  const TermoConsentimentoModel({
    required this.situacao,
    this.documentoId,
    this.assinadoEm,
    this.assinadoPor,
  });

  final SituacaoTermo situacao;
  final int? documentoId;
  final DateTime? assinadoEm;
  final String? assinadoPor;

  /// O bloco `termo_consentimento`; sem ele (ou com situação desconhecida),
  /// a situação sai dos documentos: o termo mais recente anexado.
  static TermoConsentimentoModel deResposta(
    Object? json,
    List<DocumentoModel> documentos,
  ) {
    if (json is Map) {
      for (final situacao in SituacaoTermo.values) {
        if (situacao.apiValue == json['situacao']) {
          return TermoConsentimentoModel(
            situacao: situacao,
            documentoId: json['documento_id'] is int
                ? json['documento_id'] as int
                : null,
            assinadoEm: parseApiDate(json['assinado_em']),
            assinadoPor: switch (json['assinado_por']) {
              final String nome when nome.trim().isNotEmpty => nome.trim(),
              _ => null,
            },
          );
        }
      }
    }
    final termos = [
      for (final d in documentos)
        if (d.tipo == TipoDocumento.termoConsentimento) d,
    ]..sort((a, b) => b.id.compareTo(a.id));
    if (termos.isEmpty) {
      return const TermoConsentimentoModel(situacao: SituacaoTermo.pendente);
    }
    final termo = termos.first;
    return TermoConsentimentoModel(
      situacao: SituacaoTermo.assinado,
      documentoId: termo.id,
      assinadoEm: termo.dataDocumento ?? termo.enviadoEm,
      assinadoPor: termo.assinadoPor,
    );
  }
}

/// A lista de documentos e a situação do termo.
class DocumentosProntuario {
  const DocumentosProntuario({required this.documentos, required this.termo});

  final List<DocumentoModel> documentos;
  final TermoConsentimentoModel termo;
}
