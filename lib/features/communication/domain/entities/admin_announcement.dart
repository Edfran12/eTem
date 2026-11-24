import 'package:cloud_firestore/cloud_firestore.dart';

enum AnnouncementTargetType {
  allAdvertisers('all_advertisers', 'Todos os lojistas'),
  specificStore('specific_store', 'Loja específica'),
  season('season', 'Sobre uma temporada');

  const AnnouncementTargetType(this.value, this.label);

  final String value;
  final String label;

  static AnnouncementTargetType fromValue(String? raw) {
    return AnnouncementTargetType.values.firstWhere(
      (type) => type.value == raw,
      orElse: () => AnnouncementTargetType.allAdvertisers,
    );
  }
}

enum AnnouncementTopic {
  newSeason('new_season', 'Nova temporada'),
  registrationsOpen('registrations_open', 'Inscrições abertas'),
  closingSoon('closing_soon', 'Prazo de encerramento'),
  evaluationUpdate('evaluation_update', 'Avaliações de produtos'),
  campaignPublished('campaign_published', 'Publicação da campanha'),
  general('general', 'Comunicado geral');

  const AnnouncementTopic(this.value, this.label);

  final String value;
  final String label;

  static AnnouncementTopic fromValue(String? raw) {
    return AnnouncementTopic.values.firstWhere(
      (topic) => topic.value == raw,
      orElse: () => AnnouncementTopic.general,
    );
  }
}

class AdminAnnouncement {
  const AdminAnnouncement({
    required this.id,
    required this.title,
    required this.body,
    required this.targetType,
    required this.topic,
    required this.createdByUid,
    required this.createdAt,
    this.targetStoreUid = '',
    this.targetStoreName = '',
    this.targetSeasonId = '',
    this.targetSeasonTitle = '',
  });

  final String id;
  final String title;
  final String body;
  final AnnouncementTargetType targetType;
  final AnnouncementTopic topic;
  final String createdByUid;
  final DateTime createdAt;
  final String targetStoreUid;
  final String targetStoreName;
  final String targetSeasonId;
  final String targetSeasonTitle;

  static DateTime _parseDate(Object? raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is String) return DateTime.tryParse(raw) ?? DateTime.now();
    return DateTime.now();
  }

  factory AdminAnnouncement.fromMap(String id, Map<String, dynamic> data) {
    return AdminAnnouncement(
      id: id,
      title: data['title'] as String? ?? '',
      body: data['body'] as String? ?? '',
      targetType: AnnouncementTargetType.fromValue(
        data['targetType'] as String?,
      ),
      topic: AnnouncementTopic.fromValue(data['topic'] as String?),
      createdByUid: data['createdByUid'] as String? ?? '',
      createdAt: _parseDate(data['createdAt']),
      targetStoreUid: data['targetStoreUid'] as String? ?? '',
      targetStoreName: data['targetStoreName'] as String? ?? '',
      targetSeasonId: data['targetSeasonId'] as String? ?? '',
      targetSeasonTitle: data['targetSeasonTitle'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
    'title': title,
    'body': body,
    'targetType': targetType.value,
    'topic': topic.value,
    'createdByUid': createdByUid,
    'targetStoreUid': targetStoreUid,
    'targetStoreName': targetStoreName,
    'targetSeasonId': targetSeasonId,
    'targetSeasonTitle': targetSeasonTitle,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}
