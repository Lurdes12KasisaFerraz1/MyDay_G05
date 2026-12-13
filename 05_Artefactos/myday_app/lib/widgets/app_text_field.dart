import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/translations.dart';
import 'app_text.dart';

/// Campo de texto com etiqueta por cima, usado nos formulários.
///
/// Como no mockup: quando a validação falha, o contorno e o fundo ficam a
/// vermelho e a mensagem aparece por baixo com um ícone de aviso. Com
/// [showValidMark], um campo bem preenchido mostra um visto verde.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.icon,
    this.hint,
    this.isPassword = false,
    this.isRequired = false,
    this.keyboardType,
    this.validator,
    this.onChanged,
    this.maxLines = 1,
    this.maxLength,
    this.textStyle,
    this.showValidMark = false,
  });

  final String label;
  final TextEditingController controller;
  final IconData? icon;
  final String? hint;
  final bool isPassword;
  final bool isRequired;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final int maxLines;
  final int? maxLength;
  final TextStyle? textStyle;
  final bool showValidMark;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _obscured = true;
  String? _error;

  bool get _hasError => _error != null;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  /// Atualiza o visto verde enquanto se escreve.
  void _onTextChanged() {
    if (widget.showValidMark && mounted) setState(() {});
  }

  bool get _isValidAndFilled {
    final text = widget.controller.text;
    return text.trim().isNotEmpty &&
        !_hasError &&
        widget.validator?.call(text) == null;
  }

  OutlineInputBorder _border(Color color, {double width = 1.5}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  String? _validate(String? value) {
    final error = widget.validator?.call(value);
    if (error != _error) {
      // A validação corre durante o build do Form, por isso a mensagem só é
      // atualizada no frame seguinte.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _error = error);
      });
    }
    return error;
  }

  @override
  Widget build(BuildContext context) {
    const labelStyle = TextStyle(
        fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFE3E4E8));

    Widget? suffix;
    if (widget.isPassword) {
      suffix = IconButton(
        tooltip:
            tr(_obscured ? 'Mostrar palavra-passe' : 'Esconder palavra-passe'),
        icon: Icon(
          _obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          size: 22,
          color: AppColors.textMuted,
        ),
        onPressed: () => setState(() => _obscured = !_obscured),
      );
    } else if (widget.showValidMark && _isValidAndFilled) {
      suffix =
          const Icon(Icons.check_rounded, size: 22, color: AppColors.success);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: widget.isRequired
              ? tr('{}, obrigatório', [tr(widget.label)])
              : tr(widget.label),
          excludeSemantics: true,
          child: AppText(widget.label, style: labelStyle),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: widget.controller,
          obscureText: widget.isPassword && _obscured,
          keyboardType: widget.keyboardType,
          validator: widget.validator == null ? null : _validate,
          onChanged: widget.onChanged,
          maxLines: widget.isPassword ? 1 : widget.maxLines,
          maxLength: widget.maxLength,
          style: widget.textStyle ??
              const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: widget.hint == null ? null : tr(widget.hint!),
            hintStyle: const TextStyle(color: AppColors.textSubtle),
            counterText: '',
            filled: true,
            fillColor:
                _hasError ? const Color(0x24F2555A) : const Color(0x12FFFFFF),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
            prefixIcon: widget.icon == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Icon(widget.icon,
                        size: 22,
                        color:
                            _hasError ? AppColors.error : AppColors.textMuted),
                  ),
            suffixIcon: suffix,
            // A mensagem de erro é desenhada por baixo, com o ícone de aviso.
            errorStyle: const TextStyle(fontSize: 0, height: 0),
            enabledBorder: _border(AppColors.glassBorder),
            focusedBorder: _border(const Color(0xFF4C9BFF)),
            errorBorder: _border(AppColors.errorBorder),
            focusedErrorBorder: _border(AppColors.errorBorder),
          ),
        ),
        if (_error != null && _error!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.error_outline_rounded,
                  size: 16, color: AppColors.error),
              const SizedBox(width: 6),
              Expanded(
                child: AppText(_error!,
                    style:
                        const TextStyle(fontSize: 13, color: AppColors.error)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
