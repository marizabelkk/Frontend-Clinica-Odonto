part of 'documentos_prontuario.dart';

/// Escolhe o arquivo e descreve o documento antes de enviar.
class _AnexarDocumentoDialog extends StatefulWidget {
  const _AnexarDocumentoDialog({
    required this.arquivos,
    required this.atendimentos,
    this.soFichasEditaveis = false,
    this.atendimentoFixo,
  });

  final ArquivosDispositivo arquivos;
  final List<Map<String, dynamic>> atendimentos;

  /// A lista ficou só com as fichas do aluno que ainda aceitam mudanças.
  final bool soFichasEditaveis;

  /// Aberta dentro da ficha: o anexo é deste atendimento.
  final int? atendimentoFixo;

  @override
  State<_AnexarDocumentoDialog> createState() => _AnexarDocumentoDialogState();
}

class _AnexarDocumentoDialogState extends State<_AnexarDocumentoDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titulo = TextEditingController();
  final _observacao = TextEditingController();
  final _assinadoPor = TextEditingController();
  var _tipo = TipoDocumento.exame;
  ArquivoEscolhido? _arquivo;
  DateTime? _data;
  int? _atendimentoId;
  String? _erroArquivo, _erro;
  bool _escolhendo = false;

  bool get _termo => _tipo == TipoDocumento.termoConsentimento;

  /// O título que o app preencheu; enquanto a pessoa não muda, ele acompanha
  /// o arquivo e o tipo.
  String _tituloAutomatico = '';

  String get _tituloSugerido {
    if (_termo) return TipoDocumento.termoConsentimento.label;
    final nome = _arquivo?.nome ?? '';
    final ponto = nome.lastIndexOf('.');
    return ponto > 0 ? nome.substring(0, ponto) : nome;
  }

  void _sugerirTitulo() {
    final atual = _titulo.text.trim();
    if (atual.isNotEmpty && atual != _tituloAutomatico) return;
    _titulo.text = _tituloAutomatico = _tituloSugerido;
  }

  @override
  void initState() {
    super.initState();
    _sugerirTitulo();
  }

  @override
  void dispose() {
    _titulo.dispose();
    _observacao.dispose();
    _assinadoPor.dispose();
    super.dispose();
  }

  Future<void> _escolher() async {
    setState(() => _escolhendo = true);
    ArquivoEscolhido? arquivo;
    String? erro;
    try {
      arquivo = await widget.arquivos.escolher();
    } catch (_) {
      erro = 'Não foi possível ler o arquivo escolhido.';
    }
    if (!mounted) return;
    setState(() {
      _escolhendo = false;
      if (arquivo == null) {
        _erroArquivo = erro ?? _erroArquivo;
        return;
      }
      _arquivo = arquivo;
      _erroArquivo = problemaDoArquivo(arquivo.nome, arquivo.tamanho);
      _sugerirTitulo();
    });
  }

  Future<void> _escolherData() async {
    final hoje = DateTime.now();
    final data = await showDatePicker(
      context: context,
      initialDate: _data ?? hoje,
      firstDate: DateTime(1900),
      lastDate: hoje,
      helpText: _termo ? 'Data da assinatura' : 'Data do documento',
    );
    if (data != null && mounted) setState(() => _data = data);
  }

  Future<void> _enviar(DocumentosViewModel model) async {
    final arquivo = _arquivo;
    final valido = _formKey.currentState!.validate();
    if (arquivo == null) {
      setState(() => _erroArquivo = 'Escolha o arquivo.');
      return;
    }
    if (!valido || _erroArquivo != null) return;
    setState(() => _erro = null);
    final erro = await model.enviar(
      NovoDocumento(
        nomeArquivo: arquivo.nome,
        bytes: arquivo.bytes,
        tipo: _tipo,
        titulo: _titulo.text.trim(),
        observacao: _observacao.text.trim(),
        dataDocumento: _data,
        atendimentoId: _termo ? null : widget.atendimentoFixo ?? _atendimentoId,
        assinadoPor: _termo ? _assinadoPor.text.trim() : null,
      ),
    );
    if (!mounted) return;
    if (erro == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _erro = erro);
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<DocumentosViewModel>();
    final enviando = model.enviando;
    final secundario = Theme.of(
      context,
    ).textTheme.bodySmall!.copyWith(color: context.brand.textSecondary);
    final arquivo = _arquivo;
    return AlertDialog(
      title: const Text('Anexar documento'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.lg,
              children: [
                OutlinedButton.icon(
                  key: const Key('documento-escolher'),
                  onPressed: enviando || _escolhendo ? null : _escolher,
                  icon: const Icon(Icons.attach_file, size: 20),
                  label: Text(
                    arquivo == null ? 'Escolher arquivo' : 'Trocar arquivo',
                  ),
                ),
                if (arquivo != null)
                  Text('${arquivo.nome} · ${formatarTamanho(arquivo.tamanho)}'),
                if (_erroArquivo != null)
                  Text(
                    _erroArquivo!,
                    style: secundario.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  )
                else
                  Text(
                    'PDF, JPG ou PNG, até '
                    '${formatarTamanho(tamanhoMaximoDocumento)}.',
                    style: secundario,
                  ),
                DropdownButtonFormField<TipoDocumento>(
                  key: const Key('documento-tipo'),
                  initialValue: _tipo,
                  decoration: const InputDecoration(labelText: 'Tipo'),
                  items: [
                    for (final tipo
                        in widget.atendimentoFixo == null
                            ? TipoDocumento.anexaveis
                            : const [
                                TipoDocumento.exame,
                                TipoDocumento.documento,
                              ])
                      DropdownMenuItem(value: tipo, child: Text(tipo.label)),
                  ],
                  onChanged: enviando
                      ? null
                      : (tipo) => setState(() {
                          if (tipo == null) return;
                          _tipo = tipo;
                          _sugerirTitulo();
                        }),
                ),
                AppTextField(
                  key: const Key('documento-titulo'),
                  label: 'Título',
                  hint: 'Ex.: Radiografia panorâmica',
                  controller: _titulo,
                  required: true,
                  maxLength: 150,
                  textCapitalization: TextCapitalization.sentences,
                  validator: (valor) =>
                      (valor ?? '').trim().isEmpty ? 'Informe o título.' : null,
                ),
                if (_termo)
                  AppTextField(
                    key: const Key('documento-assinado-por'),
                    label: 'Quem assinou (opcional)',
                    helper:
                        'O paciente ou o responsável legal (nome e '
                        'parentesco).',
                    controller: _assinadoPor,
                    textCapitalization: TextCapitalization.words,
                  ),
                OutlinedButton.icon(
                  onPressed: enviando ? null : _escolherData,
                  icon: const Icon(Icons.event_outlined, size: 20),
                  label: Text(switch (_data) {
                    final data? =>
                      '${_termo ? 'Assinado em' : 'Data do documento:'} '
                          '${formatarData(data)}',
                    null =>
                      _termo
                          ? 'Informar a data da assinatura (opcional)'
                          : 'Informar a data do documento (opcional)',
                  }),
                ),
                if (widget.atendimentoFixo case final id?)
                  Text(
                    'Fica ligado a este atendimento (Atendimento $id) e '
                    'também aparece no prontuário.',
                    style: secundario,
                  )
                else if (!_termo && widget.atendimentos.isNotEmpty)
                  DropdownButtonFormField<int?>(
                    key: const Key('documento-atendimento'),
                    initialValue: _atendimentoId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Atendimento (opcional)',
                      helperText: widget.soFichasEditaveis
                          ? 'Só aparecem as suas fichas em rascunho ou em '
                                'correção.'
                          : null,
                      helperMaxLines: 2,
                    ),
                    items: [
                      const DropdownMenuItem<int?>(
                        child: Text('Nenhum: só no prontuário'),
                      ),
                      for (final item in widget.atendimentos)
                        if (item['id'] case final int id)
                          DropdownMenuItem<int?>(
                            value: id,
                            child: Text(
                              _descreverAtendimento(item),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                    ],
                    onChanged: enviando
                        ? null
                        : (id) => setState(() => _atendimentoId = id),
                  )
                else if (!_termo && widget.soFichasEditaveis)
                  Text(
                    'Fica só no prontuário. Para ligar a um atendimento, '
                    'anexe pela ficha enquanto ela está em rascunho ou em '
                    'correção.',
                    style: secundario,
                  ),
                AppTextField(
                  label: 'Observação (opcional)',
                  controller: _observacao,
                  minLines: 2,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                ),
                if (model.progresso case final progresso?)
                  LinearProgressIndicator(value: progresso),
                if (_erro != null)
                  AppNotice.error(
                    title: 'Não foi possível anexar',
                    message: _erro,
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: enviando ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: enviando ? null : () => _enviar(model),
          child: Text(
            enviando
                ? 'Enviando… ${((model.progresso ?? 0) * 100).round()}%'
                : 'Enviar',
          ),
        ),
      ],
    );
  }

  static String _descreverAtendimento(Map<String, dynamic> item) {
    final data = parseApiDate(item['iniciado_em']);
    return [
      'Atendimento ${item['id']}',
      if (item['especialidade_nome'] case final String nome) nome,
      if (data != null) formatarData(data),
    ].join(' · ');
  }
}
