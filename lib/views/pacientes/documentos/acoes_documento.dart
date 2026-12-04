part of 'documentos_prontuario.dart';

/// Anexar, abrir, salvar e remover documentos.
class _AcoesDocumento {
  _AcoesDocumento(
    this.context, {
    this.atendimentos = const [],
    this.atendimentoFixo,
  });

  final BuildContext context;

  /// Para escolher a que atendimento ligar o anexo, no prontuário.
  final List<Map<String, dynamic>> atendimentos;

  /// Dentro da ficha: o anexo fica ligado a este atendimento.
  final int? atendimentoFixo;

  ArquivosDispositivo get _arquivos =>
      Provider.of<ArquivosDispositivo?>(context, listen: false) ??
      const ArquivosDispositivo();

  DocumentosViewModel get _model => context.read<DocumentosViewModel>();

  Future<void> anexar() async {
    final model = _model;
    final usuario = context.read<AutenticacaoViewModel>().usuario;
    final permitidos = _atendimentosParaAnexar(usuario, atendimentos);
    final enviou = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ChangeNotifierProvider.value(
        value: model,
        child: _AnexarDocumentoDialog(
          arquivos: _arquivos,
          atendimentos: permitidos,
          soFichasEditaveis: permitidos.length != atendimentos.length,
          atendimentoFixo: atendimentoFixo,
        ),
      ),
    );
    if (enviou == true && context.mounted) {
      showAppSnackBar(context, 'Documento anexado ao prontuário.');
    }
  }

  /// Todos os documentos do paciente, só para consulta (na ficha).
  Future<void> verTodos() {
    final model = _model;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (folha) => ChangeNotifierProvider.value(
        value: model,
        child: Consumer<DocumentosViewModel>(
          builder: (folha, model, _) => SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Text(
                    'Documentos do paciente',
                    style: Theme.of(folha).textTheme.titleLarge,
                  ),
                ),
                _ListaAgrupada(
                  documentos: model.documentos,
                  podeRemover: (_) => false,
                  acoes: _AcoesDocumento(folha),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<Uint8List?> _baixar(DocumentoModel documento) async {
    final (bytes, erro) = await _model.baixar(documento);
    if (erro != null && context.mounted) showAppSnackBar(context, erro);
    return bytes;
  }

  Future<void> abrir(DocumentoModel documento) async {
    if (!documento.imagem) return salvar(documento);
    final bytes = await _baixar(documento);
    if (bytes == null || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogo) => Dialog(
        insetPadding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      documento.titulo,
                      style: Theme.of(dialogo).textTheme.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Salvar no dispositivo',
                    onPressed: () => _salvarBytes(bytes, documento),
                    icon: const Icon(Icons.download_outlined),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.of(dialogo).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Flexible(
              child: InteractiveViewer(
                maxScale: 5,
                child: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                  semanticLabel: documento.titulo,
                  errorBuilder: (_, _, _) => const Padding(
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: Text(
                      'Não foi possível mostrar a imagem. Salve o arquivo '
                      'para abrir em outro aplicativo.',
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> salvar(DocumentoModel documento) async {
    final bytes = await _baixar(documento);
    if (bytes != null) await _salvarBytes(bytes, documento);
  }

  Future<void> _salvarBytes(Uint8List bytes, DocumentoModel documento) async {
    try {
      final salvou = await _arquivos.salvar(bytes, documento.nomeArquivo);
      if (salvou && context.mounted) {
        showAppSnackBar(context, 'Arquivo salvo.');
      }
    } catch (_) {
      if (context.mounted) {
        showAppSnackBar(context, 'Não foi possível salvar o arquivo.');
      }
    }
  }

  Future<void> remover(DocumentoModel documento) async {
    final model = _model;
    final removeu = await showDialog<bool>(
      context: context,
      builder: (_) => _RemoverDocumentoDialog(
        documento: documento,
        onConfirmar: (motivo) => model.remover(documento, motivo: motivo),
      ),
    );
    if (removeu == true && context.mounted) {
      showAppSnackBar(context, 'Documento removido do prontuário.');
    }
  }
}

/// Remover pede um motivo: o arquivo sai da lista, mas fica guardado.
class _RemoverDocumentoDialog extends StatefulWidget {
  const _RemoverDocumentoDialog({
    required this.documento,
    required this.onConfirmar,
  });

  final DocumentoModel documento;
  final Future<String?> Function(String motivo) onConfirmar;

  @override
  State<_RemoverDocumentoDialog> createState() =>
      _RemoverDocumentoDialogState();
}

class _RemoverDocumentoDialogState extends State<_RemoverDocumentoDialog> {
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
      setState(
        () => _erroCampo =
            'Explique o motivo com pelo menos $_motivoMinimo caracteres.',
      );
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
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Remover documento?'),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            Text(
              '${widget.documento.titulo} sai da lista do prontuário. O '
              'arquivo continua guardado no servidor, com o motivo.',
            ),
            AppTextField(
              label: 'Motivo da remoção',
              helper: 'Obrigatório, com pelo menos $_motivoMinimo caracteres.',
              controller: _motivo,
              minLines: 2,
              maxLines: 4,
              forceErrorText: _erroCampo,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() => _erroCampo = null),
            ),
            if (_erro != null)
              AppNotice.error(
                title: 'Não foi possível remover',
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
        style: FilledButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.error,
          foregroundColor: Theme.of(context).colorScheme.onError,
        ),
        onPressed: _enviando ? null : _confirmar,
        child: Text(_enviando ? 'Removendo…' : 'Remover'),
      ),
    ],
  );
}

const _motivoMinimo = 10;
