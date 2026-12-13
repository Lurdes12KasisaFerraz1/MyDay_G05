import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'controllers/admin_controller.dart';
import 'controllers/auth_controller.dart';
import 'controllers/community_controller.dart';
import 'controllers/diary_controller.dart';
import 'controllers/message_controller.dart';
import 'controllers/notification_controller.dart';
import 'controllers/project_controller.dart';
import 'controllers/settings_controller.dart';
import 'data/location_service.dart';
import 'data/myday_api.dart';
import 'models/entry.dart';
import 'models/people_list.dart';
import 'models/project.dart';
import 'models/study_group.dart';
import 'models/user.dart';
import 'screens/admin_screen.dart';
import 'screens/calendar_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/entry_detail_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/group_chat_screen.dart';
import 'screens/group_detail_screen.dart';
import 'screens/groups_screen.dart';
import 'screens/language_screen.dart';
import 'screens/login_screen.dart';
import 'screens/main_screen.dart';
import 'screens/map_screen.dart';
import 'screens/messages_screen.dart';
import 'screens/new_entry_screen.dart';
import 'screens/new_project_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/people_screen.dart';
import 'screens/person_screen.dart';
import 'screens/project_detail_screen.dart';
import 'screens/scan_qr_screen.dart';
import 'screens/search_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/welcome_screen.dart';
import 'utils/app_routes.dart';
import 'utils/app_theme.dart';
import 'utils/messages.dart';

class MyDayApp extends StatefulWidget {
  const MyDayApp({super.key});

  @override
  State<MyDayApp> createState() => _MyDayAppState();
}

class _MyDayAppState extends State<MyDayApp> {
  final MyDayApi _api = MyDayApi();

  /// Para abrir o ecrã Entrar quando a sessão termina sozinha (token expirado),
  /// esteja a app em que ecrã estiver.
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  late final AuthController _authController = AuthController(_api);
  late final AdminController _adminController =
      AdminController(_api, _authController);
  late final ProjectController _projectController = ProjectController(_api);
  late final DiaryController _diaryController =
      DiaryController(_api, LocationService(), _projectController);
  late final CommunityController _communityController =
      CommunityController(_api);
  late final MessageController _messageController =
      MessageController(_api, _authController);
  late final NotificationController _notificationController =
      NotificationController(
    _communityController,
    _authController,
    _diaryController,
    _messageController,
    _projectController,
    _settingsController,
  );
  final SettingsController _settingsController = SettingsController();

  /// Língua em que os ecrãs estão desenhados neste momento.
  AppLanguage _shownLanguage = AppLanguage.pt;

  /// Conta e foto de perfil da sessão, para saber quando a foto muda.
  int? _sessionUserId;
  String? _sessionPhotoUrl;

  @override
  void initState() {
    super.initState();
    _settingsController.load();
    _authController.addListener(_onAuthChanged);
    _settingsController.addListener(_onSettingsChanged);
  }

  /// Quando a língua muda, todos os ecrãs abertos (também os que estão por
  /// baixo do atual) voltam a ser desenhados, já com os textos traduzidos.
  void _onSettingsChanged() {
    if (_settingsController.language == _shownLanguage) return;
    _shownLanguage = _settingsController.language;
    _redrawAllScreens();
  }

  /// Volta a desenhar todos os ecrãs abertos, também os que estão por baixo do atual.
  void _redrawAllScreens() {
    void redraw(Element element) {
      element.markNeedsBuild();
      element.visitChildren(redraw);
    }

    (context as Element).visitChildren(redraw);
  }

  /// A foto de perfil mudou: volta a pedir à API tudo o que mostra fotos
  /// (publicações, grupos e membros, conversas, registos e contas do admin),
  /// para a foto nova aparecer em toda a app, e desenha os ecrãs outra vez.
  Future<void> _refreshAfterPhotoChange() async {
    final groupIds = [
      for (final group in _projectController.myGroups) group.id
    ];
    await Future.wait([
      _communityController.load(),
      _projectController.load(),
      _diaryController.load(),
      _messageController.refresh(),
      _messageController.refreshGroups(groupIds),
      if (_authController.isAdmin) _adminController.load(),
    ]);
    if (mounted) _redrawAllScreens();
  }

