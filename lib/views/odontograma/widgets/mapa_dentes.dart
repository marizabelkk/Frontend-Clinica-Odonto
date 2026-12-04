import 'dart:ui';

import '../../../models/odontograma_model.dart';

/// Numeração FDI e faces dos dentes.
abstract final class MapaDentes {
  /// Arcadas na ordem do desenho: lado direito e lado esquerdo do paciente.
  static const arcadas = [
    ([18, 17, 16, 15, 14, 13, 12, 11], [21, 22, 23, 24, 25, 26, 27, 28]),
    ([48, 47, 46, 45, 44, 43, 42, 41], [31, 32, 33, 34, 35, 36, 37, 38]),
    ([55, 54, 53, 52, 51], [61, 62, 63, 64, 65]),
    ([85, 84, 83, 82, 81], [71, 72, 73, 74, 75]),
  ];

  static final List<int> dentes = [
    for (final (direita, esquerda) in arcadas) ...[...direita, ...esquerda],
  ]..sort();

  static bool isDeciduous(int tooth) => tooth >= 51;

  static String describe(int tooth) =>
      'Dente $tooth · ${isDeciduous(tooth) ? 'decíduo' : 'permanente'}';

  static bool isUpper(int tooth) => const [1, 2, 5, 6].contains(tooth ~/ 10);

  /// Face do meio do desenho.
  static FaceDente centerFace(int tooth) =>
      tooth % 10 <= 3 ? FaceDente.incisal : FaceDente.oclusal;

  /// Faces aceitas pela arcada e pelo grupo anatômico do dente.
  static List<FaceDente> facesForTooth(int tooth) => [
    isUpper(tooth) ? FaceDente.vestibular : FaceDente.lingual,
    isUpper(tooth) ? FaceDente.palatina : FaceDente.vestibular,
    FaceDente.mesial,
    FaceDente.distal,
    centerFace(tooth),
    FaceDente.denteInteiro,
  ];

  /// Posição da face no desenho: de -1 a 1, a partir do centro do dente.
  static Offset facePosition(int tooth, FaceDente face) {
    const borda = .68;
    // O lado mesial aponta para o meio da boca.
    final mesial = const [1, 4, 5, 8].contains(tooth ~/ 10) ? borda : -borda;
    final externa = isUpper(tooth) ? -borda : borda;
    return switch (face) {
      FaceDente.vestibular => Offset(0, externa),
      FaceDente.lingual || FaceDente.palatina => Offset(0, -externa),
      FaceDente.mesial => Offset(mesial, 0),
      FaceDente.distal => Offset(-mesial, 0),
      FaceDente.oclusal ||
      FaceDente.incisal ||
      FaceDente.denteInteiro => Offset.zero,
    };
  }
}
