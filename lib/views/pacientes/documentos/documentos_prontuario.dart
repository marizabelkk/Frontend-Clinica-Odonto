import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/api_date.dart';
import '../../../models/documento_model.dart';
import '../../../models/paciente_model.dart';
import '../../../models/usuario_model.dart';
import '../../../services/arquivos/arquivos_dispositivo.dart';
import '../../../services/relatorio/termo_consentimento_pdf.dart';
import '../../../services/repositories/documento_repository.dart';
import '../../../ui/components/components.dart';
import '../../../view_models/autenticacao_view_model.dart';
import '../../../view_models/documentos_view_model.dart';

part 'anexar_documento_dialog.dart';
part 'acoes_documento.dart';

/// Situação do termo de consentimento, no resumo do prontuário.
class CartaoTermoConsentimento extends StatelessWidget {
  const CartaoTermoConsentimento({
    required this.paciente,
    required this.prontuarioId,
    this.atendimentos = const [],
    super.key,
  });

  final PacienteModel paciente;
  final int prontuarioId;
  final List<Map<String, dynamic>> atendimentos;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<DocumentosViewModel>();
    final perfil = context.watch<AutenticacaoViewModel>().usuario?.perfil;
    final anexa = perfil?.anexaDocumentos ?? false;
    final secundario = Theme.of(
      context,
    ).textTheme.bodyMedium!.copyWith(color: context.brand.textSecondary);
    final acoes = _AcoesDocumento(
      context,
      paciente: paciente,
      atendimentos: atendimentos,
    );
    final gerar = OutlinedButton.icon(
      onPressed: acoes.gerarTermo,
      icon: const Icon(Icons.print_outlined, size: 20),
      label: const Text('Gerar termo para assinar'),
    );
    final anexar = anexa && !model.indisponivel
        ? FilledButton.icon(
            onPressed: model.enviando
                ? null
                : () => acoes.anexar(TipoDocumento.termoConsentimento),
            icon: const Icon(Icons.upload_file, size: 20),
            label: const Text('Anexar termo assinado'),
          )
        : null;

    final List<Widget> conteudo;
    if (!model.mostra(prontuarioId)) {
      conteudo = [
        if (model.erro != null && !model.isLoading) ...[
          Text(model.erro!, style: secundario),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => model.load(prontuarioId),
              child: const Text('Tentar novamente'),
            ),
          ),
        ] else
          const LinearProgressIndicator(),
      ];
    } else if (model.indisponivel) {
      conteudo = [
        Text(
          'O servidor ainda não guarda documentos. Gere o termo, colha a '
          'assinatura e guarde a via em papel na pasta do paciente.',
          style: secundario,
        ),
        Align(alignment: Alignment.centerLeft, child: gerar),
      ];
    } else {
      final termo = model.termo!;
      final documento = model.documento(termo.documentoId);
      final quem = [
        if (termo.assinadoEm case final data?)
          'Assinado em ${formatarData(data)}'
        else
          'Assinado',
        if (termo.assinadoPor case final nome?) 'por $nome',
      ].join(' ');
      conteudo = switch (termo.situacao) {
        SituacaoTermo.assinado => [
          Row(
            children: [
              Icon(
                Icons.verified_outlined,
                color: context.status.of(FichaStatus.aprovada).fg,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(quem)),
            ],
          ),
          if (documento != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => acoes.abrir(documento),
                icon: const Icon(Icons.visibility_outlined, size: 20),
                label: const Text('Ver termo assinado'),
              ),
            ),
        ],
        SituacaoTermo.pendente => [
          const AppNotice(
            title: 'Termo de consentimento pendente',
            message:
                'Gere o termo, colha a assinatura do paciente (ou do '
                'responsável legal) e anexe a via assinada.',
          ),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [gerar, ?anexar],
          ),
        ],
        SituacaoTermo.revogado => [
          AppNotice.error(
            title: 'Consentimento revogado',
            message:
                'O paciente retirou o consentimento'
                '${termo.assinadoEm == null ? '' : ' em ${formatarData(termo.assinadoEm!)}'}'
                '. Para novos atendimentos, colha e anexe um termo novo.',
          ),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [gerar, ?anexar],
          ),
        ],
      };
    }
    return AppCard(
      title: 'Termo de consentimento',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: conteudo,
      ),
    );
  }
}

