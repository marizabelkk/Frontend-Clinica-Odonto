import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/odontograma_model.dart';
import '../../../ui/components/components.dart';
import 'mapa_dentes.dart';

/// Marca de uma condição no desenho do dente.
typedef MarcaDente = ({FaceDente face, Color cor});

/// Mapa dos 52 dentes. Cada dente é um botão.
class GraficoOdontograma extends StatefulWidget {
  const GraficoOdontograma({
    required this.registrosPorDente,
    required this.selectedTooth,
    required this.onToothTap,
    required this.corDe,
    this.realcados = const {},
    this.textoRealce = '',
    super.key,
  });

  final Map<int, List<OdontogramaRegistroModel>> registrosPorDente;
  final int? selectedTooth;
  final ValueChanged<int> onToothTap;
  final Color Function(OdontogramaRegistroModel registro) corDe;

  /// Dentes com estrela e contorno tracejado.
  final Set<int> realcados;

  /// O que o realce quer dizer, para leitores de tela.
  final String textoRealce;

  @override
  State<GraficoOdontograma> createState() => _GraficoOdontogramaState();
}

class _GraficoOdontogramaState extends State<GraficoOdontograma> {
  static const _meio = AppSpacing.lg;

  final _rolagem = ScrollController();
  double _lado = 0;

