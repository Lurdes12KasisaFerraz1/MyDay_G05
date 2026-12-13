import 'package:flutter/foundation.dart';

import '../models/app_notification.dart';
import '../utils/translations.dart';
import 'auth_controller.dart';
import 'community_controller.dart';
import 'diary_controller.dart';
import 'message_controller.dart';
import 'project_controller.dart';
import 'settings_controller.dart';

/// Junta numa lista o que merece a atenção do utilizador. As notificações são
/// calculadas a partir dos dados; aqui só se guarda quais já foram lidas.
class NotificationController extends ChangeNotifier {
  NotificationController(
    this._communityController,
    this._authController,
    this._diaryController,
    this._messageController,
    this._projectController,
    this._settingsController,
  ) {
    // Quando os dados mudam, a lista de notificações também muda.
    for (final source in _sources) {
      source.addListener(notifyListeners);
    }
  }

  final CommunityController _communityController;
  final AuthController _authController;
  final DiaryController _diaryController;
  final MessageController _messageController;
  final ProjectController _projectController;
  final SettingsController _settingsController;
  final Set<String> _readIds = {};

  List<ChangeNotifier> get _sources => [
        _diaryController,
        _messageController,
        _projectController,
        _communityController,
        _settingsController
      ];

  List<AppNotification> get notifications {
    final me = _authController.currentUser;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final challenge = _communityController.challenge;
    final result = <AppNotification>[
      if (challenge != null)
        AppNotification(
          id: 'challenge-${challenge.id}',
          type: NotificationType.challenge,
          title: 'Desafio da semana',
          body: challenge.title,
          date: challenge.start,
        ),
    ];
    if (me == null || me.isGuest) return result;

    for (final conversation in _messageController.conversations) {
      if (conversation.unread == 0) continue;
      final contact = conversation.contact;
      result.add(
        AppNotification(
          id: 'message-${conversation.lastMessage.id}',
          type: NotificationType.message,
          title: tr('{} enviou-te uma mensagem', [contact.firstName]),
          body: conversation.lastMessage.text,
          date: conversation.lastMessage.sentAt,
          target: contact,
        ),
      );
    }

    // Mensagens novas nas conversas dos meus grupos.
    for (final group in _projectController.myGroups) {
      final unread = _messageController.groupUnread(group.id);
      if (unread == 0) continue;
      final last = _messageController.groupMessages(group.id).last;
      result.add(
        AppNotification(
          id: 'group-message-${group.id}-${last.id}',
          type: NotificationType.groupMessage,
          title: unread == 1
              ? tr('{}: 1 mensagem nova', [group.name])
              : tr('{}: {} mensagens novas', [group.name, unread]),
          body: '${last.author.firstName}: ${last.text}',
          date: last.sentAt,
          target: group,
        ),
      );
    }

    for (final entry in _diaryController.entries) {
      for (final (index, comment) in entry.comments.indexed) {
        if (comment.authorName == me.name) continue;
        result.add(
          AppNotification(
            id: 'comment-${entry.id}-$index',
            type: NotificationType.comment,
            title: tr('{} comentou «{}»', [comment.authorName, entry.title]),
            body: comment.text,
            date: comment.createdAt,
            target: entry,
          ),
        );
      }
    }

    // Com os lembretes desligados no Perfil, não aparecem os dos grupos nem os da sequência.
    if (!_settingsController.remindersEnabled) {
      result.sort((a, b) => b.date.compareTo(a.date));
      return result;
    }

    for (final group in _projectController.myGroups) {
      final reminder = group.reminder;
      if (reminder == null || !reminder.isActive) continue;
      result.add(
        AppNotification(
          id: 'reminder-${group.id}-${today.toIso8601String()}',
          type: NotificationType.groupReminder,
          title: '${group.name}: ${reminder.title}',
          body: reminder.schedule,
          date: today,
          target: group,
        ),
      );
    }

    final streak = _diaryController.currentStreak;
    final nextReward = _diaryController.nextReward;
    if (_diaryController.todayEntries.isEmpty && streak > 0) {
      result.add(
        AppNotification(
          id: 'streak-${today.toIso8601String()}',
          type: NotificationType.streak,
          title: 'Não percas a sequência!',
          body: 'Ainda não registaste nada hoje. Tens $streak dias seguidos.',
          date: today,
        ),
      );
    } else if (nextReward != null) {
      result.add(
        AppNotification(
          id: 'reward-${nextReward.days}-$streak',
          type: NotificationType.streak,
          title: '$streak dias seguidos 🔥',
          body: tr('Faltam {} dias para a recompensa «{}».',
              [nextReward.days - streak, tr(nextReward.title)]),
          date: today,
        ),
      );
    }

    result.sort((a, b) => b.date.compareTo(a.date));
    return result;
  }

  bool isRead(AppNotification notification) =>
      _readIds.contains(notification.id);

  int get unreadCount =>
      notifications.where((notification) => !isRead(notification)).length;

  void markAsRead(AppNotification notification) {
    if (_readIds.add(notification.id)) notifyListeners();
  }

  void markAllAsRead() {
    _readIds.addAll(notifications.map((notification) => notification.id));
    notifyListeners();
  }

  @override
  void dispose() {
    for (final source in _sources) {
      source.removeListener(notifyListeners);
    }
    super.dispose();
  }
}
