/// A API devolve datas em UTC sem fuso (ex.: `2026-11-30T23:10:00`).
/// Retorna a data no horário local do aparelho, ou null se não houver data.
DateTime? parseApiDate(Object? value) {
  if (value is! String || value.isEmpty) return null;
  final hasTime = value.contains('T');
  final hasZone =
      value.endsWith('Z') || RegExp(r'[+-]\d\d:?\d\d$').hasMatch(value);
  return DateTime.tryParse(
    hasZone || !hasTime ? value : '${value}Z',
  )?.toLocal();
}

String _dois(int n) => n.toString().padLeft(2, '0');

/// Ex.: `30/11/2026`.
String formatarData(DateTime data) =>
    '${_dois(data.day)}/${_dois(data.month)}/${data.year}';

/// Ex.: `Ana Souza · 30/11/2026 · 20:10`, só com o que houver.
String autorEData(String? autor, DateTime? data) =>
    [?autor, if (data != null) formatarDataHora(data)].join(' · ');

/// Ex.: `30/11/2026 · 20:10`.
String formatarDataHora(DateTime data) =>
    '${formatarData(data)} · ${_dois(data.hour)}:${_dois(data.minute)}';
