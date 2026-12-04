part of '../odontograma_view.dart';

/// Ex.: "Dente 11, vestibular: Cárie (observação: lesão rasa)".
String _descreverEstado(OdontogramaViewModel model, EstadoMarca e) {
  final observacao = e.observacao == null
      ? ''
      : ' (observação: ${e.observacao})';
  return 'Dente ${e.numeroDente}, ${e.face.label.toLowerCase()}: '
      '${model.condicaoNome(e.condicaoId)}$observacao';
}

/// Só o que mudou. Ex.: "Cárie → Restauração; face vestibular → mesial".
String _descreverMudanca(
  OdontogramaViewModel model,
  EstadoMarca antes,
  EstadoMarca depois,
) {
  final partes = [
    if (antes.numeroDente != depois.numeroDente)
      'dente ${antes.numeroDente} → ${depois.numeroDente}',
    if (antes.condicaoId != depois.condicaoId)
      '${model.condicaoNome(antes.condicaoId)} → '
          '${model.condicaoNome(depois.condicaoId)}',
    if (antes.face != depois.face)
      'face ${antes.face.label.toLowerCase()} → '
          '${depois.face.label.toLowerCase()}',
    if (antes.observacao != depois.observacao)
      switch ((antes.observacao, depois.observacao)) {
        (null, final nova?) => 'observação incluída: “$nova”',
        (final velha?, null) => 'observação retirada (era “$velha”)',
        (final velha, final nova) => 'observação “$velha” → “$nova”',
      },
  ];
  if (partes.isEmpty) return 'sem mudança nos dados';
  final texto = partes.join('; ');
  return texto[0].toUpperCase() + texto.substring(1);
}

String _descreverEvento(OdontogramaViewModel model, EventoOdontogramaModel e) =>
    switch ((e.acao, e.antes, e.depois)) {
      (AcaoOdontograma.editada, final antes?, final depois?) =>
        'Editada: ${_descreverMudanca(model, antes, depois)}',
      (AcaoOdontograma.excluida, final antes?, _) =>
        'Apagada: ${_descreverEstado(model, antes)}',
      (_, _, final depois?) =>
        '${e.acao.label}: ${_descreverEstado(model, depois)}',
      (_, final antes?, _) =>
        '${e.acao.label}: ${_descreverEstado(model, antes)}',
      _ => e.acao.label,
    };

/// Uma linha do histórico: o que mudou, quem e quando.
class _EventoLinha extends StatelessWidget {
  const _EventoLinha({required this.evento, required this.model});

  final EventoOdontogramaModel evento;
  final OdontogramaViewModel model;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final rodape = [
      'Atendimento ${evento.atendimentoId}',
      if (autorEData(evento.autor, evento.em) case final quem
          when quem.isNotEmpty)
        quem,
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Text(
          _descreverEvento(model, evento),
          style: evento.acao == AcaoOdontograma.excluida
              ? text.bodyMedium!.copyWith(
                  decoration: TextDecoration.lineThrough,
                )
              : text.bodyMedium,
        ),
        Text(
          rodape,
          style: text.bodySmall!.copyWith(color: context.brand.textSecondary),
        ),
      ],
    );
  }
}

/// Todas as versões de uma marca.
Future<void> _mostrarVersoes(
  BuildContext context,
  OdontogramaViewModel model,
  OdontogramaRegistroModel registro,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) {
    final eventos = model.eventosDe(registro.id).reversed.toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Versões da marca · dente ${registro.numeroDente}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          for (final (i, evento) in eventos.indexed) ...[
            if (i > 0) const Divider(height: AppSpacing.xl),
            _EventoLinha(evento: evento, model: model),
          ],
        ],
      ),
    );
  },
);

/// Pede o motivo para remover uma condição aprovada. Null se desistiu.
class _MotivoDialog extends StatefulWidget {
  const _MotivoDialog({required this.aprovada, required this.onConfirmar});

  final OdontogramaRegistroModel aprovada;

  /// Devolve a mensagem de erro, ou null se deu certo.
  final Future<String?> Function(String motivo) onConfirmar;

  @override
  State<_MotivoDialog> createState() => _MotivoDialogState();
}

class _MotivoDialogState extends State<_MotivoDialog> {
  final _motivo = TextEditingController();
  String? _erroCampo, _erro;
  bool _enviando = false;

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    final motivo = _motivo.text.trim();
    if (motivo.length < _motivoMinimo) {
      setState(() => _erroCampo = _erroMotivo);
      return;
    }
    setState(() {
      _enviando = true;
      _erroCampo = _erro = null;
    });
    final erro = await widget.onConfirmar(motivo);
    if (!mounted) return;
    if (erro == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _enviando = false;
        _erro = erro;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.read<OdontogramaViewModel>();
    return AlertDialog(
      title: Text(
        'Remover condição aprovada · dente '
        '${widget.aprovada.numeroDente}',
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              Text(_descreverEstado(model, widget.aprovada.estado)),
              const Text(
                'A condição continua no mapa até o professor aprovar a '
                'ficha deste atendimento. O histórico guarda as duas.',
              ),
              AppTextField(
                label: 'Motivo da remoção',
                helper:
                    'Obrigatório, com pelo menos $_motivoMinimo caracteres.',
                controller: _motivo,
                minLines: 2,
                maxLines: 4,
                forceErrorText: _erroCampo,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() => _erroCampo = null),
              ),
              if (_erro != null)
                AppNotice.error(
                  title: 'Não foi possível remover a condição',
                  message: _erro,
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _enviando ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _enviando ? null : _confirmar,
          child: Text(_enviando ? 'Enviando…' : 'Pedir remoção'),
        ),
      ],
    );
  }
}

/// Mudar uma condição aprovada precisa de um motivo que se entenda depois.
const _motivoMinimo = 10;
const _erroMotivo =
    'Explique o motivo com pelo menos $_motivoMinimo caracteres.';
