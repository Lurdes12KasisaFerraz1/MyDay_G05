import 'package:flutter/material.dart';

import '../models/entry_visibility.dart';
import '../models/subject.dart';
import '../utils/app_colors.dart';
import 'app_text.dart';

/// Etiqueta colorida com o nome da disciplina.
class SubjectChip extends StatelessWidget {
  const SubjectChip({super.key, required this.subject});

  final Subject subject;

  static const Map<Subject, (Color, Color)> _colors = {
    Subject.mathematics: (Color(0x294DA3FF), Color(0xFF7DB8FF)),
    Subject.databases: (Color(0x2EA78BFA), Color(0xFFC4B5FD)),
    Subject.mobile: (Color(0x292DD4BF), Color(0xFF5EEAD4)),
    Subject.chemistry: (Color(0x29F2B33D), Color(0xFFF2C86B)),
    Subject.biology: (Color(0x2934D399), Color(0xFF86EFAC)),
    Subject.design: (Color(0x29F472B6), Color(0xFFF9A8D4)),
    Subject.none: (AppColors.glass, AppColors.textMuted),
  };

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = _colors[subject]!;
    return _Pill(
        label: subject.label, background: background, foreground: foreground);
  }
}

/// Indica quem pode ver um registo, projeto ou publicação.
class VisibilityBadge extends StatelessWidget {
  const VisibilityBadge({
    super.key,
    required this.visibility,
    this.onImage = false,
    this.showIcon = true,
    this.highlightPublic = false,
    this.large = false,
  });

  final EntryVisibility visibility;

  /// Quando a etiqueta fica por cima de uma fotografia precisa de fundo opaco.
  final bool onImage;

  /// Nos cartões de projeto e nas publicações o mockup não mostra o ícone.
  final bool showIcon;

  /// "Público" a azul: projetos de outras pessoas e o Explorar do convidado.
  final bool highlightPublic;

  /// Etiqueta maior, no canto das publicações.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final icon = switch (visibility) {
      EntryVisibility.private => Icons.lock_outline_rounded,
      EntryVisibility.friends => Icons.people_outline_rounded,
      EntryVisibility.public => Icons.public_rounded,
    };
    final isFriends = visibility == EntryVisibility.friends;
    final isPublic = visibility == EntryVisibility.public;

    final highlighted = isPublic && highlightPublic;
    final Color background;
    if (highlighted) {
      background = AppColors.primary;
    } else if (onImage) {
      background = const Color(0xB80B0B0E);
    } else {
      background = isFriends ? const Color(0x1F5EEAD4) : AppColors.glass;
    }
    final foreground = isFriends && !onImage
        ? const Color(0xFF5EEAD4)
        : AppColors.textSecondary;

    return _Pill(
      label: visibility.label,
      icon: showIcon ? icon : null,
      background: background,
      foreground: onImage || highlighted ? Colors.white : foreground,
      large: large,
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
    this.large = false,
  });

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: large
          ? const EdgeInsets.symmetric(horizontal: 16, vertical: 5)
          : const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
          color: background, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: foreground),
            const SizedBox(width: 4),
          ],
          AppText(
            label,
            style: TextStyle(
                fontSize: large ? 13 : 11,
                fontWeight: FontWeight.w700,
                color: foreground),
          ),
        ],
      ),
    );
  }
}
