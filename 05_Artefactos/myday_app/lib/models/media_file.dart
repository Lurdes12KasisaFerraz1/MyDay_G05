import 'dart:typed_data';

import 'entry.dart';

/// Vídeo ou áudio gravado para um registo, ainda por enviar para a API.
class MediaFile {
  const MediaFile(
      {required this.type, required this.bytes, required this.extension});

  /// AttachmentType.video ou AttachmentType.audio.
  final AttachmentType type;
  final Uint8List bytes;

  /// Extensão do ficheiro (mp4, m4a...), para a API o guardar.
  final String extension;

  /// Tipo como a API o espera (fic_tipo).
  String get apiType => type == AttachmentType.video ? 'video' : 'audio';

  /// Tamanho para mostrar no ecrã, por exemplo "2,4 MB".
  String get sizeLabel {
    final megabytes = bytes.length / (1024 * 1024);
    if (megabytes < 1) return '${(bytes.length / 1024).round()} KB';
    return '${megabytes.toStringAsFixed(1).replaceAll('.', ',')} MB';
  }
}
