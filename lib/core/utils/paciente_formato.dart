/// CPF para listas: só o final aparece (`***.***.***-12`).
String mascararCpf(String? cpf) {
  final digitos = (cpf ?? '').replaceAll(RegExp(r'\D'), '');
  if (digitos.isEmpty) return 'Não informado';
  // Cadastro incompleto: não mostra nenhum número.
  if (digitos.length != 11) return '***.***.***-**';
  return '***.***.***-${digitos.substring(9)}';
}

/// `2008-09-10` vira `10/09/2008`.
String formatarNascimento(String? valor) {
  final data = DateTime.tryParse(valor ?? '');
  if (data == null) return '—';
  String dois(int n) => n.toString().padLeft(2, '0');
  return '${dois(data.day)}/${dois(data.month)}/${data.year}';
}

String formatarProntuario(int? id) => id?.toString().padLeft(6, '0') ?? '—';
