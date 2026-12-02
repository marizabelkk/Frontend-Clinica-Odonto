/// Extrai o token do link de ativação enviado por e-mail (`/?convite=<token>`).
///
/// Procura na query da URL e, por segurança, também depois do `#` (estratégia
/// de URL com hash do Flutter Web). Retorna null quando não há convite.
String? inviteTokenFromUri(Uri uri) {
  final direct = uri.queryParameters['convite'];
  if (direct != null && direct.isNotEmpty) return direct;

  final fragment = uri.fragment;
  final queryStart = fragment.indexOf('?');
  if (queryStart == -1) return null;
  final inFragment = Uri.splitQueryString(
    fragment.substring(queryStart + 1),
  )['convite'];
  return inFragment == null || inFragment.isEmpty ? null : inFragment;
}
