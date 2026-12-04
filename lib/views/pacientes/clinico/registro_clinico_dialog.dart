part of 'blocos_clinicos.dart';

class _RegistroClinicoDialog extends StatefulWidget {
  const _RegistroClinicoDialog({
    required this.tipo,
    required this.item,
    required this.outros,
    required this.catalogo,
    required this.onSalvar,
  });

  final TipoClinico tipo;

  /// Null ao adicionar.
  final Map<String, dynamic>? item;

  /// Nomes já cadastrados, em minúsculas.
  final List<String> outros;
  final List<({int id, String nome})> catalogo;

  /// Devolve a mensagem de erro, ou null se salvou.
  final Future<String?> Function(Map<String, Object?> dados) onSalvar;

  @override
  State<_RegistroClinicoDialog> createState() => _RegistroClinicoDialogState();
}

class _RegistroClinicoDialogState extends State<_RegistroClinicoDialog> {
  static const _tiposAlergia = {
    'MEDICAMENTO': 'Medicamento',
    'ANESTESICO': 'Anestésico',
    'ALIMENTO': 'Alimento',
    'MATERIAL': 'Material (ex.: látex)',
    'OUTRA': 'Outra',
  };

  final _formKey = GlobalKey<FormState>();
  late final _nomeCampo = _campo(
    widget.tipo == TipoClinico.alergia ? 'agente' : 'nome',
  );
  late final _dosagem = _campo('dosagem');
  late final _frequencia = _campo('frequencia');
  late final _reacao = _campo('reacao');
  late final _observacao = _campo('observacao');
  late String? _tipoAlergia = widget.item?['tipo'] as String?;
  int? _condicaoId;
  late final Map<String, Object?> _inicio;
  bool _salvando = false;
  String? _erro;

  bool get _novo => widget.item == null;

  TextEditingController _campo(String chave) =>
      TextEditingController(text: widget.item?[chave] as String? ?? '');

  @override
  void initState() {
    super.initState();
    _inicio = _dados();
  }

  @override
  void dispose() {
    for (final c in [_nomeCampo, _dosagem, _frequencia, _reacao, _observacao]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, Object?> _dados() => switch (widget.tipo) {
    TipoClinico.alergia => {
      'tipo': _tipoAlergia,
      'agente': _nomeCampo.text.trim(),
      'reacao': _reacao.text.trim(),
    },
    TipoClinico.medicamento => {
      'nome': _nomeCampo.text.trim(),
      'dosagem': _dosagem.text.trim(),
      'frequencia': _frequencia.text.trim(),
      'observacao': _observacao.text.trim(),
    },
    TipoClinico.condicao => {
      if (_novo) 'condicao_id': _condicaoId,
      'observacao': _observacao.text.trim(),
    },
  };

  Future<void> _salvar() async {
    if (_salvando || !_formKey.currentState!.validate()) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    final erro = await widget.onSalvar(_dados());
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
    if (!mapEquals(_dados(), _inicio)) {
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

  String? _validarNome(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.length < 2) return 'Escreva pelo menos 2 letras.';
    return widget.outros.contains(texto.toLowerCase())
        ? 'Já está cadastrado para este paciente.'
        : null;
  }

  Widget _texto(
    String label,
    TextEditingController controller, {
    int? max,
    bool nome = false,
  }) => AppTextField(
    label: label,
    controller: controller,
    required: nome,
    maxLength: max,
    textCapitalization: TextCapitalization.sentences,
    validator: nome ? _validarNome : null,
  );

  List<Widget> _campos() => switch (widget.tipo) {
    TipoClinico.alergia => [
      _texto('Alergia a', _nomeCampo, max: 150, nome: true),
      _comRotulo(
        'Tipo',
        DropdownButtonFormField<String>(
          key: const Key('clinico-tipo'),
          initialValue: _tipoAlergia,
          isExpanded: true,
          items: [
            for (final tipo in _tiposAlergia.entries)
              DropdownMenuItem(value: tipo.key, child: Text(tipo.value)),
          ],
          onChanged: (valor) => setState(() => _tipoAlergia = valor),
          validator: (valor) => valor == null ? 'Escolha o tipo.' : null,
        ),
      ),
      _texto('Reação (opcional)', _reacao),
    ],
    TipoClinico.medicamento => [
      _texto('Nome do medicamento', _nomeCampo, max: 150, nome: true),
      _texto('Dose (opcional)', _dosagem, max: 100),
      _texto('Com que frequência usa (opcional)', _frequencia, max: 100),
      _texto('Observação (opcional)', _observacao),
    ],
    TipoClinico.condicao => [
      if (_novo)
        _comRotulo(
          'Condição médica',
          DropdownButtonFormField<int>(
            key: const Key('clinico-condicao'),
            initialValue: _condicaoId,
            isExpanded: true,
            items: [
              for (final c in widget.catalogo)
                DropdownMenuItem(value: c.id, child: Text(c.nome)),
            ],
            onChanged: (valor) => setState(() => _condicaoId = valor),
            validator: (valor) => valor == null ? 'Escolha a condição.' : null,
          ),
        )
      else
        Text(_nome(widget.item!)),
      _texto('Observação (opcional)', _observacao),
    ],
  };

  @override
  Widget build(BuildContext context) => PopScope<bool>(
    canPop: false,
    onPopInvokedWithResult: (saiu, _) {
      if (!saiu) _fechar();
    },
    child: AlertDialog(
      title: Text('${_novo ? 'Adicionar' : 'Editar'} ${widget.tipo.singular}'),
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
                ..._campos(),
                if (_erro != null)
                  Semantics(
                    liveRegion: true,
                    child: AppNotice.error(
                      title: 'Não foi possível salvar',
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
