import 'dart:async';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../models/entry.dart';
import '../models/media_file.dart';
import '../utils/app_colors.dart';
import 'app_text.dart';
import 'gradient_button.dart';

/// Abre a folha para gravar um áudio e devolve o ficheiro gravado (ou null).
Future<MediaFile?> showAudioRecorder(BuildContext context) {
  return showModalBottomSheet<MediaFile>(
    context: context,
    backgroundColor: AppColors.surface,
    isDismissible: false,
    builder: (_) => const _AudioRecorderSheet(),
  );
}

class _AudioRecorderSheet extends StatefulWidget {
  const _AudioRecorderSheet();

  @override
  State<_AudioRecorderSheet> createState() => _AudioRecorderSheetState();
}

class _AudioRecorderSheetState extends State<_AudioRecorderSheet> {
  static const int _maxSeconds = 120;

  final _recorder = AudioRecorder();
  Timer? _timer;
  int _seconds = 0;
  bool _isRecording = false;
  String? _error;

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (!await _recorder.hasPermission()) {
      if (!mounted) return;
      setState(() => _error = 'Sem autorização para usar o microfone.');
      return;
    }
    final folder = await getTemporaryDirectory();
    await _recorder.start(const RecordConfig(),
        path: '${folder.path}/myday_audio.m4a');
    if (!mounted) return;
    setState(() {
      _isRecording = true;
      _seconds = 0;
      _error = null;
    });
    // Conta o tempo e pára sozinho ao fim de 2 minutos.
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _seconds++);
      if (_seconds >= _maxSeconds) _stop();
    });
  }

  Future<void> _stop() async {
    _timer?.cancel();
    final path = await _recorder.stop();
    if (!mounted) return;
    if (path == null) {
      setState(() {
        _isRecording = false;
        _error = 'Não foi possível gravar. Tenta outra vez.';
      });
      return;
    }
    final bytes = await XFile(path).readAsBytes();
    if (!mounted) return;
    Navigator.pop(context,
        MediaFile(type: AttachmentType.audio, bytes: bytes, extension: 'm4a'));
  }

  Future<void> _cancel() async {
    _timer?.cancel();
    if (_isRecording) await _recorder.cancel();
    if (mounted) Navigator.pop(context);
  }

  String get _time {
    final minutes = _seconds ~/ 60;
    final seconds = (_seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppText('Gravar áudio',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 20),
            Icon(
              Icons.mic_rounded,
              size: 56,
              color: _isRecording ? AppColors.error : AppColors.textMuted,
            ),
            const SizedBox(height: 8),
            AppText(
              _isRecording ? 'A gravar… $_time' : 'Máximo de 2 minutos',
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              AppText(_error!, style: const TextStyle(color: AppColors.error)),
            ],
            const SizedBox(height: 20),
            GradientButton(
              label: _isRecording ? 'Parar e guardar' : 'Começar a gravar',
              onPressed: _isRecording ? _stop : _start,
            ),
            TextButton(onPressed: _cancel, child: const AppText('Cancelar')),
          ],
        ),
      ),
    );
  }
}
