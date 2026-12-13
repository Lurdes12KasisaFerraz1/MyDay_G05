import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/community_controller.dart';
import '../models/user.dart';
import '../utils/app_colors.dart';
import '../utils/app_exception.dart';
import '../utils/app_routes.dart';
import '../utils/app_theme.dart';
import '../utils/messages.dart';
import '../utils/translations.dart';
import '../widgets/app_background.dart';
import '../widgets/app_text.dart';
import '../widgets/gradient_button.dart';
import '../widgets/person_avatar.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/status_views.dart';

/// Perfil de outra pessoa, aberto ao ler o código QR dela: foto, curso,
/// contadores e os botões Seguir e Enviar mensagem.
class PersonScreen extends StatefulWidget {
  const PersonScreen({
    super.key,
    required this.userId,
    required this.communityController,
    required this.authController,
  });

  final int userId;
  final CommunityController communityController;
  final AuthController authController;

  @override
  State<PersonScreen> createState() => _PersonScreenState();
}

class _PersonScreenState extends State<PersonScreen> {
  User? _person;
  String? _error;
  bool _isSaving = false;

  bool get _isMe => widget.authController.currentUser?.id == widget.userId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final person = await widget.communityController.loadPerson(widget.userId);
      if (mounted) setState(() => _person = person);
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _toggleFollow() async {
    final person = _person;
    if (person == null) return;
    setState(() => _isSaving = true);
    try {
      final updated = await widget.communityController
          .changeFollowing(person, !person.iFollow);
      if (!mounted) return;
      setState(() => _person = updated);
      final text =
          updated.iFollow ? 'Agora segues {}.' : 'Deixaste de seguir {}.';
      showMessage(context, tr(text, [updated.firstName]));
    } on AppException catch (error) {
      if (mounted) await showErrorAlert(context, error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final person = _person;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: RoundIconButton(
                  icon: Icons.chevron_left_rounded,
                  tooltip: 'Voltar',
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              Expanded(
                child: _error != null
                    ? ErrorView(message: _error!, onRetry: _load)
                    : person == null
                        ? const LoadingView()
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                            children: [
                              Center(
                                  child: PersonAvatar.user(person, radius: 52)),
                              const SizedBox(height: 14),
                              AppText(
                                person.name,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white),
                              ),
                              const SizedBox(height: 4),
                              AppText(
                                person.course,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 14, color: AppColors.textMuted),
                              ),
                              if (person.followsMe && !_isMe) ...[
                                const SizedBox(height: 8),
                                const AppText(
                                  'Segue-te',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.gold),
                                ),
                              ],
                              const SizedBox(height: 20),
                              _PersonStats(person: person),
                              const SizedBox(height: 20),
                              if (_isMe)
                                const AppText(
                                  'Este é o teu próprio código QR.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontSize: 15, color: AppColors.textMuted),
                                )
                              else ...[
                                GradientButton(
                                  label: person.iFollow
                                      ? 'Deixar de seguir'
                                      : 'Seguir',
                                  icon: person.iFollow
                                      ? Icons.person_remove_outlined
                                      : Icons.person_add_alt_1_outlined,
                                  isLoading: _isSaving,
                                  onPressed: _toggleFollow,
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: () => Navigator.pushNamed(
                                      context, AppRoutes.chat,
                                      arguments: person),
                                  icon: const Icon(
                                      Icons.chat_bubble_outline_rounded),
                                  label: const AppText('Enviar mensagem'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size.fromHeight(52),
                                    side: const BorderSide(
                                        color: AppColors.glassBorder),
                                  ),
                                ),
                              ],
                            ],
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Registos, seguidores e a seguir da pessoa.
class _PersonStats extends StatelessWidget {
  const _PersonStats({required this.person});

  final User person;

  @override
  Widget build(BuildContext context) {
    Widget stat(int value, String label) {
      return Expanded(
        child: Column(
          children: [
            AppText('$value',
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
            const SizedBox(height: 2),
            AppText(label,
                style:
                    const TextStyle(fontSize: 13, color: AppColors.textMuted)),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: AppTheme.card(),
      child: Row(
        children: [
          stat(person.entriesCount, 'Registos'),
          stat(person.followers, 'Seguidores'),
          stat(person.following, 'A seguir'),
        ],
      ),
    );
  }
}
