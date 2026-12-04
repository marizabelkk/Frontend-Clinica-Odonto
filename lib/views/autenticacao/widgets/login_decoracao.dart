import 'package:flutter/material.dart';

/// Círculos e pontos do fundo azul.
abstract class _Decoracao extends CustomPainter {
  const _Decoracao();

  void disco(Canvas canvas, Offset centro, double raio) => canvas.drawCircle(
    centro,
    raio,
    Paint()..color = Colors.white.withValues(alpha: .05),
  );

  void aro(
    Canvas canvas,
    Offset centro,
    double raio,
    double alpha,
    double espessura,
  ) => canvas.drawCircle(
    centro,
    raio,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = espessura
      ..color = Colors.white.withValues(alpha: alpha),
  );

  void pontos(Canvas canvas, Rect area, double passo, double raio) {
    final paint = Paint()..color = Colors.white.withValues(alpha: .10);
    for (var x = area.left + 2; x < area.right; x += passo) {
      for (var y = area.top + 2; y < area.bottom; y += passo) {
        canvas.drawCircle(Offset(x, y), raio, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Decoracao oldDelegate) => false;
}

class DecoracaoPainel extends _Decoracao {
  const DecoracaoPainel();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final topo = Offset(size.width - 60, 110);
    disco(canvas, topo, 250);
    aro(canvas, topo, 310, .10, 1.5);
    aro(canvas, topo, 370, .07, 1.5);
    aro(canvas, topo, 430, .04, 1.5);
    disco(canvas, Offset(40, size.height - 20), 210);
    pontos(
      canvas,
      Rect.fromLTWH(size.width - 220, size.height - 290, 200, 200),
      22,
      1.6,
    );
  }
}

class DecoracaoHeader extends _Decoracao {
  const DecoracaoHeader();

  @override
  void paint(Canvas canvas, Size size) {
    final topo = Offset(size.width - 30, 40);
    disco(canvas, topo, 96);
    aro(canvas, topo, 128, .10, 1.2);
    aro(canvas, topo, 160, .06, 1.2);
    disco(canvas, const Offset(14, 150), 58);
    pontos(canvas, const Rect.fromLTWH(20, 16, 90, 72), 18, 1.4);
  }
}
