# Design System — Clínica Odonto (Prontuário Digital)

> Clínica-escola de Odontologia UNINASSAU · Perfis: Aluno, Professor, Recepção, Coordenação
> Versão 1.0 · 03/12/2026 · Stack: Flutter (Material 3)

Este documento é a **fonte única de verdade** para o visual do sistema. Toda tela nova ou refatorada deve seguir estas regras. Em caso de conflito entre uma tela existente e este documento, **o documento vence**.

---

## 0. Instruções para o Codex

1. **Não definir cor, raio, tamanho de fonte ou espaçamento direto na tela.** Use sempre `Theme.of(context)`, as `ThemeExtension`s (`AppBrandColors`, `AppStatusColors`) e as constantes `AppSpacing` / `AppRadius` da seção 3.
2. **Ordem de aplicação:**
   1. Atualizar `app_theme.dart` (seção 3).
   2. Criar os componentes compartilhados (seção 6) em `lib/ui/components/`.
   3. Criar o `AppShell` responsivo (seção 4) e migrar a navegação de todos os perfis para ele.
   4. Migrar as telas, uma por vez, usando o checklist da seção 11.
3. **Não alterar regras de negócio, rotas ou permissões.** Esta refatoração é apenas visual e estrutural.
4. Ao encontrar um caso não coberto, escolher o componente mais próximo deste documento em vez de criar um estilo novo.

---

## 1. Princípios

1. **Um sistema, quatro perfis.** Perfis mudam o conteúdo e os itens de navegação, nunca o estilo.
2. **Azul é a marca, amarelo é o "você está aqui".** O amarelo é raro e sempre tem função.
3. **Status sempre igual.** Uma ficha "Aguardando aprovação" tem o mesmo nome, cor e ícone para Aluno e Professor.
4. **Mobile e desktop são o mesmo produto.** Muda o esqueleto (navegação e largura), não os componentes.
5. **Dados clínicos são neutros.** Cor em dado clínico só quando há alerta real (ex.: alergia cadastrada).

---

## 2. Tokens

### 2.1 Cores de marca e neutros

| Token | Claro | Escuro | Origem | Uso permitido |
|---|---|---|---|---|
| `navy` | `#082B5C` | `#082B5C` | `AppTheme.navy` | Header, bloco de marca do menu lateral, painel do login, botão primário (claro) |
| `primary` | `#082B5C` | `#8DBBFF` | `colorScheme.primary` | Botão primário, ícone ativo, foco |
| `royal` | `#073E87` | `#8DBBFF` | `AppTheme.royalBlue` | Links, badges de contagem, borda de foco |
| `navyLight` | `#E8EEF8` | `#1A2D4A` | novo | Fundo tonal: item ativo do menu, círculo de ícone, botão tonal, componente Aviso |
| `gold` | `#FFC900` | `#FFC900` | `AppTheme.gold` | **Somente** as 3 situações da regra 2.2 |
| `bg` | `#F5F7FA` | `#071426` | novo / `darkBackground` | Fundo de página |
| `surface` | `#FFFFFF` | `#101E32` | `surface` / `darkSurface` | Cards, menus, menu lateral, modais |
| `border` | `#DCE3ED` | `#34445C` | `border` | Borda de card, campo, divisor |
| `text` | `#102B53` | `#F4F7FC` | `lightText` / `darkText` | Texto principal |
| `textSecondary` | `#5B6B80` | `#A9B6C8` | novo | Texto secundário, legenda, placeholder |
| `onNavy` | `#FFFFFF` | `#FFFFFF` | — | Texto e ícones sobre `navy` |
| `onNavySecondary` | `#FFFFFF` a 72% | `#FFFFFF` a 72% | — | Subtítulo sobre `navy` |
| `danger` | `#D92332` | `#FF6B73` | borda de erro atual | Erro, ação destrutiva, **Sair** |
| `dangerBg` | `#FDECEE` | `#3A1418` | novo | Fundo de mensagem de erro |

### 2.2 Regras do amarelo (`gold`)

**Permitido apenas em:**
1. **Indicador de item ativo:** barra de **3px** em:
   - abas (`TabBar`), embaixo;
   - bottom nav, em cima do item;
   - menu lateral e barra lateral, à esquerda do item.
2. **Acento de marca sobre `navy`:**
   - traço sob o título do login (32×3px);
   - palavra destacada no hero do login desktop.
3. **Borda esquerda de 3px do componente `AppNotice`** (seção 6.6).

**Proibido:**
- Texto amarelo sobre fundo claro (contraste insuficiente).
- Fundo de ícone, chip, badge ou botão.
- Formas decorativas: linhas curvas, pílulas, triângulos, ondas. (O login pode ter círculos, aros e pontos, mas em branco: ver 5.4.)
- Amarelo com transparência sobre azul (gera o tom verde-oliva).
- Cor de ação (`TextButton` e `OutlinedButton`), inclusive no modo escuro.
- Status. O status "Aguardando aprovação" usa âmbar (2.3), que é outra cor.

### 2.3 Status das fichas (mapeamento único)

| Chave (`FichaStatus`) | Rótulo | Ícone (Material) | Texto claro / fundo claro | Texto escuro / fundo escuro |
|---|---|---|---|---|
| `rascunho` | Rascunho | `edit_outlined` | `#4A5A70` / `#EEF1F5` | `#A9B6C8` / `#1F2D42` |
| `aguardando` | Aguardando aprovação | `schedule` | `#8A5300` / `#FFF4D6` | `#FFC94D` / `#3A2E0A` |
| `correcao` | Correção solicitada | `undo` | `#B23A0B` / `#FFEDE3` | `#FF9A62` / `#3A1F12` |
| `aprovada` | Aprovada | `check_circle_outline` | `#19763A` / `#E3F4E8` | `#6FD08C` / `#12301D` |
| `recusada` (se existir) | Recusada | `error_outline` | `#C91F2E` / `#FDECEE` | `#FF6B73` / `#3A1418` |

Regras:
- **Os mesmos rótulos valem para todos os perfis.** "Pendências" vira "Aguardando aprovação". "Devolvidas" vira "Correção solicitada".
- Na navegação do Professor, o agrupamento se chama **"Revisões"**.
- **Badges de contagem** nas abas de status usam a cor de texto do status como fundo e branco como texto. Exemplo: o "1" na aba "Aguardando aprovação" tem fundo `#8A5300`.
- **Nunca usar a cor de status fora do contexto de status.** O verde não aparece em título de "Medicamentos", por exemplo.

### 2.3.1 Condições do odontograma (`AppConditionColors`)

Só no odontograma, sempre junto do nome da condição. Cor fora da lista: calculada pelo id.

