import 'package:flutter/material.dart';

/// Opções de sexo/gênero do cadastro do paciente.
const opcoesSexo = ['Feminino', 'Masculino', 'Outro'];

/// A opção correspondente, sem diferenciar maiúsculas (ex.: "feminino").
/// Null quando o valor não é uma das opções.
String? sexoPadronizado(String? valor) {
  final texto = valor?.trim().toLowerCase() ?? '';
  for (final opcao in opcoesSexo) {
    if (opcao.toLowerCase() == texto) return opcao;
  }
  return null;
}

/// Sexo/gênero escolhido numa lista. Um valor antigo, digitado à mão antes
/// da lista existir, continua aparecendo até alguém escolher uma opção.
class CampoSexo extends StatelessWidget {
  const CampoSexo({
    required this.value,
    required this.onChanged,
    this.required = false,
    this.validator,
    super.key,
  });

  final String? value;
  final ValueChanged<String?> onChanged;
  final bool required;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final atual = value?.trim() ?? '';
    final antigo = atual.isNotEmpty && !opcoesSexo.contains(atual);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            text: 'Sexo/gênero',
            children: [
              if (required)
                TextSpan(
                  text: ' *',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
            ],
          ),
          style: theme.textTheme.labelMedium,
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: atual.isEmpty ? null : atual,
          isExpanded: true,
          hint: const Text('Selecione'),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.wc, size: 20),
            helperText: antigo
                ? 'Valor do cadastro antigo. Escolha uma das opções.'
                : null,
            helperMaxLines: 2,
          ),
          items: [
            for (final opcao in opcoesSexo)
              DropdownMenuItem(value: opcao, child: Text(opcao)),
            if (antigo)
              DropdownMenuItem(
                value: atual,
                child: Text(atual, overflow: TextOverflow.ellipsis),
              ),
          ],
          validator: validator,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
