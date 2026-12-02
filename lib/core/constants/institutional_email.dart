/// E-mails institucionais do grupo Ser Educacional / UNINASSAU.
///
/// Espelha `INSTITUTIONAL_EMAIL_DOMAINS` do backend (a API é quem decide; aqui
/// só evitamos uma ida ao servidor por um e-mail claramente inválido).
abstract final class InstitutionalEmail {
  static const List<String> domains = [
    'sempreuninassau.com.br',
    'uninassau.edu.br',
    'uninassau.com.br',
    'sereducacional.com',
  ];

  static const String example = 'matricula@sempreuninassau.com.br';

  /// Aceita os domínios acima e seus subdomínios (ex.: `aluno.sempreuninassau.com.br`).
  static bool isValid(String email) {
    final text = email.trim().toLowerCase();
    final at = text.lastIndexOf('@');
    if (at <= 0 || at == text.length - 1) return false;
    final domain = text.substring(at + 1);
    return domains.any((d) => domain == d || domain.endsWith('.$d'));
  }

  /// Validador de `TextFormField` para campos de e-mail institucional.
  static String? validator(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Informe seu e-mail institucional.';
    if (!text.contains('@') || !text.contains('.')) {
      return 'Informe um e-mail válido.';
    }
    if (!isValid(text)) return 'Use seu e-mail institucional (ex.: $example).';
    return null;
  }
}