| Código | Claro | Escuro |
|---|---|---|
| `HIGIDO` | `#607D8B` | `#607D8B` |
| `CARIE` | `#D32F2F` | `#D32F2F` |
| `RESTAURACAO` | `#1565C0` | `#42A5F5` |
| `AUSENTE` | `#455A64` | `#90A4AE` |
| `EXTRACAO_INDICADA` | `#F57C00` | `#F57C00` |
| `COROA` | `#7B1FA2` | `#BA68C8` |
| `IMPLANTE` | `#00897B` | `#00897B` |
| `ENDODONTIA` | `#3949AB` | `#7986CB` |
| `FRATURA` | `#C2185B` | `#F06292` |
| `SELANTE` | `#2E7D32` | `#2E7D32` |
| `RAIZ_RESIDUAL` | `#6D4C41` | `#A1887F` |
| `NAO_ERUPCIONADO` | `#00838F` | `#00838F` |
| `PROTESE` | `#F9A825` | `#F9A825` |
| `MANCHA_BRANCA` | `#AFB42B` | `#AFB42B` |

### 2.4 Alerta clínico

| Situação | Estilo |
|---|---|
| Campo clínico sem dados | `textSecondary`, texto "Nenhuma informação cadastrada" |
| Campo clínico com dados | `text` normal |
| **Alergia cadastrada** | Ícone `warning_amber` em `danger` ao lado do título "Alergias" e borda de 1px em `danger` no bloco |

Os títulos do Resumo Clínico (Condições médicas, Alergias, Medicamentos em uso) usam `text`, com ícone neutro.

### 2.5 Tipografia

Fonte: **Roboto** (padrão Material). Escala completa (preencher todos os slots do `TextTheme`):

| Slot `TextTheme` | Tamanho / altura de linha | Peso | Uso |
|---|---|---|---|
| `displaySmall` | 28 / 36 | 700 | Saudação do header de destaque; nome "Clínica Odonto" no header do login mobile; hero do login desktop; número do `AppKpiCard` |
| `headlineSmall` | 22 / 28 | 600 | Título de página (header compacto, barra superior desktop); título do formulário de login ("Bem-vindo(a) de volta!") |
| `titleLarge` | 18 / 24 | 600 | Título de seção ("Acesso rápido", "Meus atendimentos") |
| `titleMedium` | 16 / 22 | 600 | Título de card, nome em item de lista |
| `bodyLarge` | 16 / 24 | 400 | Texto de campo, parágrafo longo |
| `bodyMedium` | 14 / 20 | 400 | Texto padrão, descrição de card |
| `bodySmall` | 12 / 16 | 400 | Legenda, metadados (CPF, data) |
| `labelLarge` | 14 / 20 | 600 | Botões |
| `labelMedium` | 12 / 16 | 500 | Chips, abas, rótulos de campo |
| `labelSmall` | 12 / 16 | 500 | Bottom nav, badges |

**Mínimo absoluto: 12px.** Nada abaixo disso, em nenhuma largura de tela.

### 2.6 Espaçamento (`AppSpacing`)

Grade de 4: `xs 4` · `sm 8` · `md 12` · `lg 16` · `xl 24` · `xxl 32` · `xxxl 48`.

| Contexto | Mobile | Desktop |
|---|---|---|
| Margem lateral da página | 16 | 32 |
| Espaço entre cards | 12 | 16 |
| Espaço entre seções | 24 | 32 |
| Padding interno de card | 16 | 20 |
| Largura máxima do conteúdo | — | 1280 (centralizado) |

### 2.7 Raios (`AppRadius`)

| Token | Valor | Uso |
|---|---|---|
| `sm` | 8 | Badges retangulares, barra lateral do item ativo (só os cantos do lado direito) |
| `md` | 12 | Botões, campos (antes 14), item de menu |
| `lg` | 16 | Cards |
| `xl` | 20 | Diálogos |
| `sheet` | 24 | Topo de bottom sheet |
| `pill` | 999 | Chips, avatar, badge de contagem |

**O header é sempre retangular (raio 0).** A única exceção é a curva do login mobile (seção 5.4).

### 2.8 Elevação

- **Cards:** sem sombra, borda de 1px `border`.
- **Sombra** apenas em elementos flutuantes:
  - busca sobreposta ao header;
  - menus;
  - diálogos e bottom sheets (elevação 8 no claro, 0 no escuro).
- O menu lateral **não tem sombra**: tem borda direita de 1px `border`.

### 2.9 Larguras de tela

| Nome | Largura | Navegação |
|---|---|---|
| `compact` | < 600 | Bottom nav |
| `medium` | 600–1023 | Barra lateral só com ícones (`NavigationRail`, 72px) |
| `expanded` | ≥ 1024 | Menu lateral completo, 256px, recolhível para 72px |

### 2.10 Ícones

- Material Symbols **outlined** em tudo. Ativo na navegação: a versão *filled* do mesmo ícone.
- Tamanhos: 24 na navegação e no header, 20 dentro de botões e campos, 22 dentro de círculo de ícone.
- Ícones fixos:

| Ação | Ícone |
|---|---|
| Início | `home` |
| Pacientes | `group` |
| Atendimentos e fichas | `assignment` |
| Revisões | `fact_check` |
| Usuários | `manage_accounts` |
| Perfil | `person` |
| Sair | `logout` |
| Tema | `dark_mode` / `light_mode` |
| Voltar | `arrow_back` |
| Buscar | `search` |
| Editar | `edit` |
| Abrir | `chevron_right` |

### 2.11 Marca

- **Logo oficial:** emblema "Odontologia UNINASSAU", que já é circular e tem borda própria. Preenche todo o espaço: **proibido** círculo, borda, fundo ou padding por fora.
  - 72px no login e no header de destaque mobile.
  - 36px no menu lateral desktop.
  - **Proibido** usar ícones genéricos (escudo, grupo de pessoas, admin) no lugar do logo.
