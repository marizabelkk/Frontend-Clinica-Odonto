import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../../models/documento_model.dart';

/// Arquivo escolhido no aparelho, já lido.
class ArquivoEscolhido {
  const ArquivoEscolhido({required this.nome, required this.bytes});

  final String nome;
  final Uint8List bytes;

  int get tamanho => bytes.length;
}

/// Escolhe e salva arquivos no aparelho. Os testes trocam por um falso.
class ArquivosDispositivo {
  const ArquivosDispositivo();

  /// Null se a pessoa desistiu.
  Future<ArquivoEscolhido?> escolher() async {
    final arquivo = await FilePicker.pickFile(
      dialogTitle: 'Escolher documento',
      type: FileType.custom,
      allowedExtensions: extensoesDocumento,
    );
    if (arquivo == null) return null;
    return ArquivoEscolhido(
      nome: arquivo.name,
      bytes: await arquivo.readAsBytes(),
    );
  }

  /// Falso se a pessoa desistiu.
  Future<bool> salvar(Uint8List bytes, String nomeArquivo) async =>
      await FilePicker.saveFile(
        fileName: nomeArquivo,
        bytes: bytes,
        mimeType: mimeDaExtensao(nomeArquivo) ?? 'application/octet-stream',
        dialogTitle: 'Salvar documento',
      ) !=
      null;
}
