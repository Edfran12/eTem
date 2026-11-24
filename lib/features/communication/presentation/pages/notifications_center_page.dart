import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/communication_repository.dart';
import '../../domain/entities/admin_announcement.dart';
import '../../domain/entities/app_notification.dart';

class NotificationsCenterPage extends StatefulWidget {
  const NotificationsCenterPage({
    required this.userUid,
    required this.userRole,
    this.repository,
    this.initialTabIndex = 0,
    super.key,
  });

  final String userUid;
  final String userRole;
  final CommunicationDataSource? repository;
  final int initialTabIndex;

  @override
  State<NotificationsCenterPage> createState() =>
      _NotificationsCenterPageState();
}

class _NotificationsCenterPageState extends State<NotificationsCenterPage> {
  late final CommunicationDataSource _repo;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? CommunicationRepository();
  }

  bool get _hasAnnouncementsTab =>
      widget.userRole == 'advertiser' || widget.userRole == 'admin';

  String _formatDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')} '
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final tabCount = _hasAnnouncementsTab ? 2 : 1;
    final initialTab = widget.initialTabIndex.clamp(0, tabCount - 1);

    return DefaultTabController(
      length: tabCount,
      initialIndex: initialTab,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          title: const Text(
            'Notificações e Comunicados',
            style: TextStyle(
              color: AppColors.darkTeal,
              fontWeight: FontWeight.w800,
            ),
          ),
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          actions: [
            if (widget.userUid.trim().isNotEmpty)
              TextButton(
                onPressed: () => _repo.markAllNotificationsRead(widget.userUid),
                child: const Text(
                  'Marcar lidas',
                  style: TextStyle(
                    color: AppColors.primaryGreen,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
          bottom: _hasAnnouncementsTab
              ? const TabBar(
                  labelColor: AppColors.primaryGreen,
                  unselectedLabelColor: Color(0xFF64748B),
                  indicatorColor: AppColors.primaryGreen,
                  labelStyle: TextStyle(fontWeight: FontWeight.w800),
                  tabs: [
                    Tab(text: 'Notificações'),
                    Tab(text: 'Comunicados'),
                  ],
                )
              : PreferredSize(
                  preferredSize: const Size.fromHeight(1),
                  child: Container(height: 1, color: const Color(0xFFE2E8F0)),
                ),
        ),
        body: _hasAnnouncementsTab
            ? TabBarView(
                children: [_buildNotificationsList(), _buildAnnouncementsList()],
              )
            : _buildNotificationsList(),
      ),
    );
  }

  Widget _buildNotificationsList() {
    if (widget.userUid.trim().isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Entre na sua conta para acompanhar suas notificações.',
            style: TextStyle(color: Color(0xFF64748B)),
          ),
        ),
      );
    }

    return StreamBuilder<List<AppNotification>>(
      stream: _repo.watchUserNotifications(widget.userUid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Erro ao carregar notificações: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData &&
            snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final notifications = snapshot.data ?? const [];
        if (notifications.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.notifications_none_rounded,
                    size: 48,
                    color: AppColors.primaryGreen,
                  ),
                  SizedBox(height: 14),
                  Text(
                    'Nenhuma notificação no momento',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkTeal,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: notifications.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final item = notifications[index];
            return Material(
              color: item.isRead ? Colors.white : const Color(0xFFF0FDF8),
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  if (!item.isRead) {
                    _repo.markNotificationRead(item.id);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: item.isRead
                          ? const Color(0xFFE2E8F0)
                          : AppColors.primaryGreen.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: const Color(0xFFE6F7F0),
                        child: Icon(
                          _iconForType(item.type),
                          size: 18,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.title,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.darkTeal,
                                    ),
                                  ),
                                ),
                                if (!item.isRead)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primaryGreen,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.body,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF475569),
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${item.type.label} · ${_formatDate(item.createdAt)}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAnnouncementsList() {
    return StreamBuilder<List<AdminAnnouncement>>(
      stream: _repo.watchAnnouncements(
        userRole: widget.userRole,
        userUid: widget.userUid,
      ),
      builder: (context, snapshot) {
        if (!snapshot.hasData &&
            snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final announcements = snapshot.data ?? const [];
        if (announcements.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'Nenhum comunicado administrativo enviado até o momento.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF64748B)),
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: announcements.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final item = announcements[index];
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6F7F0),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          item.topic.label,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _formatDate(item.createdAt),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkTeal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.body,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF475569),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  IconData _iconForType(AppNotificationType type) {
    return switch (type) {
      AppNotificationType.chat => Icons.chat_bubble_outline_rounded,
      AppNotificationType.productApproved => Icons.check_circle_outline_rounded,
      AppNotificationType.productRejected => Icons.highlight_off_rounded,
      AppNotificationType.changesRequested => Icons.edit_note_rounded,
      AppNotificationType.campaignPublished => Icons.campaign_outlined,
      AppNotificationType.registrationsOpen ||
      AppNotificationType.newSeason => Icons.calendar_month_rounded,
      AppNotificationType.closingSoon => Icons.timer_outlined,
      AppNotificationType.announcement => Icons.notifications_active_outlined,
    };
  }
}
