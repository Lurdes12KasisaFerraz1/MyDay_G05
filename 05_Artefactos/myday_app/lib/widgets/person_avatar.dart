import 'package:flutter/material.dart';

import '../data/api_config.dart';
import '../models/user.dart';
import 'app_text.dart';

/// Foto de uma pessoa: a foto da API, uma imagem da app ou, sem nenhuma das
/// duas, as iniciais do nome num círculo.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.assetPath,
    this.radius = 20,
  });

  PersonAvatar.user(User user, {super.key, this.radius = 20})
      : name = user.name,
        photoUrl = user.photoUrl,
        assetPath = user.avatarPath;

  final String name;
  final String? photoUrl;
  final String? assetPath;
  final double radius;

  /// Cores para as iniciais, escolhidas pelo nome (sempre a mesma por pessoa).
  static const List<Color> _colors = [
    Color(0xFF3A93FF),
    Color(0xFF7C5CFF),
    Color(0xFF14B8A6),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF22C55E),
  ];

  /// Cor de uma pessoa (a mesma das iniciais). Usa-se também no nome dela
  /// nas conversas de grupo, como no WhatsApp.
  static Color colorFor(String name) {
    return _colors[name.codeUnits.fold<int>(0, (total, unit) => total + unit) %
        _colors.length];
  }

  static String initialsOf(String name) =>
      User(name: name, email: '', course: '').initials;

  ImageProvider? get _image {
    final url = photoUrl;
    if (url != null && url.isNotEmpty) {
      return NetworkImage(
          url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url');
    }
    final asset = assetPath;
    if (asset != null && asset.isNotEmpty) return AssetImage(asset);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    final color = colorFor(name);

    return Semantics(
      label: name,
      image: true,
      child: CircleAvatar(
        radius: radius,
        backgroundColor: color,
        foregroundImage: image,
        // Se a foto não carregar, ficam as iniciais por baixo.
        onForegroundImageError: image == null ? null : (error, stackTrace) {},
        child: AppText(
          initialsOf(name),
          style: TextStyle(
            fontSize: radius * 0.72,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
