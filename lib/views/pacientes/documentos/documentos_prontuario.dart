import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/api_date.dart';
import '../../../models/documento_model.dart';
import '../../../models/usuario_model.dart';
import '../../../services/arquivos/arquivos_dispositivo.dart';
import '../../../services/repositories/documento_repository.dart';
import '../../../ui/components/components.dart';
import '../../../view_models/autenticacao_view_model.dart';
import '../../../view_models/documentos_view_model.dart';

part 'anexar_documento_dialog.dart';
part 'acoes_documento.dart';

/// Status em que a ficha ainda aceita mudanças do aluno.
const _fichaEditavel = {'RASCUNHO', 'CORRECAO_SOLICITADA'};

/// Quem pode remover [documento]: a Coordenação e a RT, qualquer um; quem
/// enviou, o próprio, desde que não seja de uma ficha já enviada.
/// [fichaEditavel]: null quando o documento não é de um atendimento.
bool _podeRemover(
  UsuarioModel? usuario,
  DocumentoModel documento, {
  required bool? fichaEditavel,
}) {
  final perfil = usuario?.perfil;
  if (perfil == null || !perfil.anexaDocumentos) return false;
  if (perfil.removeDocumentosDeOutros) return true;
  return documento.enviadoPorId == usuario!.id && fichaEditavel != false;
}

/// Se a ficha do atendimento do documento ainda aceita mudanças; null quando
/// o documento não é de um atendimento.
bool? _fichaEditavelDe(
  DocumentoModel documento,
  List<Map<String, dynamic>> atendimentos,
) {
  final id = documento.atendimentoId;
  if (id == null) return null;
  for (final item in atendimentos) {
    if (item['id'] == id) return _fichaEditavel.contains(item['status']);
  }
  // Atendimento que a pessoa não vê: na dúvida, não remove.
  return false;
}

/// Os atendimentos a que [usuario] pode ligar um anexo. O aluno só liga às
/// próprias fichas ainda editáveis (a API responde 409 nas outras); os outros
/// perfis, a qualquer uma.
List<Map<String, dynamic>> _atendimentosParaAnexar(
  UsuarioModel? usuario,
  List<Map<String, dynamic>> atendimentos,
) {
  if (usuario?.perfil != PerfilUsuario.aluno) return atendimentos;
  return [
    for (final item in atendimentos)
      if (_fichaEditavel.contains(item['status']) &&
          _responsavelAtual(item) == usuario!.id)
        item,
  ];
}

/// Quem está com a ficha agora: quem recebeu a correção (seção 4.3 do guia),
/// se vier, ou o autor do atendimento.
int? _responsavelAtual(Map<String, dynamic> atendimento) =>
    switch (atendimento) {
      {'responsavel_correcao_id': final int id} => id,
      {'responsavel_correcao': {'id': final int id}} => id,
      {'aluno_id': final int id} => id,
      _ => null,
    };

TextStyle _secundario(BuildContext context) => Theme.of(
  context,
).textTheme.bodyMedium!.copyWith(color: context.brand.textSecondary);

/// Atalho no Resumo do prontuário: os mais recentes e "Anexar documento".
class ResumoDocumentos extends StatelessWidget {
  const ResumoDocumentos({
    required this.prontuarioId,
    required this.onVerTodos,
    this.atendimentos = const [],
    super.key,
  });

  final int prontuarioId;
  final VoidCallback onVerTodos;
  final List<Map<String, dynamic>> atendimentos;

  static const _quantos = 3;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<DocumentosViewModel>();
    final usuario = context.watch<AutenticacaoViewModel>().usuario;
    final anexa = usuario?.perfil.anexaDocumentos ?? false;
    final acoes = _AcoesDocumento(context, atendimentos: atendimentos);
    final secundario = _secundario(context);
    final pronto = model.mostra(prontuarioId) && !model.indisponivel;
    final total = pronto ? model.documentos.length : 0;
    Widget margem(Widget filho) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: filho,
    );

    final List<Widget> conteudo;
    if (!model.mostra(prontuarioId)) {
      conteudo = [
        if (model.erro != null && !model.isLoading) ...[
          margem(Text(model.erro!, style: secundario)),
          margem(
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => model.load(prontuarioId),
                child: const Text('Tentar novamente'),
              ),
            ),
          ),
        ] else
          margem(const LinearProgressIndicator()),
      ];
    } else if (model.indisponivel) {
      conteudo = [
        margem(
          Text(
            'O servidor ainda não guarda documentos e exames do prontuário.',
            style: secundario,
          ),
        ),
      ];
    } else {
      conteudo = [
        if (total == 0)
          margem(Text('Nenhum documento anexado.', style: secundario))
        else
          for (final documento in model.documentos.take(_quantos))
            _LinhaDocumento(
              documento: documento,
              podeRemover: _podeRemover(
                usuario,
                documento,
                fichaEditavel: _fichaEditavelDe(documento, atendimentos),
              ),
              acoes: acoes,
              resumida: true,
            ),
        if (anexa)
          margem(
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                key: const Key('resumo-anexar'),
                onPressed: model.enviando ? null : () => acoes.anexar(),
                icon: const Icon(Icons.upload_file, size: 20),
                label: const Text('Anexar documento'),
              ),
            ),
          ),
      ];
    }
    return AppCard(
      title: 'Documentos e exames',
      actionLabel: total > _quantos ? 'Ver todos ($total)' : 'Ver todos',
      onAction: total > 0 ? onVerTodos : null,
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: conteudo,
        ),
      ),
    );
  }
}

