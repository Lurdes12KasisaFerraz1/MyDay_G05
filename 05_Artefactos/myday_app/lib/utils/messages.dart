import 'package:flutter/material.dart';

import '../widgets/app_text.dart';
import 'app_colors.dart';
import 'app_exception.dart';
import 'translations.dart';

/// Mostra uma mensagem curta no fundo do ecrã.
void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: AppText(message)));
}

/// Usado nos botões cujo ecrã ainda não existe nesta versão.
void showNotAvailable(BuildContext context, String feature) {
  showMessage(
      context, tr('{} estará disponível numa próxima versão.', [tr(feature)]));
}

/// Popup para erros e avisos importantes.
Future<void> showAlert(
  BuildContext context, {
  required String title,
  required String message,
  bool isError = true,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      icon: Icon(
        isError
            ? Icons.error_outline_rounded
            : Icons.check_circle_outline_rounded,
        color: isError ? AppColors.errorBorder : AppColors.success,
        size: 36,
      ),
      title: AppText(title, textAlign: TextAlign.center),
      content: AppText(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
            fontSize: 15, height: 1.4, color: AppColors.textSecondary),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const AppText('OK',
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: AppColors.link)),
        ),
      ],
    ),
  );
}

/// Pergunta antes de uma ação que não se pode desfazer (apagar). Devolve true
/// se a pessoa confirmar.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Apagar',
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: AppText(title),
      content: AppText(message),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const AppText('Cancelar')),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: AppText(confirmLabel,
              style: const TextStyle(color: AppColors.error)),
        ),
      ],
    ),
  );
  return confirmed == true;
}

Future<void> showErrorAlert(BuildContext context, AppException error) {
  return showAlert(context, title: error.title, message: error.message);
}

/// Mostrado quando um formulário tem campos em falta ou inválidos.
Future<void> showInvalidFormAlert(BuildContext context) {
  return showAlert(
    context,
    title: 'Campos por preencher',
    message: 'Corrige os campos assinalados a vermelho para continuar.',
  );
}
