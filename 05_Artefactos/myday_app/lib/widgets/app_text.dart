import 'package:flutter/material.dart';

import '../utils/translations.dart';

/// Igual a um Text, mas mostra o texto na língua escolhida (ver tr()).
/// Os textos que não estão no dicionário (nomes, títulos dos registos…)
/// aparecem como estão.
class AppText extends StatelessWidget {
  const AppText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    return Text(
      tr(data),
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