/// Aba "Documentos" do prontuário: todos os exames e documentos do paciente.
class DocumentosDoProntuario extends StatelessWidget {
  const DocumentosDoProntuario({
    required this.prontuarioId,
    this.atendimentos = const [],
    super.key,
  });

  final int prontuarioId;

  /// Para ligar o exame a um atendimento e saber se a ficha dele já saiu
  /// das mãos do aluno.
  final List<Map<String, dynamic>> atendimentos;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<DocumentosViewModel>();
    final usuario = context.watch<AutenticacaoViewModel>().usuario;
    final anexa = usuario?.perfil.anexaDocumentos ?? false;
    final acoes = _AcoesDocumento(context, atendimentos: atendimentos);

    final Widget corpo;
    if (!model.mostra(prontuarioId)) {
      corpo = model.erro != null && !model.isLoading
          ? AppErrorState(
              title: 'Não foi possível carregar os documentos',
              message: model.erro,
              onRetry: () => model.load(prontuarioId),
            )
          : const AppListSkeleton(itemCount: 3);
    } else if (model.indisponivel) {
      corpo = const AppEmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Ainda não disponível',
        message:
            'O servidor ainda não guarda documentos e exames do prontuário. '
            'Por enquanto, mantenha-os na pasta física do paciente.',
      );
    } else if (model.documentos.isEmpty) {
      corpo = AppEmptyState(
        icon: Icons.folder_open_outlined,
        title: 'Nenhum documento anexado',
        message: anexa
            ? 'Anexe exames e documentos do paciente. Os anexados dentro de '
                  'uma ficha também aparecem aqui.'
            : null,
      );
    } else {
      corpo = _ListaAgrupada(
        documentos: model.documentos,
        podeRemover: (d) => _podeRemover(
          usuario,
          d,
          fichaEditavel: _fichaEditavelDe(d, atendimentos),
        ),
        acoes: acoes,
      );
    }

    return AppCard(
      title: 'Documentos e exames',
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(
              AppSpacing.lg,
            ).copyWith(top: AppSpacing.md),
            child: Text(
              'PDF, JPG ou PNG, até '
              '${formatarTamanho(tamanhoMaximoDocumento)} por arquivo.',
              style: _secundario(context),
            ),
          ),
          if (anexa && !model.indisponivel && model.mostra(prontuarioId))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  key: const Key('documento-anexar'),
                  onPressed: model.enviando ? null : () => acoes.anexar(),
                  icon: const Icon(Icons.upload_file, size: 20),
                  label: const Text('Anexar documento'),
                ),
              ),
            ),
          corpo,
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}

/// Seção "Documentos e exames" da ficha: o que foi anexado neste
/// atendimento. [modeloProprio]: na revisão do professor, que pode abrir por
/// cima de outro prontuário, os dados não se misturam com os da sessão.
class DocumentosDaFicha extends StatefulWidget {
  const DocumentosDaFicha({
    required this.prontuarioId,
    required this.atendimentoId,
    required this.editavel,
    this.modeloProprio = false,
    super.key,
  });

  final int prontuarioId, atendimentoId;

  /// O aluno ainda preenche a ficha: pode anexar e remover os seus.
  final bool editavel;
  final bool modeloProprio;

  @override
  State<DocumentosDaFicha> createState() => _DocumentosDaFichaState();
}

