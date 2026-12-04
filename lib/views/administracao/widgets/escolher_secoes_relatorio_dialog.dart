import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../services/relatorio/relatorio_clinica_pdf.dart';

/// Pergunta o que vai no PDF. Null quando a pessoa desiste.
Future<Set<SecaoRelatorio>?> escolherSecoesRelatorio(
  BuildContext context, {
  required String periodo,
}) => showDialog<Set<SecaoRelatorio>>(
  context: context,
  builder: (_) => EscolherSecoesRelatorioDialog(periodo: periodo),
);

class EscolherSecoesRelatorioDialog extends StatefulWidget {
  const EscolherSecoesRelatorioDialog({required this.periodo, super.key});

  final String periodo;

  @override
  State<EscolherSecoesRelatorioDialog> createState() =>
      _EscolherSecoesRelatorioDialogState();
}

class _EscolherSecoesRelatorioDialogState
    extends State<EscolherSecoesRelatorioDialog> {
  final _secoes = {...SecaoRelatorio.values};

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AlertDialog(
      title: const Text('Exportar relatório em PDF'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Período: ${widget.periodo}',
                style: text.bodyMedium!.copyWith(
                  color: context.brand.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('O que incluir', style: text.labelMedium),
              for (final secao in SecaoRelatorio.values)
                CheckboxListTile(
                  value: _secoes.contains(secao),
                  title: Text(secao.label),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (marcada) => setState(
                    () => marcada == true
                        ? _secoes.add(secao)
                        : _secoes.remove(secao),
                  ),
                ),
              if (_secoes.isEmpty)
                Text(
                  'Escolha ao menos uma parte.',
                  style: text.bodyMedium!.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _secoes.isEmpty
              ? null
              : () => Navigator.of(context).pop({..._secoes}),
          icon: const Icon(Icons.picture_as_pdf_outlined, size: 20),
          label: const Text('Gerar PDF'),
        ),
      ],
    );
  }
}
