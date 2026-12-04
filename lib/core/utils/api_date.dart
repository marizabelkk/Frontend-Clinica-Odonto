/// A API devolve datas em UTC sem fuso (ex.: `2026-11-30T23:10:00`).
/// Retorna a data no horário local do aparelho, ou null se não houver data.
DateTime? parseApiDate(Object? value) {
  if (value is! String || value.isEmpty) return null;
  final hasTime = value.contains('T');
  final hasZone =
      value.endsWith('Z') || RegExp(r'[+-]\d\d:?\d\d$').hasMatch(value);
  return DateTime.tryParse(hasZone || !hasTime ? value : '${value}Z')
      ?.toLocal();
}

/// Ex.: `30/11/2026 · 20:10`.
String formatarDataHora(DateTime data) {
  String dois(int n) => n.toString().padLeft(2, '0');
  return '${dois(data.day)}/${dois(data.month)}/${data.year} · '
      '${dois(data.hour)}:${dois(data.minute)}';
}