- **Nome:** "Clínica Odonto". **Subtítulo único:** "Prontuário Digital".
- **Grifo (marca d'água):** apenas no header de destaque (5.1) e no painel do login.
  - Opacidade 6%.
  - Posição: canto superior direito, cortado pela borda.

---

## 3. Implementação no tema (Flutter)

### 3.1 Mudanças em `app_theme.dart`

| Item | Hoje | Passa a ser |
|---|---|---|
| `ColorScheme.secondary` | `gold` | Remover o override; o amarelo vai para `AppBrandColors.gold` |
| `ColorScheme.error` | Gerado pela semente | `danger` |
| `scaffoldBackgroundColor` | `transparent` | `bg` |
| `actionColor` no escuro | `gold` | `primary` |
| Raio do campo | 14 | 12 |
| Altura dos botões | 44 e 48 | 48 em todos; `VisualDensity.compact` em `expanded` (40) |
| `appBarTheme` | Superfície clara a 94% | `navy` com texto e ícones brancos, `centerTitle: false` |
| `textTheme` | 3 estilos | Escala completa (2.5) |
| Temas ausentes | — | Criar `cardTheme`, `chipTheme`, `navigationBarTheme`, `navigationRailTheme`, `tabBarTheme`, `listTileTheme`, `switchTheme`, `badgeTheme`, `dividerTheme`, `snackBarTheme` |

### 3.2 Constantes

```dart
abstract final class AppSpacing {
  static const double xs = 4, sm = 8, md = 12, lg = 16, xl = 24, xxl = 32, xxxl = 48;
  static const double pageCompact = 16, pageExpanded = 32;
  static const double maxContentWidth = 1280;
}

abstract final class AppRadius {
  static const double sm = 8, md = 12, lg = 16, xl = 20, sheet = 24, pill = 999;
}

abstract final class AppBreakpoints {
  static const double medium = 600, expanded = 1024;
}
```

### 3.3 `ThemeExtension`s

```dart
@immutable
class AppBrandColors extends ThemeExtension<AppBrandColors> {
  const AppBrandColors({
    required this.navy, required this.royal, required this.navyLight,
    required this.gold, required this.bg, required this.textSecondary,
    required this.danger, required this.dangerBg,
  });

  final Color navy, royal, navyLight, gold, bg, textSecondary, danger, dangerBg;

  static const light = AppBrandColors(
    navy: Color(0xFF082B5C), royal: Color(0xFF073E87), navyLight: Color(0xFFE8EEF8),
    gold: Color(0xFFFFC900), bg: Color(0xFFF5F7FA), textSecondary: Color(0xFF5B6B80),
    danger: Color(0xFFD92332), dangerBg: Color(0xFFFDECEE),
  );

  static const dark = AppBrandColors(
    navy: Color(0xFF082B5C), royal: Color(0xFF8DBBFF), navyLight: Color(0xFF1A2D4A),
    gold: Color(0xFFFFC900), bg: Color(0xFF071426), textSecondary: Color(0xFFA9B6C8),
    danger: Color(0xFFFF6B73), dangerBg: Color(0xFF3A1418),
  );

  @override
  AppBrandColors copyWith({
    Color? navy, Color? royal, Color? navyLight, Color? gold,
    Color? bg, Color? textSecondary, Color? danger, Color? dangerBg,
  }) {
    return AppBrandColors(
      navy: navy ?? this.navy,
      royal: royal ?? this.royal,
      navyLight: navyLight ?? this.navyLight,
      gold: gold ?? this.gold,
      bg: bg ?? this.bg,
      textSecondary: textSecondary ?? this.textSecondary,
      danger: danger ?? this.danger,
      dangerBg: dangerBg ?? this.dangerBg,
    );
  }

  @override
  AppBrandColors lerp(ThemeExtension<AppBrandColors>? other, double t) {
    if (other is! AppBrandColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppBrandColors(
      navy: l(navy, other.navy), royal: l(royal, other.royal),
      navyLight: l(navyLight, other.navyLight), gold: l(gold, other.gold),
      bg: l(bg, other.bg), textSecondary: l(textSecondary, other.textSecondary),
      danger: l(danger, other.danger), dangerBg: l(dangerBg, other.dangerBg),
    );
  }
}

enum FichaStatus { rascunho, aguardando, correcao, aprovada, recusada }

@immutable
class StatusStyle {
  const StatusStyle(this.label, this.icon, this.fg, this.bg);
  final String label;
  final IconData icon;
  final Color fg, bg;
}

@immutable
class AppStatusColors extends ThemeExtension<AppStatusColors> {
  const AppStatusColors(this.styles);
  final Map<FichaStatus, StatusStyle> styles;

  StatusStyle of(FichaStatus s) => styles[s]!;

  static const light = AppStatusColors({
    FichaStatus.rascunho: StatusStyle('Rascunho', Icons.edit_outlined, Color(0xFF4A5A70), Color(0xFFEEF1F5)),
    FichaStatus.aguardando: StatusStyle('Aguardando aprovação', Icons.schedule, Color(0xFF8A5300), Color(0xFFFFF4D6)),
    FichaStatus.correcao: StatusStyle('Correção solicitada', Icons.undo, Color(0xFFB23A0B), Color(0xFFFFEDE3)),
    FichaStatus.aprovada: StatusStyle('Aprovada', Icons.check_circle_outline, Color(0xFF19763A), Color(0xFFE3F4E8)),
    FichaStatus.recusada: StatusStyle('Recusada', Icons.error_outline, Color(0xFFC91F2E), Color(0xFFFDECEE)),
  });

  static const dark = AppStatusColors({
    FichaStatus.rascunho: StatusStyle('Rascunho', Icons.edit_outlined, Color(0xFFA9B6C8), Color(0xFF1F2D42)),
    FichaStatus.aguardando: StatusStyle('Aguardando aprovação', Icons.schedule, Color(0xFFFFC94D), Color(0xFF3A2E0A)),
    FichaStatus.correcao: StatusStyle('Correção solicitada', Icons.undo, Color(0xFFFF9A62), Color(0xFF3A1F12)),
    FichaStatus.aprovada: StatusStyle('Aprovada', Icons.check_circle_outline, Color(0xFF6FD08C), Color(0xFF12301D)),
    FichaStatus.recusada: StatusStyle('Recusada', Icons.error_outline, Color(0xFFFF6B73), Color(0xFF3A1418)),
  });

  @override
  AppStatusColors copyWith({Map<FichaStatus, StatusStyle>? styles}) =>
      AppStatusColors(styles ?? this.styles);

  @override
  AppStatusColors lerp(ThemeExtension<AppStatusColors>? other, double t) =>
      t < 0.5 ? this : (other as AppStatusColors? ?? this);
}

extension AppThemeX on BuildContext {
  AppBrandColors get brand => Theme.of(this).extension<AppBrandColors>()!;
  AppStatusColors get status => Theme.of(this).extension<AppStatusColors>()!;
}
```

Registrar em `_buildTheme`: `extensions: [isDark ? AppBrandColors.dark : AppBrandColors.light, isDark ? AppStatusColors.dark : AppStatusColors.light]`.

### 3.4 Temas de componente (valores)

| Tema | Configuração |
|---|---|
| `cardTheme` | `color: surface`, `elevation: 0`, `margin: EdgeInsets.zero`, `shape`: raio 16 + borda 1px `border` |
| `filledButtonTheme` | `minimumSize: Size(64, 48)`, raio 12, `labelLarge`, `backgroundColor: primary` |
| `outlinedButtonTheme` | igual, `foregroundColor: primary`, borda 1px `primary` |
| `textButtonTheme` | `foregroundColor: royal`, raio 12 |
| `inputDecorationTheme` | raio 12, preenchido `surface`, borda `border`, foco 1.5px `primary`, erro `danger`, `floatingLabelBehavior: never` (rótulo fica acima do campo, ver 6.2) |
| `navigationBarTheme` | `backgroundColor: surface`, `indicatorColor: transparent` (indicador amarelo é desenhado pelo `AppBottomNav`), rótulo `labelSmall`, ativo `primary`, inativo `textSecondary`, altura 64 |
| `navigationRailTheme` | `backgroundColor: surface`, `indicatorColor: navyLight`, ícone ativo `primary` |
| `tabBarTheme` | `indicatorColor: gold`, `indicatorSize: tab`, espessura 3, `labelColor: primary`, `unselectedLabelColor: textSecondary`, `labelStyle: labelMedium` (peso 600), `dividerColor: border` |
| `chipTheme` | raio `pill`, `labelMedium`, fundo `surface`, borda `border`, selecionado `navyLight` com check |
| `listTileTheme` | `minVerticalPadding: 12`, `titleTextStyle: titleMedium`, `subtitleTextStyle: bodySmall` com `textSecondary` |
| `switchTheme` | trilho ativo `primary`, polegar branco |
| `badgeTheme` | fundo `royal`, texto branco, `labelSmall` |
| `dividerTheme` | `color: border`, espessura 1, `space: 1` |
| `dialogTheme` | raio 20 (mantém o atual) |
| `bottomSheetTheme` | raio de topo 24 (mantém o atual) |
| `snackBarTheme` | `behavior: floating`, fundo `navy`, texto branco, raio 12 |

---

## 4. App Shell e navegação

### 4.1 Componente `AppShell`

Um único widget envolve todas as telas autenticadas de todos os perfis. Ele recebe:

```dart
AppShell(
  profile: UserProfile.professor,          // aluno | professor | recepcao | coordenacao
  destinations: navFor(profile),           // seção 4.3
  currentIndex: i,
  child: page,
)
```

E monta, conforme a largura:

| Largura | Estrutura |
|---|---|
| `compact` | `Scaffold` + header da página (5.1 ou 5.2) + `AppBottomNav` |
| `medium` | `NavigationRail` (72px, logo de 36px no topo, "Sair" no rodapé) + header compacto (5.2) |
| `expanded` | `AppSidebar` (4.2) + `AppTopBar` (5.3) + conteúdo com margem de 32 e largura máxima de 1280, **centralizado** |

**Proibido:**
- `Drawer` (menu sanduíche) em qualquer perfil;
- bottom nav em `expanded`;
- conteúdo alinhado à esquerda com espaço vazio só à direita.

### 4.2 `AppSidebar` (desktop): opção B aprovada

```
┌──────────────────────┐
│ ▓▓ BLOCO DE MARCA ▓▓ │  fundo navy, altura 88
│ (logo 36) Clínica    │  logo + "Clínica Odonto" (titleMedium, branco)
│           Odonto     │  + "Prontuário Digital" (bodySmall, onNavySecondary)
├──────────────────────┤
│▌ Início          ●   │  item ativo: fundo navyLight, texto/ícone navy (filled),
│  Revisões     (1)    │  barra gold 3px à esquerda
│  Pacientes           │  inativos: texto e ícone em `text`
│  Perfil              │
│                      │  fundo surface (branco), borda direita 1px border
├──────────────────────┤
│ (PT) Professor Teste │  avatar 32 + nome (labelLarge) + perfil (bodySmall)
│      Professor       │
│ ⇥ Sair               │  botão AppLogoutButton (6.9), cor danger
└──────────────────────┘
```

- **Largura:** 256 aberta e 72 recolhida (só ícones, com tooltip). O botão de recolher (`chevron_left`) fica no fim do bloco de marca.
- **Item de menu:**
  - altura 44, margem horizontal 8, raio 12 só do lado direito;
  - ícone 24, texto `bodyMedium`, peso 500 quando ativo;
  - espaço de 4 entre itens.
- **Badge de contagem** à direita do item: `AppCountBadge` (6.8).
- **Modo escuro:**
  - bloco de marca continua `navy`;
  - corpo `surface` escuro (`#101E32`);
  - ativo com fundo `#1A2D4A` e texto `#8DBBFF`.

### 4.3 Destinos por perfil

A mesma lista vale para bottom nav, rail e menu lateral.

| Perfil | Destinos (ordem fixa) |
|---|---|
| **Aluno** | Início · Pacientes · Atendimentos · Perfil |
| **Professor** | Início · Revisões (badge = aguardando) · Pacientes · Perfil |
| **Recepção** | Início · Pacientes · Perfil |
| **Coordenação** | Início · Painel · Perfil |

Regras:
- **"Sair" nunca é um destino.** Fica no rodapé do menu lateral ou do rail e na tela Perfil.
- **No Professor:**
  - "Pendências", "Aprovadas", "Devolvidas" e "Atendimentos" viram a tela **Revisões**, com abas: Aguardando aprovação / Correção solicitada / Aprovadas.
  - "Prontuários" se junta a **Pacientes**.
- **Ações principais não são destinos.** "Cadastrar paciente" e "Adicionar" (usuário) são botões primários dentro da tela.

### 4.4 `AppBottomNav` (mobile)

- Fundo `surface`, borda superior de 1px `border`, altura 64 + área segura.
- **Item ativo:** ícone filled em `primary`, rótulo `labelSmall` com peso 600 em `primary`, e barra `gold` de 3px × 32px **no topo** do item (raio 0).
- **Item inativo:** ícone outlined e rótulo em `textSecondary`.
- Badge de contagem sobre o ícone, quando houver.

### 4.5 Voltar e hierarquia

- **Telas raiz** (os destinos da navegação): **sem** botão voltar.
- **Telas internas:** apenas ícone `arrow_back` à esquerda, com o título alinhado à esquerda logo após.
  - Proibido "< Voltar" em texto.
  - Proibido título centralizado.
- **No desktop:** telas internas mostram breadcrumb na `AppTopBar` (ex.: `Pacientes / Anny Luiza`), além da seta.

### 4.6 Tema claro/escuro

- **Mobile:** só em Perfil › Aparência (`SegmentedButton`: Claro / Escuro).
- **Desktop e tablet:** também como ícone na `AppTopBar`.
- **Removido de:** headers mobile, telas internas e o antigo menu sanduíche.
- **Exceção:** o login mantém o ícone no canto superior direito.

---

## 5. Headers

### 5.1 `HeroHeader` (só telas iniciais no mobile)

- Fundo `navy`, **retangular**, padding 16 (topo = área segura + 16).
- Grifo a 6% no canto superior direito.
- **Esquerda:**
  - saudação "Olá, {primeiro nome}!" (`displaySmall`, branco);
  - linha de perfil (`bodyMedium`, `onNavySecondary`). Exemplos: "Aluno(a) de Odontologia · Matrícula OD2026A", "Professor(a) · Clínica-escola", "Recepção · Gestão de pacientes", "Coordenação · Clínica-escola de Odontologia".
- **Direita:** logo de 72px.
- **Busca sobreposta (opcional, Aluno e Recepção):** `AppSearchField` sobreposto em 24px à base do header, com sombra leve.
- **Card sobreposto (Coordenação):** o card "Resumo da clínica" fica sobreposto em 24px à base.
- **Proibido:** curvas, ondas, linhas amarelas, triângulos, emoji.

### 5.2 `PageHeader` (telas internas no mobile e no tablet)

- `AppBar` padrão do tema: fundo `navy`, altura 64, retangular.
- `arrow_back` + título `headlineSmall` (branco) + até 2 ações à direita (ícones brancos; o resto vai para o menu `more_vert`).
- Subtítulo opcional embaixo (`bodyMedium`, `onNavySecondary`), por exemplo "Encontre um paciente por nome, CPF ou código."
- **Sem** grifo, **sem** detalhe amarelo.
- **Card sobreposto (opcional, ex.: cartão do paciente):** o header ganha 32px extras de fundo e o card sobe 32px sobre ele.

### 5.3 `AppTopBar` (desktop)

- Altura 64, fundo `bg` (não é azul), borda inferior de 1px `border`.
- **Esquerda:**
  - tela raiz: título `headlineSmall`, ou a saudação nas telas iniciais;
  - tela interna: breadcrumb com `arrow_back`.
- **Direita:**
  - `AppSearchField` compacto (largura 360) quando o perfil tem acesso a pacientes;
  - botão de tema.
- **Sem emoji na saudação.**
- No desktop, a marca fica **só** no menu lateral. Não existe header azul de largura total.

### 5.4 Login, senha e ativação (telas de marca, únicas com curva e decoração)

> **Exceção só das telas de acesso** (`MolduraLogin`): Entrar, Recuperar senha, Nova senha, Ativar conta e Perfil não reconhecido. Decoração, tamanhos de fonte, raios e medidas desta seção não valem para nenhuma outra tela. "Alterar senha", aberta pelo Perfil, usa o cabeçalho normal do app. As cores continuam vindo do tema.

**Decoração (branco com 4% a 10% de opacidade, sobre `navy`):**
- disco e aros no canto superior direito;
- disco na borda esquerda;
- grade de pontos.

**Mobile e tablet:**
- Header `navy` com base curva (raio elíptico de 44).
- Logo de 84, "Clínica Odonto" (30/700), "Prontuário Digital" (15), traço `gold` de 40×3.
- Campos e botão com altura 52; título do formulário 26/700.
- Rodapé: "Versão x.y.z".

**Desktop (`expanded`):**
- **Painel esquerdo** `navy` (46% da largura) com:
  - logo de 60 + nome (24/700);
  - hero em 3 linhas "Ensino que / transforma / **sorrisos**" (até 60/700), com "sorrisos" em `gold`;
  - texto de apoio (18);
  - 4 benefícios: quadrado de 44, raio 12, branco a 10%, ícone `gold`, texto branco (16/500);
  - traço `gold` de 48×3 e frase de rodapé.
- **Lado direito:** fundo `bg`, card de 520 (raio 20, borda, padding 48), título 32/700, campos e botão com altura 54.
- Rodapé: ícone `school`, "Clínica Odontológica Universitária", "Ensino, saúde e sociedade · Versão x.y.z".
- Em janelas com menos de 860 de altura, as medidas diminuem.

**Formulário (mesmos campos nas duas versões):**
- Título "Bem-vindo(a) de volta!", subtítulo "Acesse sua conta para continuar."
- Campo "E-mail institucional", ícone `mail`, placeholder `nome@uninassau.edu.br`.
- Campo "Senha", ícone `lock`, com mostrar/ocultar.
- "Lembrar de mim" à esquerda, link "Esqueceu sua senha?" (`royal`) à direita.
- Botão primário "Entrar", na largura total.
- `AppNotice` "Acesso restrito" (texto mais curto no mobile).

**"Contas de teste":** renderizar **somente** com `kDebugMode` ou uma flag de ambiente de desenvolvimento. Nunca em produção.

---

## 6. Componentes

Todos em `lib/ui/components/`, prefixo `App`. Exceções de nome: `BotaoEnviar` e `BotaoMostrarSenha`.

**Onde fica cada peça:**

| Tipo de peça | Pasta |
|---|---|
| Genérica (botão, card, campo): não conhece telas nem dados do app | `lib/ui/components/` |
| Moldura do app (menu, cabeçalho, logo, botão de tema, voltar) | `lib/ui/shell/` |
| Usada em um só domínio | `lib/views/<domínio>/widgets/` |
| Usada em uma só subpasta | o `widgets/` da subpasta |
| Não visual (textos e formatos) | `lib/core/utils/` |

- Um domínio pode abrir a **tela** de outro, mas não usar as **peças internas** dele.
- **Exceção:** peças de paciente usadas por mais de um domínio ficam em `lib/views/pacientes/widgets/` (ex.: `ListaPacientes`).
- `ui/components/` não depende de `ui/shell/` nem das telas. Não existe pasta `lib/widgets/`.
- Página: use `AppPageBody` (margem e largura máxima). Confirmação: use `showAppConfirm`.

### 6.1 Botões

| Variante | Widget | Quando usar |
|---|---|---|
| Primário | `FilledButton` | **Uma** ação principal por tela: Entrar, Salvar ficha, Enviar para aprovação, Cadastrar paciente, Adicionar (usuário) |
| Secundário | `OutlinedButton` | Ação alternativa ao lado do primário: Cancelar, Salvar rascunho |
| Tonal | `FilledButton.tonal` (fundo `navyLight`, texto `primary`) | Ações dentro de cards: Visualizar, Atualizar, Revisar |
| Texto | `TextButton` (`royal`) | Links: Ver todos, Esqueceu sua senha? |
| Destrutivo | `AppDangerButton` (outlined em `danger`, ou filled em `danger` só dentro de diálogo de confirmação) | Excluir, Desativar |

- Altura 48 no mobile e 40 no desktop. Ícone à esquerda do texto, opcional, com 20px.
- **"Revisar" na lista de pendências do Professor é tonal**, não primário, porque há um por linha.

### 6.2 Campos (`AppTextField`)

- **Rótulo sempre acima do campo** (`labelMedium`, `text`), com 6px de espaço. Não usar rótulo flutuante.
- Ícone à esquerda (20, `textSecondary`), placeholder com exemplo real.
- Texto de ajuda e de erro abaixo (`bodySmall`); erro em `danger` com ícone `error_outline`.
- Campos obrigatórios: " *" no rótulo, em `danger`.

### 6.3 `AppSearchField`

- Campo com ícone `search` e placeholder "Buscar paciente por nome, CPF ou código do prontuário".
- Altura 48 no mobile e 40 no desktop.
- Uma única busca por tela. No desktop do Professor, a busca da `AppTopBar` substitui o card "Busca rápida".

### 6.4 `AppCard`

- `Card` do tema: raio 16, borda 1px, sem sombra, padding 16 no mobile e 20 no desktop.
- **Cabeçalho opcional:** título `titleLarge` à esquerda + `TextButton` "Ver todos ›" à direita, divisor abaixo.

### 6.5 `AppIconCircle`

- Círculo de 44, fundo `navyLight`, ícone de 22 em `primary`.
- **Usar igual em todos os perfis:** acesso rápido, itens de perfil, histórico, KPIs.

### 6.6 `AppNotice` (aviso)

- Fundo `navyLight`, **borda esquerda de 3px `gold`** (raio 0 nos cantos esquerdos, 12 nos direitos), padding 16.
- Ícone `info` (`primary`) + título `titleMedium` + texto `bodyMedium` em `textSecondary`.
- Opcional: `chevron_right` à direita quando o aviso inteiro é clicável.
- **Variante de erro:** fundo `dangerBg`, borda esquerda `danger`, ícone `error_outline`.
- **Usar em:** "Acesso restrito" (login), "Encontre o paciente primeiro" (Aluno), "Informações clínicas confidenciais" (Professor), aviso de permissão da Recepção.

### 6.7 `AppStatusChip`

- `AppStatusChip(FichaStatus.aguardando)` busca rótulo, ícone e cores em `context.status`.
- Pílula, altura 28, padding horizontal 10, ícone de 16 + `labelMedium` com peso 600.
- **Única forma de mostrar status de ficha** em listas, cards, prontuário e revisões.
- **Quem decidiu:** nas tabelas, `AppStatusCell` mostra "Por {professor}" abaixo do chip. Nas listas e na ficha, "Aprovada por {professor}". Na correção, o nome vai no título do aviso: "Observação de {professor}".
- **Histórico da ficha:** `AppHistoryItem` (o que aconteceu, quem e quando, comentário), do mais novo para o mais antigo. Só para o aluno dono, o professor e a Coordenação.

### 6.8 `AppCountBadge`

- Pílula, altura mínima 20, `labelSmall` com peso 600, texto branco.
- **Fundo:**
  - na navegação: `royal`;
  - em abas de status: a cor de texto do status.

### 6.9 `AppLogoutButton`

- Ícone `logout` + texto "Sair", cor `danger`.
- **Estilo por local:**
  - menu lateral e rail: `TextButton`;
  - tela Perfil: `OutlinedButton` em `danger`, na largura total, com o texto "Sair da conta".
- **Sempre abre diálogo de confirmação:** título "Sair da conta?", texto "Você precisará entrar novamente para acessar o sistema.", botões "Cancelar" (texto) e "Sair" (filled `danger`).
- **Locais permitidos:** rodapé do `AppSidebar`, rodapé do `NavigationRail` e fim da tela Perfil. **Nenhum outro.**

### 6.10 `AppIdChip` (identificadores)

- Para "Código: 000002", matrícula, "Ficha #38".
- Pílula com fundo `surface`, borda 1px `border`, texto `labelMedium` em `text`, ícone opcional `tag`.
- **Sem amarelo.**

### 6.11 `AppAvatar`

- Círculo, fundo `navyLight`, iniciais em `primary` (`titleMedium`).
- Tamanhos: 32 no menu e em linhas de tabela, 44 em itens de lista, 64 no cartão do paciente e no Perfil.

### 6.12 `AppListItem` (paciente, ficha, usuário)

```
[Avatar 44]  Nome (titleMedium)                 [Status chip]  [ação] ›
             Linha 1 de metadados (bodySmall)
             Linha 2 opcional (bodySmall)
```

- A linha inteira é clicável e abre o detalhe. O `chevron_right` é só indicador visual.
- **No máximo uma ação secundária visível** (ex.: `edit`), apenas se o perfil puder editar. As demais vão para o menu `more_vert`.
- Separação entre itens:
  - dentro de um card: divisor de 1px;
  - lista solta: itens como cards, com espaço de 8.
- **Metadados padronizados:**

| Tipo de item | Linha 1 | Linha 2 |
|---|---|---|
| Paciente | `CPF ***.***.***-12` | `Nasc. 10/09/2008 · Prontuário 000002` |
| Ficha | Tipo (ex.: Semiologia) | `Aluno · data hora` |
| Usuário | Identificação: e-mail **e** matrícula quando houver | Perfil |

### 6.13 `AppDataTable` (desktop, `expanded`)

- Usar em vez de lista para Coordenação › Início (usuários), Professor › Revisões e Pacientes no desktop.
- Cabeçalho `labelMedium` em `textSecondary`, fundo `bg`. Linhas de altura 56, divisor de 1px, hover em `navyLight` a 50%.
- **Primeira coluna:** avatar 32 + nome (`titleMedium`) + linha secundária (`bodySmall`).
- **Última coluna:** ações alinhadas à direita (tonal ou `more_vert`).
- **Acima da tabela:** barra com busca (largura 320) + filtros (`ChoiceChip`) à esquerda e botão primário à direita.
- **Em `compact` e `medium`:** a mesma tela vira lista de `AppListItem`.

### 6.14 `AppKpiCard`

- `AppCard` com `AppIconCircle` + número (`displaySmall`) + rótulo (`titleMedium`) + legenda (`bodySmall`).
- Ícone sempre em `navyLight` / `primary`. **Exceção:** KPI de status usa as cores do status no círculo do ícone (ex.: "Aguardando aprovação" com fundo `#FFF4D6` e ícone `#8A5300`).
- **KPI de status no modo escuro:** as cores vêm **sempre** de `context.status.of(status)`, nunca fixas no código. Assim o modo escuro usa automaticamente os pares escuros da tabela 2.3 (ex.: ícone `#FFC94D` sobre `#3A2E0A`), todos com contraste ≥ 4.5:1.
- **Cor de status só no círculo do ícone.** O card continua `surface` com borda `border`; o número e o rótulo continuam em `text` / `textSecondary`.
- Clicável: leva à lista filtrada.
- Grade: 4 colunas em `expanded`, 2 em `medium` e `compact`.

### 6.15 `AppQuickAction`

- Card de acesso rápido: `AppIconCircle` + título (`titleMedium`) + descrição (`bodySmall`, no máximo 2 linhas).
- Grade de 2 colunas no mobile e 4 no desktop. Altura mínima de 96.
- **Texto mínimo de 12px** (corrige os ~9px atuais no Professor).

### 6.16 Abas (`TabBar`)

- Indicador `gold` de 3px, rótulo `labelMedium` com peso 600, badge de contagem à direita do rótulo.
- **Abas de status:** (Atendimentos começa com **Todos**) ordem fixa Rascunho · Aguardando aprovação · Correção solicitada · Aprovadas.
- **Abas de seção com ícone** (prontuário: Resumo / Avaliação inicial / Atendimentos / Odontogramas):
  - ícone de 24 acima do rótulo;
  - ativo com ícone filled em `primary` e indicador `gold`;
  - **sem** quadrado azul preenchido atrás do ícone;
  - as quatro cabem na largura do celular (rótulo em 2 linhas).

### 6.17 Estados vazios, de carregamento e de erro

| Estado | Componente |
|---|---|
| **Vazio** | `AppIconCircle` (64) + título `titleMedium` + texto `bodyMedium` + botão (opcional). Ex.: "Nenhum paciente encontrado" / "Confira o nome ou CPF digitado." / "Cadastrar paciente" |
| **Carregando** | Skeleton com a forma do componente final (cards e linhas em `border` a 50%). Não usar spinner no meio da tela |
| **Erro** | `AppNotice` na variante de erro + botão "Tentar novamente" |
| **Feedback de ação** | `SnackBar` do tema. Ex.: "Ficha enviada para aprovação" |

---

## 7. Padrões de tela por perfil

### 7.1 Aluno

| Tela | Estrutura |
|---|---|
| **Início** | `HeroHeader` + busca sobreposta → `AppNotice` "Encontre o paciente primeiro" → "Acesso rápido" (4 `AppQuickAction`: Buscar paciente, Cadastrar novo paciente, Novo atendimento, Minhas fichas) → "Meus atendimentos" (`AppCard` com abas de status + `AppListItem` com `AppStatusChip`) |
| **Pacientes / Buscar** | `PageHeader` raiz (sem voltar) com subtítulo → `AppSearchField` → ordenação (`TextButton` + `expand_more`) → lista → botão primário fixo "Cadastrar novo paciente" acima da bottom nav |
| **Prontuário** | `PageHeader` interno ("Prontuário do paciente") + cartão do paciente sobreposto (`AppAvatar` 64, nome, CPF mascarado, idade, sexo, telefone, RG, `AppIdChip` do código, `edit` e "Ver mais", que abre o resto do cadastro) → abas com ícone → conteúdo da aba em `AppCard`s. Atualizar: botão do Resumo ou puxar a tela no celular. Ao recarregar, a aba continua a mesma. Tocar no atendimento visualiza; editar fica visível; excluir fica no `more_vert` |
| **Resumo clínico** | `AppCard` "Resumo clínico" + tonal "Atualizar" → 3 blocos neutros (regra 2.4; um embaixo do outro no celular) → `AppNotice` com "Ver tudo", que abre a lista completa no próprio card. **Alergias aparecem sempre todas**; os outros blocos mostram 2 e "+N" |
| **Fichas** (Semiologia e demais) | `PageHeader` interno (desktop: "{paciente} / Ficha de Semiologia") → card do paciente com `AppStatusChip` → `AppNotice` com a observação do professor → `AppSectionMenu` → seções numeradas em `AppSectionCard`, todas abertas → `AppActionBar` fixa: "Salvar rascunho" (secundário) + "Revisar e enviar" (primário). Erros e "Rascunho salvo." acima dos botões (um snackbar cobriria a barra). Voltar com mudanças pergunta "Sair sem salvar?". No modo leitura, os campos viram texto e vazio vira "Não informado" |
| **Revisar e enviar** | Resumo da ficha, uma seção por card, com ícone de preenchida ou vazia → `AppActionBar`: "Voltar e editar" + "Enviar para aprovação" |
| **Odontograma** | `PageHeader` interno (desktop: "{paciente} / Odontograma") → uma linha dizendo se registra ou só consulta → `AppCard` "Mapa dos dentes" (desenho com as cores do tema, cada dente é um botão; 44 de largura no toque, com rolagem lateral; ponto junto ao número quando há condição; legenda com cor e nome) → `AppCard` do dente escolhido (lista FDI, condições, "Adicionar condição"). Com 1000 ou mais de conteúdo, o dente fica à direita (360). A janela da condição continua aberta se der erro; fechar com mudanças pergunta "Sair sem salvar?" |
| **Atendimentos** | `PageHeader` raiz → `AppSearchField` → abas (**Todos**, só aqui, e as de status) → `AppDataTable` no desktop, lista nas demais, 50 por vez. Tocar abre o prontuário; uma ação visível (Editar ou Visualizar) e o resto no `more_vert`; observação do professor em `AppNotice` abaixo do item. Sem ficha: texto, sem chip. "Novo atendimento" fixo embaixo, ou no alto à direita no desktop. Atualizar: puxar a tela, ou botão no desktop |
| **Novo atendimento** | `PageHeader` interno (desktop: "Atendimentos / Novo atendimento") → card do paciente (`AppAvatar` 64, nome, CPF mascarado, `AppIdChip` do código, "Ver prontuário") → "Tipos de atendimento" em `AppListItem` de card: Semiologia inicia; as demais têm `AppIdChip` "Em breve", sem toque. Erro acima do item, que continua na tela. Largura máxima 760, no centro |
| **Perfil** | `PageHeader` raiz (**sem voltar**) → card de identificação (`AppAvatar` 64, nome, e-mail, `AppIdChip` do perfil, que no celular fica abaixo) → "Dados da conta" (matrícula, só do aluno ou se existir, e situação) → grupos "Conta" (Alterar senha), "Aparência" (tema, só no celular) e "Suporte e recursos" (`ListTile` com `AppIconCircle`) → `AppLogoutButton` → "Clínica Odonto · Versão x.y.z". Largura máxima 760, no centro. Igual para todos os perfis |

No desktop, o Aluno usa o mesmo `AppShell`:
- Início com KPIs (Rascunhos, Aguardando, Correção, Aprovadas) + acesso rápido + tabela "Meus atendimentos".
- Fichas com formulário em 2 colunas, mantendo a barra de ações no rodapé.

### 7.2 Professor

| Tela | Estrutura |
|---|---|
| **Início** | `AppTopBar` "Olá, {nome}" + subtítulo "Acompanhe as atividades da clínica-escola" → 4 `AppKpiCard` (Aguardando aprovação, Correção solicitada, Aprovadas no mês, Pacientes cadastrados) → grade de 2 colunas: tabela "Aguardando aprovação" (5 últimas, tonal "Revisar") \| coluna lateral com "Correção solicitada" e "Aprovações recentes" → `AppNotice` "Informações clínicas confidenciais". **Removidos:** card "Busca rápida" (a busca está na barra superior) e card "Ações rápidas" (duplicava a navegação) |
| **Revisões** | Abas de status com badge → `AppDataTable` (Paciente, Tipo de ficha, Aluno responsável, Enviada em, Status, ação) |
| **Revisar ficha** | Ficha em modo leitura + painel de decisão fixo: no desktop à direita (largura 360); no mobile como bottom sheet. Botões "Solicitar correção" (secundário, abre campo de comentário obrigatório) e "Aprovar" (primário) |

### 7.3 Recepção

| Tela | Estrutura |
|---|---|
| **Início** | Mobile: `HeroHeader` com busca sobreposta + 2 `AppQuickAction` (Buscar pacientes, Cadastrar paciente) + `AppNotice` de permissão. Desktop: `AppTopBar` + KPIs (Pacientes cadastrados, Cadastros hoje) + `AppQuickAction`s + tabela "Cadastrados recentemente" |
| **Pacientes** | Desktop: `AppDataTable` (Nome, CPF, Nascimento, Prontuário, Telefone, ações) + botão primário "Cadastrar paciente". Mobile: lista igual à do Aluno |
| **Cadastro e edição** | Formulário em `AppCard`s por seção (Dados pessoais, Contato, Endereço, Responsável), 2 colunas no desktop, barra de ações no rodapé. **Sem acesso a dados clínicos** |

### 7.4 Coordenação

| Tela | Estrutura |
|---|---|
| **Início** | `HeroHeader` (mobile) ou barra superior + card **"Resumo da clínica"** (mês atual, só contas ativas): total de fichas, barra por status, 4 caixas de status, atendimentos, alunos e avaliações; link "Ver painel" abre o destino Painel. Abaixo, **"Usuários"** (linha seguinte). Cada parte mostra o próprio erro |
| **Início › Usuários** | Título com "N contas cadastradas" e "Adicionar" (primário) à direita. Busca + filtros com contagem ("Alunos · 4"; no mobile e no tablet rolam na horizontal). Mostra 5 contas e "Ver as N contas", que abre o resto no mesmo lugar; a busca procura em todas → `AppDataTable`: Nome (avatar + nome) · Identificação (e-mail e matrícula) · Perfil (`AppIdChip`) · Status (`Switch` + texto "Ativo"/"Inativo") · ações (`more_vert`: Editar, Redefinir senha, Desativar, Excluir). Mobile: lista de `AppListItem` com `Switch` |
| **Painel** | Destino raiz, sem voltar. Filtro Este mês / Semestre (jan–jun ou jul–dez) / Tudo; some e vira "Todo o período" se o servidor não confirmar o período. Abas Alunos · N / Professores · N. Um card por pessoa, sem toque, 2 colunas no desktop: números por status sempre com o nome. Alunos: mais correções, depois mais aguardando, depois nome. Professores: mais avaliações |
| **Adicionar / editar usuário** | Diálogo (desktop) ou tela (mobile) com Nome, E-mail institucional, Perfil (`SegmentedButton` ou `DropdownMenu`), Matrícula (só Aluno) |

---

## 8. Conteúdo e microtexto

| Item | Padrão |
|---|---|
| Saudação | "Olá, {primeiro nome}!" (nunca "Olá, Aluno!"; nunca emoji) |
| Nome do produto | "Clínica Odonto" · subtítulo "Prontuário Digital" |
| Login | "Bem-vindo(a) de volta!" · "Lembrar de mim" · "Esqueceu sua senha?" · "Entrar" |
| Status | Rótulos da tabela 2.3, sem variação |
| Navegação | Rótulos da tabela 4.3 |
| Sair | Botão "Sair" (menu) / "Sair da conta" (Perfil); confirmação "Sair da conta?" |
| Datas | `dd/MM/yyyy` e `dd/MM/yyyy · HH:mm` |
| CPF em listas | Mascarado `***.***.***-12`; completo só no detalhe, para perfis autorizados |
| Botões | Verbo no infinitivo, 1 a 3 palavras: "Cadastrar paciente", "Enviar para aprovação" |
| Capitalização | Só a primeira letra maiúscula em títulos, botões e abas ("Meus atendimentos", não "Meus Atendimentos") |

---

## 9. Acessibilidade

- Contraste mínimo de 4.5:1 para texto (todas as combinações deste documento atendem). O amarelo nunca é usado como texto sobre fundo claro.
- Área de toque mínima de 48×48 no mobile.
- Fonte mínima de 12px. O layout deve suportar escala de texto do sistema até 130% sem cortar conteúdo.
- Foco visível no desktop: contorno de 2px `royal` (claro) ou `#8DBBFF` (escuro).
- Status nunca é indicado só por cor: sempre tem ícone e rótulo.
- Ícones só com imagem precisam de `tooltip` / `Semantics(label:)`.

---

## 10. Não fazer (resumo)

- ❌ Header com curva, onda, pílula ou triângulo (exceto o login).
- ❌ Amarelo como decoração, fundo de ícone, texto sobre claro ou cor de botão.
- ❌ Amarelo com transparência sobre azul.
- ❌ Menu sanduíche (`Drawer`).
- ❌ Bottom nav no desktop.
- ❌ "Sair" como item de navegação ou ícone solto no header.
- ❌ "< Voltar" em texto ou título centralizado.
- ❌ Seta de voltar em tela raiz.
- ❌ Cores de status diferentes entre telas ou perfis.
- ❌ Cor semântica (verde, vermelho) em título de dado clínico sem alerta real.
- ❌ Ícones genéricos no lugar do logo oficial.
- ❌ Fonte menor que 12px.
- ❌ Emoji na interface.
- ❌ Cor, raio ou tamanho escritos direto na tela.
- ❌ Conteúdo desktop centralizado em coluna estreita.
- ❌ Lista de largura total no desktop quando cabe uma tabela.
- ❌ "Contas de teste" em produção.

---

## 11. Checklist de migração por tela

Marque cada item ao migrar uma tela:

- [ ] Usa `AppShell` (nada de `Scaffold` com navegação própria).
- [ ] Header correto: `HeroHeader` (início mobile), `PageHeader` (interna) ou `AppTopBar` (desktop).
- [ ] Voltar só em tela interna, com `arrow_back`.
- [ ] Nenhuma cor, raio, fonte ou espaçamento fixo no código da tela.
- [ ] Amarelo só nas 3 situações da regra 2.2.
- [ ] Status via `AppStatusChip` e rótulos canônicos.
- [ ] "Sair" só nos locais da regra 6.9, com confirmação.
- [ ] Botão primário único.
- [ ] Ícones via `AppIconCircle` em `navyLight`.
- [ ] No desktop, conteúdo no meio da área à direita do menu, com sobra igual dos dois lados.
- [ ] Testado em 360px, 768px, 1440px e 1920px, nos modos claro e escuro.

### Ordem sugerida

| # | Tela | Principais mudanças |
|---|---|---|
| 1 | `app_theme.dart` | Seção 3 completa |
| 2 | Componentes compartilhados | Seção 6 |
| 3 | `AppShell` + navegação | Seção 4; remover `Drawer` do Aluno e bottom nav desktop de Recepção e Coordenação |
| 4 | Login mobile e desktop | Unificar textos, ícones e rótulos acima; esconder contas de teste |
| 5 | Coordenação › Início e Painel | Resumo e usuários no Início; Painel por pessoa; tabela no desktop; "Sair" fora da navegação |
| 6 | Recepção › Início e Pacientes | `AppSidebar`; KPIs e tabela; círculos de ícone em `navyLight` |
| 7 | Professor › Início e Revisões | Menu lateral opção B; remover Busca rápida e Ações rápidas; rótulos de status; fonte ≥ 12 |
| 8 | Aluno › Início | Header retangular; remover `Drawer`; status canônicos |
| 9 | Aluno › Buscar paciente | Remover linha amarela; header raiz sem voltar |
| 10 | Prontuário | `PageHeader` padrão; remover pílula amarela; `AppIdChip`; abas sem quadrado preenchido; Resumo clínico neutro |
| 11 | Perfil | Sem voltar; grupo Aparência; `AppLogoutButton` |
| 12 | Fichas (Semiologia etc.) | `PageHeader` + chip de status + seções em cards + barra de ações |
