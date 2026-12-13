import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/notification_controller.dart';
import '../models/app_notification.dart';
import '../utils/app_colors.dart';
import '../utils/app_routes.dart';
import '../utils/date_formatter.dart';
import '../widgets/app_background.dart';
import '../widgets/app_text.dart';
import '../widgets/guest_prompt.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/screen_title.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen(
      {super.key,
      required this.notificationController,
      required this.authController});

  final NotificationController notificationController;
  final AuthController authController;

  Future<void> _open(BuildContext context, AppNotification notification) async {
    notificationController.markAsRead(notification);

    final (route, arguments) = switch (notification.type) {
      NotificationType.message => (AppRoutes.chat, notification.target),
      NotificationType.groupMessage => (
          AppRoutes.groupChat,
          notification.target
        ),
      NotificationType.comment => (AppRoutes.entryDetail, notification.target),
      NotificationType.groupReminder => (
          AppRoutes.groupDetail,
          notification.target
        ),
      NotificationType.challenge => (AppRoutes.newEntry, null),
      NotificationType.streak => (AppRoutes.calendar, null),
    };

    if (route == AppRoutes.newEntry &&
        !await ensureAccount(
            context, authController, 'participar no desafio')) {
      return;
    }
    if (context.mounted) {
      Navigator.pushNamed(context, route, arguments: arguments);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: notificationController,
            builder: (context, _) {
              final notifications = notificationController.notifications;
              final hasUnread = notificationController.unreadCount > 0;

              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        RoundIconButton(
                          icon: Icons.chevron_left_rounded,
                          tooltip: 'Voltar',
                          onPressed: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(child: ScreenTitle('Notificações')),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: hasUnread
                            ? notificationController.markAllAsRead
                            : null,
                        child: const AppText('Marcar todas como lidas'),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: notifications.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 60),
                              child: AppText(
                                'Não tens notificações.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 15, color: AppColors.textMuted),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.only(bottom: 32),
                              itemCount: notifications.length,
                              itemBuilder: (context, index) {
                                final notification = notifications[index];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _NotificationTile(
                                    notification: notification,
                                    isRead: notificationController
                                        .isRead(notification),
                                    onTap: () => _open(context, notification),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile(
      {required this.notification, required this.isRead, required this.onTap});

  final AppNotification notification;
  final bool isRead;
  final VoidCallback onTap;

  static (IconData, Color) _style(NotificationType type) {
    return switch (type) {
      NotificationType.message => (
          Icons.chat_bubble_outline_rounded,
          AppColors.link
        ),
      NotificationType.groupMessage => (Icons.forum_outlined, AppColors.link),
      NotificationType.comment => (
          Icons.mode_comment_outlined,
          const Color(0xFF5EEAD4)
        ),
      NotificationType.groupReminder => (
          Icons.groups_rounded,
          const Color(0xFFC4B5FD)
        ),
      NotificationType.challenge => (
          Icons.emoji_events_outlined,
          AppColors.gold
        ),
      NotificationType.streak => (
          Icons.local_fire_department_rounded,
          AppColors.gold
        ),
    };
  }

  /// As notificações sem hora (lembretes do dia) ficam às 00:00: mostram "Hoje".
  String _when(DateTime date) {
    if (DateFormatter.isToday(date) && date.hour == 0 && date.minute == 0) {
      return 'Hoje';
    }
    return DateFormatter.when(date);
  }

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _style(notification.type);

    return Material(
      color: isRead ? AppColors.surface : const Color(0xFF1B2433),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
            color: isRead ? AppColors.surfaceBorder : const Color(0x553A93FF)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                  radius: 20,
                  backgroundColor: color.withAlpha(41),
                  child: Icon(icon, color: color, size: 20)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      notification.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isRead ? FontWeight.w600 : FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 3),
                    AppText(
                      notification.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AppText(_when(notification.date),
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSubtle)),
                  if (!isRead) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                          color: AppColors.primaryLight,
                          shape: BoxShape.circle),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
