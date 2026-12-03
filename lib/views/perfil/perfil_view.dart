import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_info.dart';
import '../../core/theme/app_theme.dart';
import '../../models/usuario_model.dart';
import '../../ui/components/components.dart';
import '../../ui/shell/app_headers.dart';
import '../../view_models/tema_view_model.dart';
import '../../widgets/botao_alternar_tema.dart';
import '../autenticacao/recuperar_senha_view.dart';

/// Perfil do usuário autenticado, o mesmo para todos os perfis.
class PerfilView extends StatelessWidget {
  const PerfilView({required this.usuario, required this.onLogout, super.key});

  /// Linhas mais largas que isto ficam difíceis de ler.
  static const _largura = 760.0;

  final UsuarioModel usuario;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final expanded = context.isExpanded;
    return Scaffold(
      appBar: expanded
          ? const AppTopBar(
              title: 'Meu perfil',
              themeButton: BotaoAlternarTema(),
            )
          : PageHeader(
              title: 'Meu perfil',
              subtitle: 'Suas informações e configurações no sistema.',
              actions: [
                if (!context.isCompact)
                  const BotaoAlternarTema(color: Colors.white),
              ],
            ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(
            expanded ? AppSpacing.pageExpanded : AppSpacing.pageCompact,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _largura),
              child: _conteudo(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _conteudo(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.lg,
    children: [
      _Identificacao(usuario: usuario),
      AppCard(
        title: 'Dados da conta',
        child: Wrap(
          spacing: AppSpacing.xxl,
          runSpacing: AppSpacing.md,
          children: [
            if (_matricula case final matricula?)
              _Dado(rotulo: 'Matrícula', valor: matricula),
            _Dado(
              rotulo: 'Situação',
              valor: usuario.ativo ? 'Ativa' : 'Inativa',
            ),
          ],
        ),
      ),
      AppCard(
        title: 'Conta',
        padding: EdgeInsets.zero,
        child: _Opcao(
          icone: Icons.lock_reset_outlined,
          titulo: 'Alterar senha',
          descricao: 'Atualize a senha de acesso à sua conta.',
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => RecuperarSenhaView(initialEmail: usuario.email),
            ),
          ),
        ),
      ),
      // Nas telas maiores o tema é trocado no topo.
      if (context.isCompact)
        const AppCard(title: 'Aparência', child: _EscolhaTema()),
      AppCard(
        title: 'Suporte e recursos',
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            _Opcao(
              icone: Icons.support_agent_outlined,
              titulo: 'Ajuda e suporte',
              descricao: 'Veja orientações para acessar o sistema.',
              onTap: () => _mostrar(
                context,
                titulo: 'Ajuda e suporte',
                mensagem:
                    'Em caso de dúvidas sobre seu acesso, procure a coordenação da clínica.',
              ),
            ),
            const Divider(),
            _Opcao(
              icone: Icons.info_outline,
              titulo: 'Sobre o sistema',
              descricao: 'Informações sobre o aplicativo.',
              onTap: () => _mostrar(
                context,
                titulo: 'Clínica Odonto',
                mensagem: 'Prontuário Digital · $appVersion',
              ),
            ),
          ],
        ),
      ),
      AppLogoutButton.profile(onLogout: onLogout),
      Text(
        'Clínica Odonto · $appVersion',
        textAlign: TextAlign.center,
        style: Theme.of(
          context,
        ).textTheme.bodySmall!.copyWith(color: context.brand.textSecondary),
      ),
    ],
  );

  /// Só o aluno precisa ter matrícula; nos outros, aparece se existir.
  String? get _matricula {
    final matricula = usuario.matricula?.trim() ?? '';
    if (matricula.isNotEmpty) return matricula;
    return usuario.perfil == PerfilUsuario.aluno ? 'Não informada' : null;
  }

  void _mostrar(
    BuildContext context, {
    required String titulo,
    required String mensagem,
  }) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titulo),
      content: Text(mensagem),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Entendi'),
        ),
      ],
    ),
  );
}

class _Identificacao extends StatelessWidget {
  const _Identificacao({required this.usuario});

  final UsuarioModel usuario;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final perfil = AppIdChip(nomePerfil(usuario.perfil));
    return AppCard(
      child: Row(
        children: [
          AppAvatar(usuario.nome, size: AppAvatarSize.large),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(usuario.nome, style: text.titleLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  usuario.email,
                  style: text.bodyMedium!.copyWith(
                    color: context.brand.textSecondary,
                  ),
                ),
                if (context.isCompact) ...[
                  const SizedBox(height: AppSpacing.sm),
                  perfil,
                ],
              ],
            ),
          ),
          if (!context.isCompact) ...[
            const SizedBox(width: AppSpacing.lg),
            perfil,
          ],
        ],
      ),
    );
  }
}

class _Dado extends StatelessWidget {
  const _Dado({required this.rotulo, required this.valor});

  final String rotulo, valor;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rotulo,
          style: text.labelMedium!.copyWith(color: context.brand.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(valor, style: text.titleMedium),
      ],
    );
  }
}

class _Opcao extends StatelessWidget {
  const _Opcao({
    required this.icone,
    required this.titulo,
    required this.descricao,
    required this.onTap,
  });

  final IconData icone;
  final String titulo, descricao;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: ListTile(
      leading: AppIconCircle(icone),
      title: Text(titulo),
      subtitle: Text(descricao),
      trailing: Icon(Icons.chevron_right, color: context.brand.textSecondary),
      onTap: onTap,
    ),
  );
}

class _EscolhaTema extends StatelessWidget {
  const _EscolhaTema();

  @override
  Widget build(BuildContext context) {
    final tema = context.watch<TemaViewModel>();
    return SegmentedButton<bool>(
      segments: const [
        ButtonSegment(
          value: false,
          icon: Icon(Icons.light_mode_outlined),
          label: Text('Claro'),
        ),
        ButtonSegment(
          value: true,
          icon: Icon(Icons.dark_mode_outlined),
          label: Text('Escuro'),
        ),
      ],
      selected: {tema.isDark},
      showSelectedIcon: false,
      onSelectionChanged: (_) => tema.toggle(),
    );
  }
}

String nomePerfil(PerfilUsuario perfil) => switch (perfil) {
  PerfilUsuario.aluno => 'Aluno',
  PerfilUsuario.professor => 'Professor',
  PerfilUsuario.recepcao => 'Recepção',
  PerfilUsuario.admin => 'Coordenação',
  PerfilUsuario.desconhecido => 'Não informado',
};