  @override
  void didUpdateWidget(GraficoOdontograma oldWidget) {
    super.didUpdateWidget(oldWidget);
    final dente = widget.selectedTooth;
    if (dente != null && dente != oldWidget.selectedTooth) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _mostrar(dente));
    }
  }

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  double get _largura => _lado * 16 + _meio;

  /// Escolhido na lista, o dente pode estar fora da parte visível do mapa.
  void _mostrar(int dente) {
    if (!mounted || !_rolagem.hasClients) return;
    final posicao = _rolagem.position;
    if (posicao.maxScrollExtent <= 0) return;
    for (final (direita, esquerda) in MapaDentes.arcadas) {
      final d = direita.indexOf(dente), e = esquerda.indexOf(dente);
      if (d < 0 && e < 0) continue;
      final inicio = d >= 0
          ? _largura / 2 - _meio / 2 - (direita.length - d) * _lado
          : _largura / 2 + _meio / 2 + e * _lado;
      if (inicio >= posicao.pixels &&
          inicio + _lado <= posicao.pixels + posicao.viewportDimension) {
        return;
      }
      _rolagem.animateTo(
        (inicio + _lado / 2 - posicao.viewportDimension / 2).clamp(
          0,
          posicao.maxScrollExtent,
        ),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    // No toque, o dente precisa caber no dedo; com mouse, pode ser menor.
    final minimo = context.isExpanded ? 32.0 : 44.0;
    return LayoutBuilder(
      builder: (context, box) {
        _lado = ((box.maxWidth - _meio) / 16).clamp(minimo, 64.0);
        final rola = _largura > box.maxWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (rola) ...[
              Text(
                'Deslize o mapa para o lado para ver todos os dentes.',
                style: Theme.of(context).textTheme.bodySmall!.copyWith(
                  color: context.brand.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            Scrollbar(
              controller: _rolagem,
              thumbVisibility: rola,
              child: SingleChildScrollView(
                key: const Key('odontograma-chart'),
                controller: _rolagem,
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.only(bottom: rola ? AppSpacing.md : 0),
                child: SizedBox(
                  width: math.max(_largura, box.maxWidth),
                  child: Column(
                    children: [
                      for (final (i, arcada) in MapaDentes.arcadas.indexed)
                        Padding(
                          padding: EdgeInsets.only(
                            top: switch (i) {
                              0 => 0,
                              2 => AppSpacing.xl,
                              _ => AppSpacing.xs,
                            },
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (final dente in arcada.$1) _dente(dente),
                              const SizedBox(width: _meio),
                              for (final dente in arcada.$2) _dente(dente),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _dente(int numero) {
    final registros = widget.registrosPorDente[numero] ?? const [];
    return _Dente(
      key: Key('dente-$numero'),
      numero: numero,
      lado: _lado,
      selecionado: numero == widget.selectedTooth,
      reservaEstrela: widget.realcados.isNotEmpty,
      realce: widget.realcados.contains(numero) ? widget.textoRealce : null,
      marcas: [
        for (final registro in registros)
          (face: registro.face, cor: widget.corDe(registro)),
      ],
      onTap: () => widget.onToothTap(numero),
    );
  }
}

class _Dente extends StatelessWidget {
  const _Dente({
    required this.numero,
    required this.lado,
    required this.selecionado,
    required this.reservaEstrela,
    required this.realce,
    required this.marcas,
    required this.onTap,
    super.key,
  });

  final int numero;
  final double lado;
  final bool selecionado;

  /// Com estrela em algum dente, todos reservam a mesma altura.
  final bool reservaEstrela;
  final String? realce;
  final List<MarcaDente> marcas;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final condicoes = switch (marcas.length) {
      0 => 'sem condições',
      1 => '1 condição',
      final total => '$total condições',
    };
    final rotulo = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$numero',
          style: theme.textTheme.labelSmall!.copyWith(
            fontWeight: selecionado ? FontWeight.w700 : null,
          ),
        ),
        // O ponto diz que há condição, sem depender da cor da marca.
        SizedBox(
          height: reservaEstrela ? 14 : 6,
          child: realce != null
              ? Icon(Icons.star, size: 14, color: scheme.onSurface)
              : Center(
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: marcas.isEmpty ? null : scheme.onSurface,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
        ),
      ],
    );
    final desenho = CustomPaint(
      size: Size.square(lado - 6),
      painter: _PinturaDente(
        numero: numero,
        marcas: marcas,
        linha: theme.brightness == Brightness.dark
            ? context.brand.textSecondary
            : scheme.onSurface,
        fundo: selecionado ? context.brand.navyLight : scheme.surface,
        destaque: selecionado ? scheme.primary : null,
        realce: realce == null ? null : scheme.onSurface,
      ),
    );
    final acima = MapaDentes.isUpper(numero);
    return Semantics(
      button: true,
      selected: selecionado,
      label: ['Dente $numero', condicoes, ?realce].join(', '),
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: SizedBox(
          width: lado,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.xs,
              children: acima ? [rotulo, desenho] : [desenho, rotulo],
            ),
          ),
        ),
      ),
    );
  }
}

class _PinturaDente extends CustomPainter {
  const _PinturaDente({
    required this.numero,
    required this.marcas,
    required this.linha,
    required this.fundo,
    required this.destaque,
    required this.realce,
  });

  final int numero;
  final List<MarcaDente> marcas;
  final Color linha, fundo;
  final Color? destaque, realce;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    final centro = area.center;
    final raio = size.width / 2;
    canvas.drawRect(area, Paint()..color = fundo);

    final inteiro = [
      for (final marca in marcas)
        if (marca.face == FaceDente.denteInteiro) marca.cor,
    ];
    final faixa = size.width / math.max(1, inteiro.length);
    for (final (i, cor) in inteiro.indexed) {
      canvas.drawRect(
        Rect.fromLTWH(faixa * i, 0, faixa, size.height),
        Paint()..color = cor.withValues(alpha: .32),
      );
    }

    // Quadrado, quadrado do meio e as diagonais entre eles: as cinco faces.
    final meio = Rect.fromCenter(
      center: centro,
      width: size.width * .46,
      height: size.height * .46,
    );
    final traco = Paint()
      ..color = linha
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas
      ..drawRect(area.deflate(.6), traco)
      ..drawRect(meio, traco)
      ..drawLine(area.topLeft, meio.topLeft, traco)
      ..drawLine(area.topRight, meio.topRight, traco)
      ..drawLine(area.bottomLeft, meio.bottomLeft, traco)
      ..drawLine(area.bottomRight, meio.bottomRight, traco);

    final porPosicao = <Offset, List<Color>>{};
    for (final marca in marcas) {
      if (marca.face == FaceDente.denteInteiro) continue;
      porPosicao
          .putIfAbsent(MapaDentes.facePosition(numero, marca.face), () => [])
          .add(marca.cor);
    }
    porPosicao.forEach((posicao, cores) {
      // Várias condições na mesma face ficam lado a lado.
      final passo = cores.length < 2
          ? 0.0
          : math.min(.6, 1.4 / (cores.length - 1));
      for (final (i, cor) in cores.indexed) {
        final desvio = (i - (cores.length - 1) / 2) * passo;
        final ponto =
            posicao + (posicao.dx == 0 ? Offset(desvio, 0) : Offset(0, desvio));
        canvas.drawCircle(
          centro + ponto * raio,
          raio * .24,
          Paint()..color = cor,
        );
      }
    });

    if (realce case final cor?) {
      final tracejado = Paint()
        ..color = cor
        ..strokeWidth = 3;
      final r = area.deflate(1.5);
      final passo = r.width / 7;
      for (var i = 0; i < 7; i += 2) {
        final a = passo * i, b = passo * (i + 1);
        canvas
          ..drawLine(
            r.topLeft.translate(a, 0),
            r.topLeft.translate(b, 0),
            tracejado,
          )
          ..drawLine(
            r.bottomLeft.translate(a, 0),
            r.bottomLeft.translate(b, 0),
            tracejado,
          )
          ..drawLine(
            r.topLeft.translate(0, a),
            r.topLeft.translate(0, b),
            tracejado,
          )
          ..drawLine(
            r.topRight.translate(0, a),
            r.topRight.translate(0, b),
            tracejado,
          );
      }
    }

    if (destaque case final cor?) {
      canvas.drawRect(
        area.deflate(1),
        Paint()
          ..color = cor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }

  @override
  bool shouldRepaint(_PinturaDente old) =>
      old.linha != linha ||
      old.fundo != fundo ||
      old.destaque != destaque ||
      old.realce != realce ||
      !listEquals(old.marcas, marcas);
}
