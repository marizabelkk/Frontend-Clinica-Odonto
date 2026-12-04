import 'api_date.dart';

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
  return data == null ? '—' : formatarData(data);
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

/// RG só com números, nos tamanhos usuais:
/// 7 dígitos `1.234.567`, 8 dígitos `1.234.567-8`, 9 dígitos `12.345.678-9`.
/// Com pontuação, letras ou órgão emissor (`1.234.567 SSP/PB`), ou em outro
/// tamanho, fica como foi cadastrado: registros antigos não mudam.
String formatarRg(String valor) {
  final rg = valor.trim();
  if (!RegExp(r'^\d+$').hasMatch(rg)) return rg;
  return switch (rg.length) {
    7 => '${rg[0]}.${rg.substring(1, 4)}.${rg.substring(4)}',
    8 => '${rg[0]}.${rg.substring(1, 4)}.${rg.substring(4, 7)}-${rg[7]}',
    9 =>
      '${rg.substring(0, 2)}.${rg.substring(2, 5)}.${rg.substring(5, 8)}-${rg[8]}',
    _ => rg,
  };
}

/// `RG 1.234.567`; null quando não há RG.
String? rgDoPaciente(String? rg) =>
    (rg ?? '').trim().isEmpty ? null : 'RG ${formatarRg(rg!)}';
