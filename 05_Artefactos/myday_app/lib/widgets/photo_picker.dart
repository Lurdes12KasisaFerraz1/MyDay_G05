import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/photo_choice.dart';
import '../utils/app_colors.dart';
import '../utils/app_images.dart';
import 'app_text.dart';
import 'choice_tabs.dart';

/// Abre a folha de fotografias e devolve o caminho escolhido (ou null).
/// Só mostra as imagens da app (usado na capa dos projetos).
Future<String?> showPhotoPicker(BuildContext context,
    {String? selected, String title = 'Escolher fotografia'}) async {
  final choice = await _openPicker(context,
      selected: selected, title: title, allowDevice: false);
  return choice?.assetPath;
}

/// Capa de um projeto: uma imagem da app ou uma foto da câmara ou da galeria.
Future<PhotoChoice?> showCoverPicker(BuildContext context, {String? selected}) {
  return _openPicker(context,
      selected: selected, title: 'Capa do projeto', allowDevice: true);
}

/// Como showPhotoPicker, mas também deixa tirar uma foto ou escolher da galeria.
Future<PhotoChoice?> showEntryPhotoPicker(BuildContext context,
    {String? selected}) {
  return _openPicker(context,
      selected: selected, title: 'Escolher fotografia', allowDevice: true);
}

Future<PhotoChoice?> _openPicker(
  BuildContext context, {
  String? selected,
  required String title,
  required bool allowDevice,
}) {
  return showModalBottomSheet<PhotoChoice>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    builder: (_) => _PhotoPicker(
        selected: selected, title: title, allowDevice: allowDevice),
  );
}

const _extensions = ['jpg', 'jpeg', 'png', 'webp', 'heic'];

/// Abre a câmara ou a galeria e devolve a foto (ou null, se a pessoa desistir).
/// A foto é reduzida para não pesar muito no envio.
Future<PhotoChoice?> pickPhotoFromDevice(ImageSource source) async {
  final file = await ImagePicker()
      .pickImage(source: source, maxWidth: 1600, imageQuality: 80);
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  final dot = file.name.lastIndexOf('.');
  final extension =
      dot == -1 ? 'jpg' : file.name.substring(dot + 1).toLowerCase();
  return PhotoChoice.device(
      bytes, _extensions.contains(extension) ? extension : 'jpg');
}

/// Folha para escolher uma fotografia, organizada por categoria.
class _PhotoPicker extends StatefulWidget {
  const _PhotoPicker(
      {this.selected, required this.title, required this.allowDevice});

  final String? selected;
  final String title;
  final bool allowDevice;

  @override
  State<_PhotoPicker> createState() => _PhotoPickerState();
}

class _PhotoPickerState extends State<_PhotoPicker> {
  ImageCategory _category = ImageCategory.values.first;

  Future<void> _pickFromDevice(ImageSource source) async {
    final photo = await pickPhotoFromDevice(source);
    if (photo == null || !mounted) return;
    Navigator.pop(context, photo);
  }

  @override
  Widget build(BuildContext context) {
    final images = AppImages.byCategory[_category] ?? const [];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(widget.title,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 14),
            if (widget.allowDevice) ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickFromDevice(ImageSource.camera),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const AppText('Câmara'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickFromDevice(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const AppText('Galeria'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],
            ChoiceTabs<ImageCategory>(
              options: ImageCategory.values,
              selected: _category,
              labelOf: (category) => category.label,
              onSelected: (category) => setState(() => _category = category),
            ),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final path in images)
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () =>
                        Navigator.pop(context, PhotoChoice.asset(path)),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: path == widget.selected
                              ? AppColors.primaryLight
                              : Colors.transparent,
                          width: 2,
                        ),
                        image: DecorationImage(
                            image: AssetImage(path), fit: BoxFit.cover),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
