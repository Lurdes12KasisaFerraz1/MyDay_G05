import 'dart:async';

import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/community_controller.dart';
import '../controllers/diary_controller.dart';
import '../controllers/message_controller.dart';
import '../controllers/notification_controller.dart';
import '../controllers/project_controller.dart';
import '../controllers/settings_controller.dart';
import '../utils/app_exception.dart';
import '../utils/app_routes.dart';
import '../utils/messages.dart';
import '../widgets/app_background.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/group_widgets.dart';
import '../widgets/guest_prompt.dart';
import 'community_screen.dart';
import 'diary_screen.dart';
import 'profile_screen.dart';
import 'projects_screen.dart';

/// Ecrã principal com a barra de navegação e os quatro separadores.
class MainScreen extends StatefulWidget {
  const MainScreen({
    super.key,
    required this.initialTab,
    required this.authController,
    required this.diaryController,
    required this.projectController,
    required this.communityController,
    required this.messageController,
    required this.notificationController,
    required this.settingsController,
  });

  final int initialTab;
  final AuthController authController;
  final DiaryController diaryController;
  final ProjectController projectController;
  final CommunityController communityController;
  final MessageController messageController;
  final NotificationController notificationController;
  final SettingsController settingsController;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  static const int _diaryTab = 0;
  static const int _projectsTab = 1;
  static const int _communityTab = 2;

  bool get _isGuest => widget.authController.isGuest;

  /// O convidado começa (e fica) no separador Explorar.
  int get _homeTab => _isGuest ? _communityTab : _diaryTab;

  late int _currentTab = _isGuest ? _communityTab : widget.initialTab;

  /// Procura mensagens novas de 30 em 30 segundos, para o aviso e as
  /// notificações aparecerem sem sair da app.
  Timer? _messagesTimer;

  @override
  void initState() {
    super.initState();
    _loadFromApi();
    _messagesTimer =
        Timer.periodic(const Duration(seconds: 30), (_) => _refreshMessages());
  }

  /// Mensagens privadas e das conversas dos meus grupos.
  Future<void> _refreshMessages() async {
    await widget.messageController.refresh();
    await widget.messageController.refreshGroups(
        [for (final group in widget.projectController.myGroups) group.id]);
  }

  @override
  void dispose() {
    _messagesTimer?.cancel();
    super.dispose();
  }

  /// Os projetos primeiro: o diário precisa deles para criar notas.
  Future<void> _loadFromApi() async {
    await widget.projectController.load();
    await Future.wait([
      widget.diaryController.load(),
      widget.communityController.load(),
      widget.messageController.load(),
      widget.authController.refreshProfile(),
    ]);
    await _refreshMessages();
  }

  /// "Participar" no desafio: inscreve na base de dados e abre um registo
  /// novo para a resposta. Quem já participa ("A participar") vai direto ao registo.
  /// Cria um grupo novo e abre-o, para o dono juntar os membros.
  Future<void> _createGroup() async {
    if (!await ensureAccount(
        context, widget.authController, 'criar um grupo')) {
      return;
    }
    if (!mounted) return;
    final data = await showNewGroupSheet(context);
    if (data == null || !mounted) return;
    try {
      final group = await widget.projectController
          .createGroup(name: data.name, description: data.description);
      await widget.communityController.load();
      if (!mounted) return;
      showMessage(context, 'Grupo criado. Já podes adicionar membros.');
      await Navigator.pushNamed(context, AppRoutes.groupDetail,
          arguments: group);
      await widget.communityController.load();
    } on AppException catch (error) {
      if (mounted) await showErrorAlert(context, error);
    }
  }

  Future<void> _participate() async {
    final hasAccount = await ensureAccount(
        context, widget.authController, 'participar nos desafios');
    if (!hasAccount || !mounted) return;
    try {
      await widget.communityController.joinChallenge();
    } on AppException catch (error) {
      if (mounted) await showErrorAlert(context, error);
      return;
    }
    if (mounted) Navigator.pushNamed(context, AppRoutes.newEntry);
  }

  Future<void> _openNewEntry() async {
    final hasAccount =
        await ensureAccount(context, widget.authController, 'guardar registos');
    if (!hasAccount || !mounted) return;
    Navigator.pushNamed(context, AppRoutes.newEntry);
  }

  Future<void> _openNewProject() async {
    final hasAccount =
        await ensureAccount(context, widget.authController, 'criar projetos');
    if (!hasAccount || !mounted) return;
    Navigator.pushNamed(context, AppRoutes.newProject);
  }

  Future<void> _openMessages() async {
    final hasAccount =
        await ensureAccount(context, widget.authController, 'enviar mensagens');
    if (!hasAccount || !mounted) return;
    Navigator.pushNamed(context, AppRoutes.messages);
  }

  void _backToDiary() => setState(() => _currentTab = _homeTab);

  /// O convidado pode usar o Explorar e ver os projetos públicos; o Diário
  /// e o Perfil pedem conta.
  Future<void> _selectTab(int index) async {
    if (_isGuest && index != _communityTab && index != _projectsTab) {
      const actions = ['ter o teu diário', 'criar projetos', '', 'ter perfil'];
      await ensureAccount(context, widget.authController, actions[index]);
      return;
    }
    setState(() => _currentTab = index);
  }

  @override
  Widget build(BuildContext context) {
    // O botão "voltar" do sistema regressa primeiro ao Diário antes de sair.
    return PopScope(
      canPop: _currentTab == _homeTab,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backToDiary();
      },
      child: _buildScaffold(),
    );
  }

  Widget _buildScaffold() {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _currentTab,
            children: [
              DiaryScreen(
                diaryController: widget.diaryController,
                authController: widget.authController,
                notificationController: widget.notificationController,
              ),
              ProjectsScreen(
                isGuest: _isGuest,
                projectController: widget.projectController,
                diaryController: widget.diaryController,
                onBack: _backToDiary,
                onNewProject: _openNewProject,
              ),
              CommunityScreen(
                isGuest: _isGuest,
                currentUser: widget.authController.currentUser,
                onCreateAccount: () =>
                    Navigator.pushNamed(context, AppRoutes.signup),
                communityController: widget.communityController,
                onBack: _backToDiary,
                onParticipate: _participate,
                requireAccount: (action) =>
                    ensureAccount(context, widget.authController, action),
                messageController: widget.messageController,
                onOpenMessages: _openMessages,
                onCreateGroup: _createGroup,
              ),
              ProfileScreen(
                authController: widget.authController,
                diaryController: widget.diaryController,
                settingsController: widget.settingsController,
                onBack: _backToDiary,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentTab,
        isGuest: _isGuest,
        onTap: _selectTab,
        // Como no mockup, o "+" está sempre na barra.
        onCreateEntry: _openNewEntry,
      ),
    );
  }
}
