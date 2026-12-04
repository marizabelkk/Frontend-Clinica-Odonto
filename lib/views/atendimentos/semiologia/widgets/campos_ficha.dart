import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../ui/components/components.dart';
import '../../../../view_models/atendimento_view_model.dart';
import '../campos_semiologia.dart';

class CampoTexto extends StatelessWidget {
  const CampoTexto(
    this.controller,
    this.label, {
    required this.editavel,
    this.hint,
    this.linhas = 3,
    this.maxLength,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final bool editavel;
  final String? hint;
  final int linhas;
  final int? maxLength;

  @override
  Widget build(BuildContext context) => editavel
      ? AppTextField(
          label: label,
          hint: hint,
          controller: controller,
          minLines: 3,
          maxLines: linhas,
          maxLength: maxLength,
          textCapitalization: TextCapitalization.sentences,
        )
      : CampoLeitura(label, controller.text);
}

class CampoVital extends StatelessWidget {
  const CampoVital(
    this.controller,
    this.label, {
    required this.decimal,
    required this.editavel,
    required this.onEditar,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final bool decimal, editavel;
  final VoidCallback onEditar;

  @override
  Widget build(BuildContext context) => editavel
      ? AppTextField(
          label: label,
          controller: controller,
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          onChanged: (_) => onEditar(),
          validator: (valor) =>
              CamposSemiologia.validarVital(valor, decimal: decimal),
        )
      : CampoLeitura(label, controller.text);
}

/// Campos curtos: duas colunas quando há espaço.
class CamposEmColunas extends StatelessWidget {
  const CamposEmColunas(this.campos, {super.key});

  final List<Widget> campos;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final colunas = box.maxWidth >= 600 ? 2 : 1;
      return Column(
        spacing: AppSpacing.lg,
        children: [
          for (var i = 0; i < campos.length; i += colunas)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.lg,
              children: [
                for (final campo in campos.skip(i).take(colunas))
                  Expanded(child: campo),
              ],
            ),
        ],
      );
    },
  );
}

/// Especialidades ativas (mantém a já escolhida na ficha).
class CampoEspecialidade extends StatelessWidget {
  const CampoEspecialidade({
    required this.escolhida,
    required this.editavel,
    required this.onChanged,
    super.key,
  });

  final int? escolhida;
  final bool editavel;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) => Consumer<AtendimentoViewModel>(
    builder: (context, model, _) {
      const label = 'Especialidade de destino';
      final escolhida = this.escolhida;
      if (!editavel) {
        return CampoLeitura(
          label,
          escolhida == null ? '' : model.nomeEspecialidade(escolhida),
        );
      }
      final opcoes = model.especialidades
          .where((item) => item.ativo || item.id == escolhida)
          .toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 6),
          DropdownButtonFormField<int?>(
            key: ValueKey('especialidade-${opcoes.length}'),
            initialValue: escolhida,
            isExpanded: true,
            decoration: InputDecoration(
              helperText: model.specialtyErrorMessage,
            ),
            items: [
              const DropdownMenuItem<int?>(child: Text('Não informada')),
              for (final item in opcoes)
                DropdownMenuItem<int?>(value: item.id, child: Text(item.nome)),
              if (escolhida != null &&
                  opcoes.every((item) => item.id != escolhida))
                DropdownMenuItem<int?>(
                  value: escolhida,
                  child: Text(model.nomeEspecialidade(escolhida)),
                ),
            ],
            onChanged: onChanged,
          ),
        ],
      );
    },
  );
}

/// Campo no modo leitura.
class CampoLeitura extends StatelessWidget {
  const CampoLeitura(this.rotulo, this.valor, {super.key});

  final String rotulo, valor;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vazio = valor.trim().isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Text(
          rotulo,
          style: text.labelMedium!.copyWith(color: context.brand.textSecondary),
        ),
        SelectableText(
          vazio ? 'Não informado' : valor.trim(),
          style: vazio
              ? text.bodyLarge!.copyWith(color: context.brand.textSecondary)
              : text.bodyLarge,
        ),
      ],
    );
  }
}
