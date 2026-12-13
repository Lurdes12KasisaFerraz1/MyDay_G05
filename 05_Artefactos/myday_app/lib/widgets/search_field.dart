import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/translations.dart';

/// Campo de pesquisa com a lupa, usado na Comunidade, na Pesquisa e na
/// Administração.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.hint,
    required this.onChanged,
    this.controller,
    this.autofocus = false,
    this.onClear,
  });

  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final bool autofocus;

  /// Quando é indicado, aparece um X para limpar o texto.
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: const BorderSide(color: AppColors.glassBorder),
    );

    return TextField(
      controller: controller,
      autofocus: autofocus,
      textInputAction: TextInputAction.search,
      onChanged: onChanged,
      style: const TextStyle(fontSize: 16, color: Colors.white),
      decoration: InputDecoration(
        hintText: tr(hint),
        hintStyle: const TextStyle(fontSize: 16, color: AppColors.textSubtle),
        prefixIcon: const Padding(
          padding: EdgeInsets.only(left: 8),
          child: Icon(Icons.search_rounded, color: AppColors.textMuted),
        ),
        suffixIcon: onClear == null
            ? null
            : IconButton(
                tooltip: tr('Limpar'),
                icon: const Icon(Icons.close_rounded,
                    color: AppColors.textSubtle),
                onPressed: onClear,
              ),
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        filled: true,
        fillColor: AppColors.glass,
        border: border,
        enabledBorder: border,
      ),
    );
  }
}
