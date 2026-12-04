part of '../odontograma_view.dart';

class _RegistroDialog extends StatefulWidget {
  const _RegistroDialog({
    required this.tooth,
    required this.condicoes,
    required this.onSalvar,
    this.registro,
    this.aprovada,
  });

  final int tooth;
  final List<CondicaoOdontologicaModel> condicoes;
  final OdontogramaRegistroModel? registro;

  /// Condição aprovada de outro atendimento que esta mudança altera. Pede o
  /// motivo, obrigatório.
  final OdontogramaRegistroModel? aprovada;

  /// Devolve a mensagem de erro, ou null se salvou. [motivo] só com
  /// [aprovada].
  final Future<String?> Function(OdontogramaRegistroInput input, String? motivo)
  onSalvar;

  @override
  State<_RegistroDialog> createState() => _RegistroDialogState();
}

class _RegistroDialogState extends State<_RegistroDialog> {
  static const _wholeToothConditionCodes = <String>{
    'EXTRACAO_INDICADA',
    'PROTESE',
    'AUSENTE',
    'NAO_ERUPCIONADO',
    'IMPLANTE',
    'RAIZ_RESIDUAL',
    'COROA',
  };

  final _formKey = GlobalKey<FormState>();

  /// O ponto de partida: a marca editada ou a condição aprovada.
  late final OdontogramaRegistroModel? _base =
      widget.registro ?? widget.aprovada;
  late final TextEditingController _observacao = TextEditingController(
    text: _base?.observacao ?? '',
  );
  final _motivo = TextEditingController();
  late int? _condicaoId = _base?.condicaoId;
  late FaceDente? _face = _base?.face;
  bool _salvando = false;
  String? _erro;

  /// Só as ativas, e a que já estava escolhida.
  Iterable<CondicaoOdontologicaModel> get _condicaoOptions => widget.condicoes
      .where((condicao) => condicao.ativo || condicao.id == _base?.condicaoId);

  bool get _mudou =>
      _condicaoId != _base?.condicaoId ||
      _face != _base?.face ||
      _observacao.text.trim() != (_base?.observacao ?? '').trim() ||
      _motivo.text.trim().isNotEmpty;

  List<FaceDente> get _faceOptions {
    final options = MapaDentes.facesForTooth(widget.tooth);
    if (_face != null && !options.contains(_face)) options.add(_face!);
    return options;
  }

  bool _isWholeToothCondition(int? id) {
    if (id == null) return false;
    return widget.condicoes.any(
      (condition) =>
          condition.id == id &&
          _wholeToothConditionCodes.contains(condition.codigo.toUpperCase()),
    );
  }

  void _onConditionChanged(int? id) {
    setState(() {
      _condicaoId = id;
      if (_isWholeToothCondition(id)) {
        _face = FaceDente.denteInteiro;
      } else if (_face == FaceDente.denteInteiro) {
        _face = MapaDentes.centerFace(widget.tooth);
      }
    });
  }

  @override
  void dispose() {
    _observacao.dispose();
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_salvando || !_formKey.currentState!.validate()) return;
    final aprovada = widget.aprovada;
    if (aprovada != null &&
        _condicaoId == aprovada.condicaoId &&
        _face == aprovada.face &&
        _observacao.text.trim() == (aprovada.observacao ?? '').trim()) {
      setState(() => _erro = 'Nada mudou em relação à condição aprovada.');
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    final erro = await widget.onSalvar(
      OdontogramaRegistroInput(
        numeroDente: widget.tooth,
        face: _face!,
        condicaoId: _condicaoId!,
        observacao: _observacao.text.trim(),
      ),
      widget.aprovada == null ? null : _motivo.text.trim(),
    );
    if (!mounted) return;
    if (erro == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _salvando = false;
      _erro = erro;
    });
  }

  Future<void> _fechar() async {
    if (_salvando) return;
    if (_mudou) {
      final sair = await showAppConfirm(
        context,
        title: 'Sair sem salvar?',
        message: 'O que não foi salvo será perdido.',
        confirmLabel: 'Sair sem salvar',
        cancelLabel: 'Continuar editando',
        destructive: false,
      );
      if (!sair) return;
    }
    if (mounted) Navigator.of(context).pop(false);
  }

  Widget _comRotulo(String rotulo, Widget campo) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(rotulo, style: Theme.of(context).textTheme.labelMedium),
      const SizedBox(height: 6),
      campo,
    ],
  );

  @override
  Widget build(BuildContext context) => PopScope<bool>(
    canPop: false,
    onPopInvokedWithResult: (saiu, _) {
      if (!saiu) _fechar();
    },
    child: AlertDialog(
      title: Text(
        widget.aprovada != null
            ? 'Alterar condição aprovada · dente ${widget.tooth}'
            : widget.registro == null
            ? 'Nova condição · dente ${widget.tooth}'
            : 'Editar condição · dente ${widget.tooth}',
      ),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.lg,
              children: [
                _comRotulo(
                  'Condição odontológica',
                  DropdownButtonFormField<int>(
                    key: const Key('odontograma-condicao'),
                    initialValue: _condicaoId,
                    isExpanded: true,
                    items: [
                      for (final condicao in _condicaoOptions)
                        DropdownMenuItem(
                          value: condicao.id,
                          child: Text(condicao.nome),
                        ),
                    ],
                    onChanged: _onConditionChanged,
                    validator: (value) =>
                        value == null ? 'Selecione a condição.' : null,
                  ),
                ),
                if (_isWholeToothCondition(_condicaoId))
                  const Text(
                    'Essa condição será registrada no dente inteiro. Você pode escolher uma face específica se necessário.',
                  ),
                _comRotulo(
                  'Face do dente',
                  DropdownButtonFormField<FaceDente>(
                    key: ValueKey(('face', _face)),
                    initialValue: _face,
                    isExpanded: true,
                    items: [
                      for (final face in _faceOptions)
                        DropdownMenuItem(value: face, child: Text(face.label)),
                    ],
                    onChanged: (value) => setState(() => _face = value),
                    validator: (value) =>
                        value == null ? 'Selecione a face.' : null,
                  ),
                ),
                if (widget.aprovada case final aprovada?)
                  Text(
                    'Aprovada: ${_descreverEstado(context.read<OdontogramaViewModel>(), aprovada.estado)}. '
                    'A mudança só vale quando o professor aprovar a ficha '
                    'deste atendimento.',
                  ),
                AppTextField(
                  label: 'Observação (opcional)',
                  controller: _observacao,
                  minLines: 3,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                ),
                if (widget.aprovada != null)
                  AppTextField(
                    key: const Key('odontograma-motivo'),
                    label: 'Motivo da alteração',
                    helper:
                        'Obrigatório, com pelo menos $_motivoMinimo caracteres.',
                    controller: _motivo,
                    minLines: 2,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    validator: (valor) =>
                        (valor ?? '').trim().length < _motivoMinimo
                        ? _erroMotivo
                        : null,
                  ),
                if (_erro != null)
                  Semantics(
                    liveRegion: true,
                    child: AppNotice.error(
                      title: 'Não foi possível salvar a condição',
                      message: _erro,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _salvando ? null : _fechar,
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _salvando ? null : _salvar,
          child: Text(_salvando ? 'Salvando…' : 'Salvar'),
        ),
      ],
    ),
  );
}