  /// A API disse que a sessão terminou (o token dura 8 horas): volta ao
  /// Entrar e explica porquê.
  void _openLoginAfterExpiredSession() {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;
    navigator.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final overlayContext = _navigatorKey.currentState?.overlay?.context;
      if (overlayContext == null) return;
      showAlert(
        overlayContext,
        title: 'Sessão terminada',
        message: 'A sessão terminou. Entra outra vez.',
      );
    });
  }

  /// Os projetos e o diário precisam de saber quem entrou (o dono dos projetos).
  void _onAuthChanged() {
    if (_authController.takeSessionExpired()) _openLoginAfterExpiredSession();
    final user = _authController.currentUser;
    _projectController.setUser(user);
    if (!_authController.isLoggedIn) {
      _adminController.clear();
      _communityController.reset();
      _messageController.clear();
    }

    // A mesma pessoa continua com a sessão, mas a foto é outra.
    if (user != null &&
        user.id != null &&
        user.id == _sessionUserId &&
        user.photoUrl != _sessionPhotoUrl) {
      _refreshAfterPhotoChange();
    }
    _sessionUserId = user?.id;
    _sessionPhotoUrl = user?.photoUrl;
  }

  @override
  void dispose() {
    _authController.removeListener(_onAuthChanged);
    _settingsController.removeListener(_onSettingsChanged);
    // Primeiro o das notificações, porque está a ouvir os outros controladores.
    _notificationController.dispose();
    _adminController.dispose();
    _authController.dispose();
    _diaryController.dispose();
    _projectController.dispose();
    _communityController.dispose();
    _messageController.dispose();
    _settingsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MyDay',
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      // No Chrome também se arrasta com o rato (fotos, listas), como no telemóvel.
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: {
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
          PointerDeviceKind.trackpad,
          PointerDeviceKind.stylus
        },
      ),
      initialRoute: AppRoutes.splash,
      onGenerateRoute: _onGenerateRoute,
    );
  }

  Route<void> _onGenerateRoute(RouteSettings settings) {
    final Widget page = switch (settings.name) {
      AppRoutes.welcome => WelcomeScreen(
          authController: _authController,
          settingsController: _settingsController),
      AppRoutes.language => LanguageScreen(
          settingsController: _settingsController,
          // Aberto no Perfil (com sessão): mostra a barra de navegação, como no mockup.
          showNavBar: settings.arguments == true,
        ),
      AppRoutes.admin => AdminScreen(
          adminController: _adminController, authController: _authController),
      AppRoutes.login => LoginScreen(authController: _authController),
      AppRoutes.signup => SignupScreen(authController: _authController),
      AppRoutes.forgotPassword =>
        ForgotPasswordScreen(authController: _authController),
      AppRoutes.home => MainScreen(
          initialTab: settings.arguments as int? ?? 0,
          authController: _authController,
          diaryController: _diaryController,
          projectController: _projectController,
          communityController: _communityController,
          messageController: _messageController,
          notificationController: _notificationController,
          settingsController: _settingsController,
        ),
      AppRoutes.newEntry => NewEntryScreen(
          diaryController: _diaryController,
          settingsController: _settingsController,
          initialProject: settings.arguments as String?,
        ),
      AppRoutes.editEntry => NewEntryScreen(
          diaryController: _diaryController,
          settingsController: _settingsController,
          entryToEdit: settings.arguments! as Entry,
        ),
      AppRoutes.projectDetail => ProjectDetailScreen(
          project: settings.arguments! as Project,
          diaryController: _diaryController,
          projectController: _projectController,
          authController: _authController,
        ),
      AppRoutes.map => MapScreen(
          diaryController: _diaryController,
          focusEntry: settings.arguments as Entry?,
        ),
      AppRoutes.calendar => CalendarScreen(diaryController: _diaryController),
      AppRoutes.groups => GroupsScreen(
          projectController: _projectController,
          authController: _authController),
      AppRoutes.groupDetail => GroupDetailScreen(
          group: settings.arguments! as StudyGroup,
          projectController: _projectController,
          authController: _authController,
          messageController: _messageController,
        ),
      AppRoutes.groupChat => GroupChatScreen(
          group: settings.arguments! as StudyGroup,
          messageController: _messageController,
          authController: _authController,
        ),
      AppRoutes.newProject =>
        NewProjectScreen(projectController: _projectController),
      AppRoutes.editProject => NewProjectScreen(
          projectController: _projectController,
          projectToEdit: settings.arguments! as Project,
        ),
      AppRoutes.search => SearchScreen(
          diaryController: _diaryController,
          projectController: _projectController,
          messageController: _messageController,
          authController: _authController,
        ),
      AppRoutes.notifications => NotificationsScreen(
          notificationController: _notificationController,
          authController: _authController,
        ),
      AppRoutes.messages => MessagesScreen(
          messageController: _messageController,
          projectController: _projectController,
          authController: _authController,
        ),
      AppRoutes.scanQr => const ScanQrScreen(),
      AppRoutes.person => PersonScreen(
          userId: settings.arguments! as int,
          communityController: _communityController,
          authController: _authController,
        ),
      AppRoutes.people => PeopleScreen(
          list: settings.arguments! as PeopleList,
          communityController: _communityController,
          authController: _authController,
        ),
      AppRoutes.chat => ChatScreen(
          contact: settings.arguments! as User,
          messageController: _messageController,
        ),
      AppRoutes.entryDetail => EntryDetailScreen(
          entry: settings.arguments! as Entry,
          diaryController: _diaryController,
          authController: _authController,
        ),
      _ => SplashScreen(authController: _authController),
    };

    return MaterialPageRoute(builder: (_) => page, settings: settings);
  }
}
