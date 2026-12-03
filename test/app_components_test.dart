import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/core/theme/app_theme.dart';
import 'package:ondonto_uninassau/ui/components/components.dart';

Widget _app(Widget child, {ThemeData? theme, double textScale = 1}) =>
    MaterialApp(
      theme: theme ?? AppTheme.lightTheme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.pageCompact),
          child: child,
        ),
      ),
    );

Widget _gallery() => Column(
  children: [
    const AppSearchField(floating: true),
    const AppTextField(label: 'Nome', icon: Icons.person, required: true),
    const AppNotice(
      title: 'Acesso restrito',
      message: 'Só pessoas da clínica.',
    ),
    AppErrorState(title: 'Não foi possível carregar', onRetry: () {}),
    AppCardGrid(
      children: [
        const AppKpiCard(icon: Icons.group, value: '1234', label: 'Pacientes'),
        for (final s in FichaStatus.values)
          AppKpiCard.status(status: s, value: '3', label: s.name, onTap: () {}),
        AppQuickAction(
          icon: Icons.search,
          title: 'Cadastrar novo paciente',
          description: 'Uma descrição longa o bastante para quebrar a linha.',
          onTap: () {},
        ),
      ],
    ),
    AppCard(
      title: 'Meus atendimentos',
      onAction: () {},
      child: Column(
        children: [
          for (final s in FichaStatus.values)
            AppListItem(
              title: 'Maria Antonieta de Albuquerque Cavalcanti',
              line1: 'CPF ***.***.***-12',
              line2: 'Nasc. 10/09/2008 · Prontuário 000002',
              status: s,
              action: IconButton(
                onPressed: () {},
                icon: const Icon(Icons.edit),
              ),
              menu: [AppMenuAction('Editar', () {})],
              onTap: () {},
            ),
        ],
      ),
    ),
    AppDataTable<String>(
      search: const AppSearchField(hint: 'Buscar'),
      filters: [
        for (final f in ['Todos', 'Alunos', 'Professores', 'Recepção'])
          ChoiceChip(label: Text(f), selected: false, onSelected: (_) {}),
      ],
      primaryAction: FilledButton(
        onPressed: () {},
        child: const Text('Adicionar usuário'),
      ),
      columns: [
        AppDataColumn(
          label: 'Nome',
          flex: 2,
          cell: (_, item) => AppNameCell(item, subtitle: 'OD2026A'),
        ),
        AppDataColumn(
          label: 'Status',
          cell: (_, _) => const AppStatusChip(FichaStatus.aguardando),
        ),
        AppDataColumn(
          label: 'Ações',
          alignEnd: true,
          cell: (_, _) => AppMoreMenu([AppMenuAction('Editar', () {})]),
        ),
      ],
      items: const ['Ana Souza', 'João'],
      onRowTap: (_) {},
      listItemBuilder: (_, item) => AppListItem(title: item, asCard: true),
    ),
    const DefaultTabController(
      length: 2,
      child: AppTabBar(
        tabs: [
          AppTab('Rascunho'),
          AppTab.status(
            'Aguardando aprovação',
            FichaStatus.aguardando,
            count: 1,
          ),
        ],
      ),
    ),
    DefaultTabController(
      length: 4,
      child: AppTabBar(
        isScrollable: false,
        tabs: [
          for (final label in [
            'Resumo',
            'Avaliação inicial',
            'Atendimentos',
            'Odontogramas',
          ])
            AppTab.icon(
              label,
              icon: Icons.assignment_outlined,
              activeIcon: Icons.assignment,
            ),
        ],
      ),
    ),
    const AppIdChip('Código: 000002', icon: Icons.tag),
    const AppAvatar('Ana Souza', size: AppAvatarSize.small),
    const AppEmptyState(icon: Icons.group, title: 'Nenhum paciente encontrado'),
    const AppListSkeleton(),
    AppLogoutButton.menu(onLogout: () {}),
    AppLogoutButton.rail(onLogout: () {}),
    AppLogoutButton.profile(onLogout: () {}),
  ],
);

void main() {
  for (final width in [360.0, 768.0, 1440.0]) {
    for (final (name, theme) in [
      ('claro', AppTheme.lightTheme),
      ('escuro', AppTheme.darkTheme),
    ]) {
      testWidgets('cabe em $width, $name, texto a 130%', (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(_app(_gallery(), theme: theme, textScale: 1.3));
        expect(tester.takeException(), isNull);
        expect(
          find.text('OD2026A'),
          width >= 1024 ? findsNWidgets(2) : findsNothing,
        );
      });
    }
  }

  testWidgets('busca mede 48 no mobile e 40 no desktop', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    for (final (width, height) in [(360.0, 48.0), (1440.0, 40.0)]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(_app(const AppSearchField()));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(AppSearchField)).height, height);
    }
  });

  testWidgets('Sair só age depois da confirmação', (tester) async {
    var exits = 0;
    await tester.pumpWidget(
      _app(AppLogoutButton.profile(onLogout: () => exits++)),
    );
    Future<void> open() async {
      await tester.tap(find.text('Sair da conta'));
      await tester.pumpAndSettle();
      expect(find.text('Sair da conta?'), findsOneWidget);
    }

    await open();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(exits, 0);

    await open();
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    expect(exits, 1);
  });

  testWidgets('campo mostra asterisco e erro com ícone', (tester) async {
    final key = GlobalKey<FormState>();
    await tester.pumpWidget(
      _app(
        Form(
          key: key,
          child: AppTextField(
            label: 'Nome',
            required: true,
            validator: (_) => 'Informe o nome',
          ),
        ),
      ),
    );
    expect(find.text('Nome *', findRichText: true), findsOneWidget);
    key.currentState!.validate();
    await tester.pumpAndSettle();
    expect(find.text('Informe o nome'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });

  test('iniciais do avatar', () {
    expect(AppAvatar.initialsOf('Ana Maria Souza'), 'AS');
    expect(AppAvatar.initialsOf('joão'), 'J');
    expect(AppAvatar.initialsOf('  '), '?');
  });
}
