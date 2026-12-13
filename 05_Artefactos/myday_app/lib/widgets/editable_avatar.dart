import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../controllers/auth_controller.dart';
import '../utils/app_colors.dart';
import '../utils/app_exception.dart';
import '../utils/messages.dart';
import '../utils/translations.dart';
import 'app_text.dart';
import 'person_avatar.dart';
import 'photo_picker.dart';

/// O que se pode fazer na folha da foto de perfil.
enum _PhotoAction { camera, gallery, remove }

/// Foto de perfil de quem tem a sessão, com um botão de câmara por cima.
/// Ao tocar, abre uma folha para tirar uma foto, escolher da galeria ou
/// tirar a foto atual.
class EditableAvatar extends StatelessWidget {
  const EditableAvatar(
      {super.key, required this.authController, this.radius = 29});

  final AuthController authController;
  final double radius;

  Future<void> _openSheet(BuildContext context) async {
    final user = authController.currentUser;
    if (user == null || user.isGuest) return;

    final action = await showModalBottomSheet<_PhotoAction>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: AppText('Foto de perfil',
                    style: Theme.of(sheetContext).textTheme.titleLarge),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined,
                    color: Colors.white),
                title: const AppText('Tirar foto',
                    style: TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(sheetContext, _PhotoAction.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined,
                    color: Colors.white),
                title: const AppText('Escolher da galeria',
                    style: TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(sheetContext, _PhotoAction.gallery),
              ),
              if (user.photoUrl != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded,
                      color: AppColors.error),
                  title: const AppText('Tirar a foto de perfil',
                      style: TextStyle(color: AppColors.error)),
                  onTap: () => Navigator.pop(sheetContext, _PhotoAction.remove),
                ),
            ],
          ),
        ),
      ),
    );
    if (action == null || !context.mounted) return;

    try {
      if (action == _PhotoAction.remove) {
        await authController.removePhoto();
        if (context.mounted) showMessage(context, 'Foto de perfil removida.');
        return;
      }
      final source = action == _PhotoAction.camera
          ? ImageSource.camera
          : ImageSource.gallery;
      final photo = await pickPhotoFromDevice(source);
      if (photo == null) return;
      await authController.changePhoto(photo);
      if (context.mounted) showMessage(context, 'Foto de perfil atualizada.');
    } on AppException catch (error) {
      if (context.mounted) await showErrorAlert(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: authController,
      builder: (context, _) {
        final user = authController.currentUser;
        if (user == null) return const SizedBox.shrink();
        return Semantics(
          button: true,
          label: tr('Mudar foto de perfil'),
          child: GestureDetector(
            onTap: () => _openSheet(context),
            child: Stack(
              children: [
                PersonAvatar.user(user, radius: radius),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(Icons.photo_camera_rounded,
                        size: 13, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
