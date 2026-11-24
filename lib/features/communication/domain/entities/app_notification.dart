import 'package:cloud_firestore/cloud_firestore.dart';

enum AppNotificationType {
  newSeason('new_season', 'Nova temporada'),
  registrationsOpen('registrations_open', 'Inscrições abertas'),
  closingSoon('closing_soon', 'Prazo próximo do encerramento'),
  productApproved('product_approved', 'Produto aprovado'),
  productRejected('product_rejected', 'Produto rejeitado'),
  changesRequested('changes_requested', 'Alteração solicitada'),
  campaignPublished('campaign_published', 'Campanha publicada'),
  announcement('announcement', 'Comunicado'),
  chat('chat', 'Nova mensagem');

  const AppNotificationType(this.value, this.label);

  final String value;
  final String label;

  static AppNotificationType fromValue(String? raw) {
    return AppNotificationType.values.firstWhere(
      (type) => type.value == raw,
      orElse: () => AppNotificationType.announcement,
    );
  }
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.recipientUid,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.seasonId = '',
    this.productId = '',
    this.conversationId = '',
    this.announcementId = '',
    this.isRead = false,
  });

  final String id;
  final String recipientUid;
  final String title;
  final String body;
  final AppNotificationType type;
  final DateTime createdAt;
  final String seasonId;
  final String productId;
  final String conversationId;
  final String announcementId;
  final bool isRead;

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id: id,
    recipientUid: recipientUid,
    title: title,
    body: body,
    type: type,
    createdAt: createdAt,
    seasonId: seasonId,
    productId: productId,
    conversationId: conversationId,
    announcementId: announcementId,
    isRead: isRead ?? this.isRead,
  );

  static DateTime _parseDate(Object? raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is String) return DateTime.tryParse(raw) ?? DateTime.now();
    return DateTime.now();
  }

  factory AppNotification.fromMap(String id, Map<String, dynamic> data) {
    return AppNotification(
      id: id,
      recipientUid: data['recipientUid'] as String? ?? '',
      title: data['title'] as String? ?? '',
      body: data['body'] as String? ?? '',
      type: AppNotificationType.fromValue(data['type'] as String?),
      createdAt: _parseDate(data['createdAt']),
      seasonId: data['seasonId'] as String? ?? '',
      productId: data['productId'] as String? ?? '',
      conversationId: data['conversationId'] as String? ?? '',
      announcementId: data['announcementId'] as String? ?? '',
      isRead: data['isRead'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'recipientUid': recipientUid,
    'title': title,
    'body': body,
    'type': type.value,
    'seasonId': seasonId,
    'productId': productId,
    'conversationId': conversationId,
    'announcementId': announcementId,
    'isRead': isRead,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}
