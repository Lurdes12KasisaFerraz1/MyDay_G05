import 'package:flutter/material.dart';

import '../data/api_config.dart';
import '../models/subject.dart';
import 'app_colors.dart';

class AppImages {
  AppImages._();

  /// Imagem de um registo: uma das imagens da app (assets/...) ou uma
  /// fotografia guardada na API (/uploads/notas/...).
  static ImageProvider provider(String path) {
    if (path.startsWith('assets/')) return AssetImage(path);
    return NetworkImage(
        path.startsWith('http') ? path : '${ApiConfig.baseUrl}$path');
  }

  /// Mostrado quando uma imagem não carrega (em vez do X vermelho do Flutter).
  /// Usa-se como errorBuilder: Image.asset(..., errorBuilder: AppImages.fallback).
  static Widget fallback(
      BuildContext context, Object error, StackTrace? stackTrace) {
    return const ColoredBox(
      color: AppColors.surface,
      child: Center(
          child: Icon(Icons.image_outlined,
              color: AppColors.textSubtle, size: 32)),
    );
  }

  static const String logoIcon = 'assets/icons/logo_icon.png';
  static const String logoWordmark = 'assets/icons/logo_wordmark.png';
  static const String logoFull = 'assets/icons/logo_full.png';

  static const String welcome = 'assets/images/welcome.jpg';
  static const String login = 'assets/images/login.jpg';
  static const String signup = 'assets/images/signup.jpg';

  static const String derivatives = 'assets/images/derivatives.jpg';
  static const String databases = 'assets/images/databases.jpg';
  static const String mobileApp = 'assets/images/mobile_app.jpg';
  static const String developer = 'assets/images/developer.jpg';
  static const String chemistryLab = 'assets/images/chemistry_lab.jpg';
  static const String classroom = 'assets/images/classroom.jpg';

  /// Fotografias que o estudante pode escolher para um registo, por categoria.
  static const Map<ImageCategory, List<String>> byCategory = {
    ImageCategory.mathematics: [derivatives],
    ImageCategory.databases: [databases],
    ImageCategory.programming: [developer, mobileApp],
    ImageCategory.chemistry: [chemistryLab],
    ImageCategory.study: [classroom, welcome, login, signup],
  };

  /// Todas as imagens que podem ser capa de um projeto.
  static const List<String> covers = [
    derivatives,
    databases,
    mobileApp,
    developer,
    chemistryLab,
    classroom,
    welcome,
    login,
    signup,
  ];

  /// Capa para um projeto que ainda não usa nenhuma das [usedCovers]: primeiro a
  /// imagem da disciplina, depois as outras. Se já estiverem todas usadas,
  /// fica a da disciplina.
  static String coverNotIn(Subject subject, Iterable<String> usedCovers) {
    final options = [forSubject(subject), ...covers];
    for (final image in options) {
      if (!usedCovers.contains(image)) return image;
    }
    return forSubject(subject);
  }

  /// Imagem da disciplina (capa por omissão dos projetos).
  static String forSubject(Subject subject) {
    return switch (subject) {
      Subject.mathematics => derivatives,
      Subject.databases => databases,
      Subject.mobile => mobileApp,
      Subject.chemistry => chemistryLab,
      Subject.biology => classroom,
      Subject.design => welcome,
      Subject.none => developer,
    };
  }
}

enum ImageCategory {
  mathematics('Matemática'),
  databases('Bases de Dados'),
  programming('Programação'),
  chemistry('Química'),
  study('Estudo');

  const ImageCategory(this.label);

  final String label;
}
