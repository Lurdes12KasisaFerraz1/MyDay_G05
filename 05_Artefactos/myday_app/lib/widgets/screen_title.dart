import 'package:flutter/material.dart';

import '../utils/app_images.dart';
import 'app_text.dart';

/// Título de ecrã com o logotipo do MyDay à esquerda, igual em todas as páginas.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.title, {super.key, this.style});

  final String title;

  /// Por omissão usa o headlineMedium do tema.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(AppImages.logoIcon, height: 30),
        const SizedBox(width: 10),
        Flexible(
          child: AppText(
            title,
            overflow: TextOverflow.ellipsis,
            style: style ?? Theme.of(context).textTheme.headlineMedium,
          ),
        ),
      ],
    );
  }
}
