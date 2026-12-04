part of '../odontograma_view.dart';

class _RegistroDialog extends StatefulWidget {
  const _RegistroDialog({
    required this.tooth,
    required this.condicoes,
    required this.onSalvar,
    this.registro,
  });

  final int tooth;
  final List<CondicaoOdontologicaModel> condicoes;
  final OdontogramaRegistroModel? registro;

  /// Devolve a mensagem de erro, ou null se salvou.
  final Future<String?> Function(OdontogramaRegistroInput input) onSalvar;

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
  late final TextEditingController _observacao = TextEditingController(
    text: widget.registro?.observacao ?? '',
  );
  late int? _condicaoId = widget.registro?.condicaoId;
  late FaceDente? _face = widget.registro?.face;
  bool _salvando = false;
  String? _erro;

  /// Só as ativas, e a que já estava escolhida.
  Iterable<CondicaoOdontologicaModel> get _condicaoOptions =>
      widget.condicoes.where(
        (condicao) =>
            condicao.ativo || condicao.id == widget.registro?.condicaoId,
      );

  bool get _mudou =>
      _condicaoId != widget.registro?.condicaoId ||
      _face != widget.registro?.face ||
      _observacao.text.trim() != (widget.registro?.observacao ?? '').trim();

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
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_salvando || !_formKey.currentState!.validate()) return;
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
      final sair = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Sair sem salvar?'),
          content: const Text('O que não foi salvo será perdido.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Continuar editando'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Sair sem salvar'),
            ),
          ],
        ),
      );
      if (sair != true) return;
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
        widget.registro == null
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
                AppTextField(
                  label: 'Observação (opcional)',
                  controller: _observacao,
                  minLines: 3,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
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
