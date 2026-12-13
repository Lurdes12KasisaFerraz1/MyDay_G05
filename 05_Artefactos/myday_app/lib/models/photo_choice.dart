import 'dart:typed_data';

/// Fotografia escolhida para um registo: uma imagem da app ou uma foto do telemóvel.
class PhotoChoice {
  const PhotoChoice.asset(String this.assetPath)
      : bytes = null,
        extension = null;
  const PhotoChoice.device(Uint8List this.bytes, String this.extension)
      : assetPath = null;

  final String? assetPath;
  final Uint8List? bytes;

  /// Extensão do ficheiro (jpg, png...), para a API o guardar.
  final String? extension;
}
