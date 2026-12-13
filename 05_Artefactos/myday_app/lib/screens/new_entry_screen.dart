import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../controllers/diary_controller.dart';
import '../controllers/settings_controller.dart';
import '../models/entry.dart';
import '../models/entry_visibility.dart';
import '../models/media_file.dart';
import '../models/photo_choice.dart';
import '../models/project.dart';
import '../utils/app_colors.dart';
import '../utils/app_exception.dart';
import '../utils/app_images.dart';
import '../utils/app_routes.dart';
import '../utils/messages.dart';
import '../utils/validators.dart';
import '../widgets/app_background.dart';
import '../widgets/app_text.dart';
import '../widgets/app_text_field.dart';
import '../widgets/audio_recorder_sheet.dart';
import '../widgets/gradient_button.dart';
import '../widgets/new_entry_widgets.dart';
import '../widgets/photo_picker.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/screen_title.dart';

class NewEntryScreen extends StatefulWidget {
  const NewEntryScreen({
    super.key,
    required this.diaryController,
    required this.settingsController,
    this.initialProject,
    this.entryToEdit,
  });

  final DiaryController diaryController;
  final SettingsController settingsController;

  /// Projeto já escolhido quando o registo é criado a partir do projeto.
  final String? initialProject;

  /// Registo a editar. Quando é null, o ecrã cria um registo novo.
  final Entry? entryToEdit;

  @override
  State<NewEntryScreen> createState() => _NewEntryScreenState();
}