class _DocumentosDaFichaState extends State<DocumentosDaFicha> {
  @override
  void initState() {
    super.initState();
    if (widget.modeloProprio) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final model = context.read<DocumentosViewModel>();
      if (!model.mostra(widget.prontuarioId)) {
        model.load(widget.prontuarioId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final conteudo = _ConteudoDaFicha(widget);
    if (!widget.modeloProprio) return conteudo;
    return ChangeNotifierProvider(
      key: ValueKey((widget.prontuarioId, widget.atendimentoId)),
      create: (context) => DocumentosViewModel(
        repository: context.read<DocumentosViewModel>().repository,
      )..load(widget.prontuarioId),
      child: conteudo,
    );
  }
}

class _ConteudoDaFicha extends StatelessWidget {
  const _ConteudoDaFicha(this.dados);

  final DocumentosDaFicha dados;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<DocumentosViewModel>();
    final usuario = context.watch<AutenticacaoViewModel>().usuario;
    final acoes = _AcoesDocumento(
      context,
      atendimentoFixo: dados.atendimentoId,
    );
    final secundario = _secundario(context);
    if (!model.mostra(dados.prontuarioId)) {
      // Seção opcional: o erro fica discreto, sem competir com o da ficha.
      return model.erro != null && !model.isLoading
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(model.erro!, style: secundario),
                TextButton.icon(
                  onPressed: () => model.load(dados.prontuarioId),
                  icon: const Icon(Icons.refresh, size: 20),
                  label: const Text('Carregar os documentos de novo'),
                ),
              ],
            )
          : const LinearProgressIndicator();
    }
    if (model.indisponivel) {
      return Text(
        'O servidor ainda não guarda documentos e exames. A ficha funciona '
        'normalmente sem eles.',
        style: secundario,
      );
    }
    final daFicha = model.doAtendimento(dados.atendimentoId);
    final outros = model.documentos.length - daFicha.length;
    final anexa = dados.editavel && (usuario?.perfil.anexaDocumentos ?? false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Text(
          anexa
              ? 'Anexe exames e documentos deste atendimento (PDF, JPG ou '
                    'PNG, até ${formatarTamanho(tamanhoMaximoDocumento)}). '
                    'O arquivo é enviado na hora e também aparece no '
                    'prontuário do paciente.'
              : 'Exames e documentos anexados neste atendimento.',
          style: secundario,
        ),
        if (daFicha.isEmpty)
          Text('Nenhum documento anexado nesta ficha.', style: secundario)
        else
          Card.outlined(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (i, documento) in daFicha.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  _LinhaDocumento(
                    documento: documento,
                    podeRemover: _podeRemover(
                      usuario,
                      documento,
                      fichaEditavel: dados.editavel,
                    ),
                    acoes: acoes,
                    resumida: true,
                  ),
                ],
              ],
            ),
          ),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (anexa)
              FilledButton.tonalIcon(
                key: const Key('ficha-anexar'),
                onPressed: model.enviando ? null : () => acoes.anexar(),
                icon: const Icon(Icons.upload_file, size: 20),
                label: const Text('Anexar documento'),
              ),
            if (outros > 0)
              TextButton(
                onPressed: () => acoes.verTodos(),
                child: Text(
                  'Ver todos do paciente (${model.documentos.length})',
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Documentos separados por tipo.
class _ListaAgrupada extends StatelessWidget {
  const _ListaAgrupada({
    required this.documentos,
    required this.podeRemover,
    required this.acoes,
  });

  final List<DocumentoModel> documentos;
  final bool Function(DocumentoModel) podeRemover;
  final _AcoesDocumento acoes;

  static String _tituloGrupo(TipoDocumento tipo) => switch (tipo) {
    TipoDocumento.termoConsentimento => 'Termos de consentimento',
    TipoDocumento.exame => 'Exames',
    TipoDocumento.documento => 'Documentos',
    TipoDocumento.desconhecido => 'Outros',
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final tipo in [
        TipoDocumento.exame,
        TipoDocumento.documento,
        TipoDocumento.termoConsentimento,
        TipoDocumento.desconhecido,
      ])
        if (documentos.where((d) => d.tipo == tipo).toList() case final itens
            when itens.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xs,
            ),
            child: Text(
              _tituloGrupo(tipo),
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          for (final documento in itens)
            _LinhaDocumento(
              documento: documento,
              podeRemover: podeRemover(documento),
              acoes: acoes,
            ),
        ],
    ],
  );
}

IconData _iconeDo(TipoDocumento tipo) => switch (tipo) {
  TipoDocumento.termoConsentimento => Icons.verified_outlined,
  TipoDocumento.exame => Icons.biotech_outlined,
  TipoDocumento.documento => Icons.description_outlined,
  TipoDocumento.desconhecido => Icons.insert_drive_file_outlined,
};

class _LinhaDocumento extends StatelessWidget {
  const _LinhaDocumento({
    required this.documento,
    required this.podeRemover,
    required this.acoes,
    this.resumida = false,
  });

  final DocumentoModel documento;
  final bool podeRemover;
  final _AcoesDocumento acoes;

  /// No Resumo e na ficha: sem o nome do arquivo, o tamanho e a observação.
  final bool resumida;

  @override
  Widget build(BuildContext context) {
    final d = documento;
    final linha2 = [
      if (autorEData(d.enviadoPor, d.enviadoEm) case final quem
          when quem.isNotEmpty)
        'Enviado: $quem',
      if (!resumida) ?d.observacao,
    ].join('\n');
    return AppListItem(
      icon: _iconeDo(d.tipo),
      title: d.titulo,
      line1: [
        d.tipo.label,
        if (d.dataDocumento case final data?)
          '${d.tipo == TipoDocumento.termoConsentimento ? 'assinado em' : 'de'} '
              '${formatarData(data)}',
        if (d.assinadoPor case final nome?) 'por $nome',
        if (d.atendimentoId case final id?) 'Atendimento $id',
        if (!resumida) d.nomeArquivo,
        if (d.tamanho case final bytes? when !resumida) formatarTamanho(bytes),
      ].join(' · '),
      line2: linha2.isEmpty ? null : linha2,
      onTap: () => acoes.abrir(d),
      menu: [
        AppMenuAction('Salvar no dispositivo', () => acoes.salvar(d)),
        if (podeRemover)
          AppMenuAction('Remover', () => acoes.remover(d), destructive: true),
      ],
    );
  }
}
