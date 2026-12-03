import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondonto_uninassau/core/theme/app_theme.dart';

void main() {
  for (final (name, theme, brand, status) in [
    ('claro', AppTheme.lightTheme, AppBrandColors.light, AppStatusColors.light),
    ('escuro', AppTheme.darkTheme, AppBrandColors.dark, AppStatusColors.dark),
  ]) {
    test('tema $name registra extensões e tokens', () {
      expect(theme.extension<AppBrandColors>(), same(brand));
      expect(theme.extension<AppStatusColors>(), same(status));
      expect(theme.scaffoldBackgroundColor, brand.bg);
      expect(theme.colorScheme.error, brand.danger);
      expect(theme.appBarTheme.backgroundColor, brand.navy);
      expect(theme.textTheme.displaySmall!.fontSize, 28);
      expect(theme.textTheme.labelSmall!.fontSize, 12);
      expect(status.styles.keys, containsAll(FichaStatus.values));
    });

    testWidgets('botão tonal usa navyLight no tema $name', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: FilledButton.tonal(
            onPressed: () {},
            child: const Text('Revisar'),
          ),
        ),
      );
      final material = tester.widget<Material>(
        find.descendant(
          of: find.byType(FilledButton),
          matching: find.byType(Material),
        ),
      );
      expect(material.color, brand.navyLight);
      expect(material.textStyle!.color, theme.colorScheme.primary);
    });

    test('textos sobre cores atingem 4.5:1 no tema $name', () {
      void check(Color fg, Color bg) {
        final a = fg.computeLuminance() + .05, b = bg.computeLuminance() + .05;
        expect(a > b ? a / b : b / a, greaterThanOrEqualTo(4.5));
      }

      final scheme = theme.colorScheme;
      check(scheme.onPrimary, scheme.primary);
      check(scheme.onError, scheme.error);
      check(theme.badgeTheme.textColor!, theme.badgeTheme.backgroundColor!);
      for (final s in status.styles.values) {
        check(s.fg, s.bg);
      }
    });
  }

  test('AppBrandColors.copyWith altera só o campo informado', () {
    const base = AppBrandColors.light;
    final ThemeExtension<AppBrandColors> extension = base;
    expect(extension.copyWith(), isA<AppBrandColors>());
    final copy = base.copyWith(gold: Colors.red);
    expect(copy.gold, Colors.red);
    expect(copy.navy, base.navy);
    expect(copy.dangerBg, base.dangerBg);
  });

  test('AppBrandColors.lerp interpola e tolera null', () {
    const a = AppBrandColors.light, b = AppBrandColors.dark;
    expect(a.lerp(b, 1).bg, b.bg);
    expect(a.lerp(b, 0).bg, a.bg);
    expect(a.lerp(null, .5), same(a));
  });
}
