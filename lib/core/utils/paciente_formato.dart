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

/// `10/09/2008 (18 anos)`
String formatarNascimentoComIdade(String? valor) {
  final data = DateTime.tryParse(valor ?? '');
  if (data == null) return 'Nascimento não informado';
  final hoje = DateTime.now();
  final fezAniversario =
      hoje.month > data.month ||
      (hoje.month == data.month && hoje.day >= data.day);
  final idade = hoje.year - data.year - (fezAniversario ? 0 : 1);
  return '${formatarNascimento(valor)} ($idade anos)';
}

String formatarTelefone(String valor) {
  final n = valor.replaceAll(RegExp(r'\D'), '');
  if (n.length != 10 && n.length != 11) return valor;
  final meio = n.length - 4;
  return '(${n.substring(0, 2)}) ${n.substring(2, meio)}-${n.substring(meio)}';
}

String formatarRg(String valor) {
  final n = valor.replaceAll(RegExp(r'\D'), '');
  if (n.length != 8 && n.length != 9) return valor;
  final a = n.length - 7;
  return '${n.substring(0, a)}.${n.substring(a, a + 3)}.${n.substring(a + 3, a + 6)}-${n.substring(a + 6)}';
}