class _NewEntryScreenState extends State<NewEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _textController = TextEditingController();
  final _tagsController = TextEditingController();

  late String _project =
      widget.entryToEdit?.project ?? widget.initialProject ?? _firstProject();
  late EntryVisibility _visibility =
      widget.entryToEdit?.visibility ?? EntryVisibility.private;
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;
  bool _isSaving = false;

  /// Fotografias novas, escolhidas agora (ainda por enviar).
  final List<PhotoChoice> _photos = [];

  /// Ao editar: as fotografias já guardadas que foram tiradas.
  final Set<int> _removedPhotoIds = {};

  /// Vídeo e áudio gravados agora (ainda por enviar).
  MediaFile? _video;
  MediaFile? _audio;

  /// Ao editar: se o vídeo ou o áudio que já estava guardado foi tirado.
  bool _removeVideo = false;
  bool _removeAudio = false;

  ({double latitude, double longitude})? _location;

  /// Nome do local que o registo já tinha (ao editar), ex.: "IADE, Lisboa".
  String? _placeName;
  bool _isLocating = false;

  bool get _isEditing => widget.entryToEdit != null;

  @override
  void initState() {
    super.initState();
    final entry = widget.entryToEdit;
    if (entry != null) {
      _titleController.text = entry.title;
      _textController.text = entry.text;
      _tagsController.text = entry.tags.map((tag) => '#$tag').join(' ');
      _placeName = entry.location;
      if (entry.hasCoordinates) {
        _location = (latitude: entry.latitude!, longitude: entry.longitude!);
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _textController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  String _firstProject() {
    final names = widget.diaryController.projectNames;
    return names.isEmpty ? '' : names.first;
  }

  /// A disciplina é a do projeto (prj_dis_id), como na base de dados.
  String get _disciplineLabel {
    final project = widget.diaryController.projectNamed(_project);
    if (project == null) return '—';
    return project.disciplineName ?? 'Sem disciplina';
  }

  Future<void> _selectAttachment(AttachmentType type) async {
    switch (type) {
      case AttachmentType.photo:
        await _choosePhoto();
      case AttachmentType.location:
        await _chooseLocation();
      case AttachmentType.video:
      case AttachmentType.audio:
        await _chooseMedia(type);
    }
  }

  // Fotografias já guardadas que continuam no registo (ao editar).
  List<EntryPhoto> get _savedPhotos => [
        for (final photo in widget.entryToEdit?.photos ?? const <EntryPhoto>[])
          if (!_removedPhotoIds.contains(photo.id)) photo,
      ];

  /// Todas as fotografias que o registo vai ter: as guardadas e as novas.
  List<ImageProvider> get _photoImages => [
        for (final photo in _savedPhotos) AppImages.provider(photo.path),
        for (final photo in _photos)
          if (photo.bytes != null)
            MemoryImage(photo.bytes!)
          else
            AssetImage(photo.assetPath!),
      ];

  void _removePhoto(int index) {
    final saved = _savedPhotos;
    setState(() {
      if (index < saved.length) {
        _removedPhotoIds.add(saved[index].id);
      } else {
        _photos.removeAt(index - saved.length);
      }
    });
  }

  // Vídeo e áudio que o registo vai ter (os novos ou os que já estavam guardados).
  bool get _hasVideo =>
      _video != null ||
      (widget.entryToEdit?.videoPath != null && !_removeVideo);
  bool get _hasAudio =>
      _audio != null ||
      (widget.entryToEdit?.audioPath != null && !_removeAudio);

  void _removeMedia(AttachmentType type) {
    setState(() {
      if (type == AttachmentType.video) {
        _video = null;
        _removeVideo = true;
      } else {
        _audio = null;
        _removeAudio = true;
      }
    });
  }

  /// Grava um vídeo (câmara ou galeria) ou um áudio. Carregar outra vez no
  /// botão tira-o. Um registo pode ter um vídeo e um áudio.
  Future<void> _chooseMedia(AttachmentType type) async {
    final hasIt = type == AttachmentType.video ? _hasVideo : _hasAudio;
    if (hasIt) {
      _removeMedia(type);
      return;
    }
    if (!widget.settingsController.microphoneEnabled) {
      await showAlert(
        context,
        title: 'Microfone desligado',
        message:
            'Ativa o microfone no Perfil, em Privacidade e permissões, para juntar áudio ou vídeo ao registo.',
      );
      return;
    }

    final media = type == AttachmentType.audio
        ? await showAudioRecorder(context)
        : await _pickVideo();
    if (media == null || !mounted) return;
    if (media.bytes.length > 20 * 1024 * 1024) {
      await showAlert(context,
          title: 'Ficheiro grande demais',
          message: 'O vídeo pode ter no máximo 20 MB.');
      return;
    }
    setState(() {
      if (type == AttachmentType.video) {
        _video = media;
      } else {
        _audio = media;
      }
    });
  }

  Future<MediaFile?> _pickVideo() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.videocam_outlined),
              title: const AppText('Gravar vídeo'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.video_library_outlined),
              title: const AppText('Escolher da galeria'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return null;

    final file = await ImagePicker()
        .pickVideo(source: source, maxDuration: const Duration(seconds: 30));
    if (file == null) return null;
    final extension = file.name.toLowerCase().endsWith('.mov') ? 'mov' : 'mp4';
    return MediaFile(
        type: AttachmentType.video,
        bytes: await file.readAsBytes(),
        extension: extension);
  }

  Future<void> _choosePhoto() async {
    if (_photoImages.length >= DiaryController.maxPhotos) {
      await showAlert(
        context,
        title: 'Máximo de fotografias',
        message:
            'Cada registo tem no máximo ${DiaryController.maxPhotos} fotografias. Tira uma para juntar outra.',
      );
      return;
    }
    final photo = await showEntryPhotoPicker(context);
    if (photo != null) setState(() => _photos.add(photo));
  }

  /// Botão Local ou linha Local: GPS, escrever o local à mão ou tirá-lo.
  Future<void> _chooseLocation() async {
    final hasLocation = _location != null || _placeName != null;
    final choice =
        await showLocationChoiceSheet(context, hasLocation: hasLocation);
    if (choice == null || !mounted) return;
    switch (choice) {
      case LocationChoice.gps:
        await _useGps();
      case LocationChoice.manual:
        final name = await showPlaceNameDialog(context, initial: _placeName);
        // Um local escrito à mão não tem coordenadas (não aparece no mapa).
        if (name != null && mounted) {
          setState(() {
            _placeName = name;
            _location = null;
          });
        }
      case LocationChoice.remove:
        setState(() {
          _location = null;
          _placeName = null;
        });
    }
  }

  /// A disciplina vem do projeto: explica isso e deixa abrir o Editar projeto.
  Future<void> _showDiscipline() async {
    final project = widget.diaryController.projectNamed(_project);
    if (project == null) return;
    final change = await showDisciplineInfoSheet(
      context,
      discipline: _disciplineLabel,
      project: project.name,
      canChange: widget.diaryController.canEditProject(project),
    );
    if (!change || !mounted) return;
    final updated = await Navigator.pushNamed(context, AppRoutes.editProject,
        arguments: project);
    // O nome do projeto também pode ter mudado no Editar projeto.
    if (updated is Project && mounted) setState(() => _project = updated.name);
  }

  Future<void> _useGps() async {
    if (!widget.settingsController.locationEnabled) {
      await showAlert(
        context,
        title: 'Localização desligada',
        message:
            'Ativa a localização no Perfil, em Privacidade e permissões, para juntar o local ao registo.',
      );
      return;
    }

    setState(() => _isLocating = true);
    try {
      final location = await widget.diaryController.currentLocation();
      // As coordenadas novas substituem um local escrito à mão.
      if (mounted) {
        setState(() {
          _location = location;
          _placeName = null;
        });
      }
      // Em vez das coordenadas, mostra-se e guarda-se o nome do sítio.
      final name = await widget.diaryController
          .placeNameFor(location.latitude, location.longitude);
      if (mounted && name != null) setState(() => _placeName = name);
    } on AppException catch (error) {
      if (mounted) await showErrorAlert(context, error);
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  /// O nome do sítio ou, se não foi possível saber o nome, as coordenadas do GPS.
  String? get _locationLabel {
    if (_placeName != null) return _placeName;
    final location = _location;
    if (location == null) return null;
    return '${location.latitude.toStringAsFixed(5)}, ${location.longitude.toStringAsFixed(5)}';
  }

  List<String> _parseTags() {
    return _tagsController.text
        .split(RegExp(r'[\s,]+'))
        .map((tag) => tag.replaceAll('#', '').trim())
        .where((tag) => tag.isNotEmpty)
        .toList();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      showInvalidFormAlert(context);
      return;
    }

    setState(() => _isSaving = true);
    try {
      final entryToEdit = widget.entryToEdit;
      if (entryToEdit != null) {
        await widget.diaryController.updateEntry(
          entryToEdit,
          title: _titleController.text,
          text: _textController.text,
          project: _project,
          visibility: _visibility,
          tags: _parseTags(),
          location: _locationLabel,
          latitude: _location?.latitude,
          longitude: _location?.longitude,
          photos: _photos,
          removedPhotoIds: _removedPhotoIds.toList(),
          video: _video,
          audio: _audio,
          removeVideo: _removeVideo && _video == null,
          removeAudio: _removeAudio && _audio == null,
        );
        if (!mounted) return;
        showMessage(context, 'Registo atualizado.');
        Navigator.pop(context);
      } else {
        final entry = await widget.diaryController.addEntry(
          title: _titleController.text,
          text: _textController.text,
          project: _project,
          visibility: _visibility,
          tags: _parseTags(),
          location: _locationLabel,
          latitude: _location?.latitude,
          longitude: _location?.longitude,
          photos: _photos,
          video: _video,
          audio: _audio,
        );
        if (!mounted) return;
        showMessage(context, 'Registo guardado.');
        Navigator.pushReplacementNamed(context, AppRoutes.entryDetail,
            arguments: entry);
      }
    } on AppException catch (error) {
      if (mounted) await showErrorAlert(context, error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              _TopBar(
                title: _isEditing ? 'Editar registo' : 'Novo registo',
                isSaving: _isSaving,
                onBack: () => Navigator.maybePop(context),
                onSave: _save,
              ),
              Expanded(
                child: Form(
                  key: _formKey,
                  autovalidateMode: _autovalidate,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                    children: [
                      AppTextField(
                        label: 'Título',
                        hint: 'Ex.: Derivadas: regra da cadeia',
                        controller: _titleController,
                        isRequired: true,
                        textStyle: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.white),
                        validator: (value) => Validators.requiredField(
                            value, 'Dá um título ao registo'),
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'O que aprendeste hoje?',
                        hint:
                            'Escreve o que percebeste, as dúvidas ou o próximo passo.',
                        controller: _textController,
                        maxLines: 4,
                        isRequired: true,
                        validator: (value) => Validators.requiredField(
                            value, 'Escreve o que aprendeste'),
                      ),
                      const SizedBox(height: 16),
                      AttachmentButtons(
                        selected: {
                          if (_photoImages.isNotEmpty) AttachmentType.photo,
                          if (_hasVideo) AttachmentType.video,
                          if (_hasAudio) AttachmentType.audio,
                          if (_locationLabel != null) AttachmentType.location,
                        },
                        loading: _isLocating ? AttachmentType.location : null,
                        onTap: _selectAttachment,
                      ),
                      if (_hasVideo) ...[
                        const SizedBox(height: 12),
                        MediaPreview(
                          isVideo: true,
                          label: _video != null
                              ? 'Vídeo gravado · ${_video!.sizeLabel}'
                              : 'Vídeo guardado',
                          onRemove: () => _removeMedia(AttachmentType.video),
                        ),
                      ],
                      if (_hasAudio) ...[
                        const SizedBox(height: 12),
                        MediaPreview(
                          isVideo: false,
                          label: _audio != null
                              ? 'Áudio gravado · ${_audio!.sizeLabel}'
                              : 'Áudio guardado',
                          onRemove: () => _removeMedia(AttachmentType.audio),
                        ),
                      ],
                      if (_photoImages.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        PhotoStrip(
                            images: _photoImages, onRemove: _removePhoto),
                      ],
                      const SizedBox(height: 16),
                      EntryOptionsCard(
                        location: _isLocating
                            ? 'A obter posição…'
                            : _locationLabel ?? 'Sem local',
                        discipline: _disciplineLabel,
                        project: _project.isEmpty ? 'Sem projetos' : _project,
                        projects: widget.diaryController.projectNames,
                        onProjectChanged: (project) =>
                            setState(() => _project = project),
                        onLocationTap: _isLocating ? null : _chooseLocation,
                        onDisciplineTap:
                            _project.isEmpty ? null : _showDiscipline,
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'Tags',
                        hint: '#derivadas #cálculo',
                        icon: Icons.tag_rounded,
                        controller: _tagsController,
                      ),
                      const SizedBox(height: 18),
                      VisibilitySelector(
                        selected: _visibility,
                        onChanged: (visibility) =>
                            setState(() => _visibility = visibility),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar(
      {required this.title,
      required this.isSaving,
      required this.onBack,
      required this.onSave});

  final String title;
  final bool isSaving;
  final VoidCallback onBack;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 20, 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.surfaceBorder)),
      ),
      child: Row(
        children: [
          RoundIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: 'Voltar',
              onPressed: onBack),
          Expanded(
            child: Center(
              child: ScreenTitle(
                title,
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Colors.white),
              ),
            ),
          ),
          GradientButton(
              label: 'Guardar',
              height: 40,
              expand: false,
              isLoading: isSaving,
              onPressed: onSave),
        ],
      ),
    );
  }
}
