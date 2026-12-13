import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/translations.dart';
import 'app_text.dart';

class _NavItem {
  const _NavItem(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Barra de navegação inferior. O separador ativo fica num botão azul.
/// Quando [onCreateEntry] é indicado, aparece o botão "+" ao centro.
class BottomNavBar extends StatelessWidget {
  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.onCreateEntry,
    this.isGuest = false,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback? onCreateEntry;

  /// O convidado vê "Explorar" no lugar de "Comunidade".
  final bool isGuest;

  List<_NavItem> get _items => [
        const _NavItem('Diário', Icons.book_outlined),
        const _NavItem('Projetos', Icons.folder_outlined),
        // Como no mockup, o convidado vê "Explorar" com o mesmo ícone.
        _NavItem(
            isGuest ? 'Explorar' : 'Comunidade', Icons.people_outline_rounded),
        const _NavItem('Perfil', Icons.person_outline_rounded),
      ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xF2141519),
        border: Border(top: BorderSide(color: AppColors.surfaceBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (final (i, item) in _items.indexed) ...[
                if (i == 2 && onCreateEntry != null)
                  _CreateButton(onPressed: onCreateEntry!),
                _NavButton(
                  item: item,
                  isActive: i == currentIndex,
                  onTap: () => onTap(i),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CreateButton extends StatelessWidget {
  const _CreateButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppColors.primaryGradient,
        boxShadow: AppColors.primaryGlow,
      ),
      child: IconButton(
        tooltip: tr('Novo registo'),
        icon: const Icon(Icons.add_rounded, color: Colors.white, size: 26),
        onPressed: onPressed,
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton(
      {required this.item, required this.isActive, required this.onTap});

  final _NavItem item;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? Colors.white : AppColors.textSubtle;

    return Semantics(
      selected: isActive,
      button: true,
      label: tr(item.label),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: const BoxConstraints(minWidth: 72),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            gradient: isActive ? AppColors.primaryGradient : null,
            borderRadius: BorderRadius.circular(16),
            boxShadow: isActive ? AppColors.primaryGlow : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(item.icon, size: 24, color: color),
              const SizedBox(height: 3),
              AppText(
                item.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
