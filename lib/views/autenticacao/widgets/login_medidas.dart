import 'package:flutter/material.dart';

/// Medidas só das telas de acesso: exceção da seção 5.4 do design system.
abstract final class LoginMedidas {
  /// Abaixo desta altura, o desktop usa medidas menores.
  static const double alturaBaixa = 860;
  static const double larguraCard = 520;
  static const double raioCard = 20;
  static const double raioIcone = 12;
  static const double curvaHeader = 44;

  /// Entre os blocos do formulário.
  static double espaco({required bool desktop}) => desktop ? 22 : 14;
}

/// Título branco, sobre o azul da marca.
TextStyle tituloMarca(double size, double line) => TextStyle(
  color: Colors.white,
  fontSize: size,
  height: line / size,
  fontWeight: FontWeight.w700,
);