/// Aba "Documentos" do prontuário: exames, documentos e termos anexados.
class DocumentosDoProntuario extends StatelessWidget {
  const DocumentosDoProntuario({
    required this.paciente,
    required this.prontuarioId,
    this.atendimentos = const [],
    super.key,
  });

  final PacienteModel paciente;
  final int prontuarioId;

  /// Para ligar o exame a um atendimento.
  final List<Map<String, dynamic>> atendimentos;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<DocumentosViewModel>();
    final usuario = context.watch<AutenticacaoViewModel>().usuario;
    final perfil = usuario?.perfil;
    final anexa = perfil?.anexaDocumentos ?? false;
    final acoes = _AcoesDocumento(
      context,
      paciente: paciente,
      atendimentos: atendimentos,
    );
    final secundario = Theme.of(
      context,
    ).textTheme.bodyMedium!.copyWith(color: context.brand.textSecondary);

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
      corpo = AppEmptyState(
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
            ? 'Anexe exames, documentos e o termo de consentimento assinado.'
            : null,
      );
    } else {
      final grupos = [
        for (final tipo in [
          ...TipoDocumento.anexaveis,
          TipoDocumento.desconhecido,
        ])
          (
            tipo,
            [
              for (final d in model.documentos)
                if (d.tipo == tipo) d,
            ],
          ),
      ];
      corpo = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (tipo, itens) in grupos)
            if (itens.isNotEmpty) ...[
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
                  podeRemover:
                      anexa &&
                      ((perfil?.removeDocumentosDeOutros ?? false) ||
                          documento.enviadoPorId == usuario?.id),
                  acoes: acoes,
                ),
            ],
        ],
      );
    }

    return AppCard(
      title: 'Documentos e exames',
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Text(
              'PDF, JPG ou PNG, até '
              '${formatarTamanho(tamanhoMaximoDocumento)} por arquivo.',
              style: secundario,
            ),
          ),
          if (anexa && !model.indisponivel && model.mostra(prontuarioId))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  key: const Key('documento-anexar'),
                  onPressed: model.enviando ? null : () => acoes.anexar(null),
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

  static String _tituloGrupo(TipoDocumento tipo) => switch (tipo) {
    TipoDocumento.termoConsentimento => 'Termos de consentimento',
    TipoDocumento.exame => 'Exames',
    TipoDocumento.documento => 'Documentos',
    TipoDocumento.desconhecido => 'Outros',
  };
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
  });

  final DocumentoModel documento;
  final bool podeRemover;
  final _AcoesDocumento acoes;

  @override
  Widget build(BuildContext context) {
    final d = documento;
    return AppListItem(
      icon: _iconeDo(d.tipo),
      title: d.titulo,
      line1: [
        if (d.dataDocumento case final data?)
          '${d.tipo == TipoDocumento.termoConsentimento ? 'Assinado em' : 'De'} '
              '${formatarData(data)}',
        if (d.assinadoPor case final nome?) 'por $nome',
        if (d.atendimentoId case final id?) 'Atendimento $id',
        d.nomeArquivo,
        if (d.tamanho case final bytes?) formatarTamanho(bytes),
      ].join(' · '),
      line2: [
        if (autorEData(d.enviadoPor, d.enviadoEm) case final quem
            when quem.isNotEmpty)
          'Enviado: $quem',
        ?d.observacao,
      ].join('\n'),
      onTap: () => acoes.abrir(d),
      menu: [
        AppMenuAction('Salvar no dispositivo', () => acoes.salvar(d)),
        if (podeRemover)
          AppMenuAction('Remover', () => acoes.remover(d), destructive: true),
      ],
    );
  }
}
