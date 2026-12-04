import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/api_date.dart';
import '../../../view_models/dashboard_coordenacao_view_model.dart';

const _mesesCurtos = [
  'Janeiro',
  'Fevereiro',
  'Março',
  'Abril',
  'Maio',
  'Junho',
  'Julho',
  'Agosto',
  'Setembro',
  'Outubro',
  'Novembro',
  'Dezembro',
];

/// Pede um período por meses (ex.: janeiro a outubro) ou por datas exatas.
/// Null quando a pessoa desiste.
Future<IntervaloPainel?> escolherPeriodo(
  BuildContext context, {
  IntervaloPainel? atual,
  DateTime? hoje,
}) => showDialog<IntervaloPainel>(
  context: context,
  builder: (_) =>
      EscolherPeriodoDialog(atual: atual, hoje: hoje ?? DateTime.now()),
);

class EscolherPeriodoDialog extends StatefulWidget {
  const EscolherPeriodoDialog({required this.hoje, this.atual, super.key});

  final IntervaloPainel? atual;
  final DateTime hoje;

  @override
  State<EscolherPeriodoDialog> createState() => _EscolherPeriodoDialogState();
}

class _EscolherPeriodoDialogState extends State<EscolherPeriodoDialog> {
  late bool _porMes = widget.atual?.porMes ?? true;

  /// Por mês: o dia não importa.
  late DateTime _deMes = widget.atual?.inicio ?? DateTime(widget.hoje.year);
  late DateTime _ateMes = widget.atual?.fim ?? widget.hoje;

  /// Por datas.
  late DateTime? _deData = widget.atual?.porMes == false
      ? widget.atual!.inicio
      : null;
  late DateTime? _ateData = widget.atual?.porMes == false
      ? widget.atual!.fim
      : null;
  String? _erro;

  DateTime get _hoje =>
      DateTime(widget.hoje.year, widget.hoje.month, widget.hoje.day);

  /// Os últimos 6 anos, e o do período atual se for mais antigo.
  List<int> get _anos {
    final primeiro = [
      widget.hoje.year - 5,
      ?widget.atual?.inicio.year,
    ].reduce((a, b) => a < b ? a : b);
    return [for (var ano = primeiro; ano <= widget.hoje.year; ano++) ano];
  }

  Future<void> _escolherData({required bool inicio}) async {
    final atual = inicio ? _deData : _ateData;
    final escolhida = await showDatePicker(
      context: context,
      initialDate: atual ?? _hoje,
      firstDate: DateTime(_anos.first),
      lastDate: _hoje,
      helpText: inicio ? 'Início do período' : 'Fim do período',
    );
    if (escolhida == null || !mounted) return;
    setState(() {
      _erro = null;
      if (inicio) {
        _deData = escolhida;
      } else {
        _ateData = escolhida;
      }
    });
  }

  void _aplicar() {
    IntervaloPainel? intervalo;
    String? erro;
    if (_porMes) {
      final de = DateTime(_deMes.year, _deMes.month);
      final ate = DateTime(_ateMes.year, _ateMes.month);
      if (ate.isBefore(de)) {
        erro = 'O mês final vem antes do inicial.';
      } else if (de.isAfter(_hoje)) {
        erro = 'O período não pode começar depois de hoje.';
      } else {
        intervalo = IntervaloPainel.meses(de, ate);
      }
    } else {
      final de = _deData, ate = _ateData;
      if (de == null || ate == null) {
        erro = 'Escolha a data inicial e a final.';
      } else if (ate.isBefore(de)) {
        erro = 'A data final vem antes da inicial.';
      } else {
        intervalo = IntervaloPainel(inicio: de, fim: ate);
      }
    }
    if (intervalo == null) {
      setState(() => _erro = erro);
      return;
    }
    Navigator.of(context).pop(intervalo);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AlertDialog(
      title: const Text('Escolher período'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Por mês')),
                  ButtonSegment(value: false, label: Text('Por datas')),
                ],
                selected: {_porMes},
                onSelectionChanged: (escolha) => setState(() {
                  _porMes = escolha.single;
                  _erro = null;
                }),
              ),
              if (_porMes) ...[
                _mes('De', _deMes, (valor) => _deMes = valor),
                _mes('Até', _ateMes, (valor) => _ateMes = valor),
              ] else ...[
                _data('Data inicial', _deData, inicio: true),
                _data('Data final', _ateData, inicio: false),
              ],
              if (_erro != null)
                Text(
                  _erro!,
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
        FilledButton(onPressed: _aplicar, child: const Text('Aplicar')),
      ],
    );
  }

  Widget _mes(String rotulo, DateTime valor, ValueChanged<DateTime> mudar) {
    void trocar(DateTime novo) => setState(() {
      mudar(novo);
      _erro = null;
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(rotulo, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 6),
        Row(
          spacing: AppSpacing.sm,
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                key: ValueKey('$rotulo-mes-${valor.month}'),
                initialValue: valor.month,
                isExpanded: true,
                decoration: InputDecoration(labelText: '$rotulo: mês'),
                items: [
                  for (var mes = 1; mes <= 12; mes++)
                    DropdownMenuItem(
                      value: mes,
                      child: Text(_mesesCurtos[mes - 1]),
                    ),
                ],
                onChanged: (mes) =>
                    mes == null ? null : trocar(DateTime(valor.year, mes)),
              ),
            ),
            SizedBox(
              width: 116,
              child: DropdownButtonFormField<int>(
                key: ValueKey('$rotulo-ano-${valor.year}'),
                initialValue: valor.year,
                isExpanded: true,
                decoration: InputDecoration(labelText: '$rotulo: ano'),
                items: [
                  for (final ano in _anos)
                    DropdownMenuItem(value: ano, child: Text('$ano')),
                ],
                onChanged: (ano) =>
                    ano == null ? null : trocar(DateTime(ano, valor.month)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _data(String rotulo, DateTime? valor, {required bool inicio}) =>
      OutlinedButton.icon(
        onPressed: () => _escolherData(inicio: inicio),
        icon: const Icon(Icons.calendar_month_outlined, size: 20),
        label: Text(
          valor == null
              ? '$rotulo: escolher'
              : '$rotulo: ${formatarData(valor)}',
        ),
      );
}
