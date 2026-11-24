import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../domain/entities/admin_announcement.dart';
import '../../domain/entities/app_notification.dart';

abstract interface class CommunicationDataSource {
  Stream<List<AppNotification>> watchUserNotifications(String recipientUid);

  Stream<int> watchUnreadNotificationsCount(String recipientUid);

  Future<void> markNotificationRead(String notificationId);

  Future<void> markAllNotificationsRead(String recipientUid);

  Stream<List<AdminAnnouncement>> watchAnnouncements({
    required String userRole,
    String? userUid,
  });

  Future<void> publishAnnouncement(AdminAnnouncement announcement);

  Future<void> createNotification(AppNotification notification);
}

class CommunicationRepository implements CommunicationDataSource {
  CommunicationRepository({FirebaseFirestore? firestore})
    : _firestore = firestore;

  static const _notificationsCollection = 'notifications';
  static const _announcementsCollection = 'announcements';

  final FirebaseFirestore? _firestore;

  FirebaseFirestore? get _db {
    if (_firestore != null) return _firestore;
    if (Firebase.apps.isEmpty) return null;
    return FirebaseFirestore.instance;
  }

  @override
  Stream<List<AppNotification>> watchUserNotifications(String recipientUid) {
    final db = _db;
    if (db == null || recipientUid.trim().isEmpty) {
      return Stream.value(const []);
    }
    return db
        .collection(_notificationsCollection)
        .where('recipientUid', isEqualTo: recipientUid.trim())
        .orderBy('createdAt', descending: true)
        .limit(60)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => AppNotification.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Stream<int> watchUnreadNotificationsCount(String recipientUid) {
    final db = _db;
    if (db == null || recipientUid.trim().isEmpty) {
      return Stream.value(0);
    }
    return db
        .collection(_notificationsCollection)
        .where('recipientUid', isEqualTo: recipientUid.trim())
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.size);
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    final db = _db;
    if (db == null || notificationId.trim().isEmpty) return;
    await db
        .collection(_notificationsCollection)
        .doc(notificationId.trim())
        .update({'isRead': true, 'readAt': FieldValue.serverTimestamp()});
  }

  @override
  Future<void> markAllNotificationsRead(String recipientUid) async {
    final db = _db;
    if (db == null || recipientUid.trim().isEmpty) return;
    final unread = await db
        .collection(_notificationsCollection)
        .where('recipientUid', isEqualTo: recipientUid.trim())
        .where('isRead', isEqualTo: false)
        .get();
    for (var start = 0; start < unread.docs.length; start += 450) {
      final batch = db.batch();
      for (final doc in unread.docs.skip(start).take(450)) {
        batch.update(doc.reference, {
          'isRead': true,
          'readAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
  }

  @override
  Stream<List<AdminAnnouncement>> watchAnnouncements({
    required String userRole,
    String? userUid,
  }) {
    final db = _db;
    if (db == null) return Stream.value(const []);
    if (userRole != 'admin' && userRole != 'advertiser') {
      return Stream.value(const []);
    }

    if (userRole == 'admin') {
      return db
          .collection(_announcementsCollection)
          .orderBy('createdAt', descending: true)
          .limit(40)
          .snapshots()
          .map(
            (snap) => snap.docs
                .map((doc) => AdminAnnouncement.fromMap(doc.id, doc.data()))
                .toList(),
          );
    }

    final uid = userUid?.trim() ?? '';
    if (uid.isEmpty) {
      return db
          .collection(_announcementsCollection)
          .where('targetType', whereIn: ['all_advertisers', 'season'])
          .orderBy('createdAt', descending: true)
          .limit(40)
          .snapshots()
          .map(
            (snap) => snap.docs
                .map((doc) => AdminAnnouncement.fromMap(doc.id, doc.data()))
                .toList(),
          );
    }

    return db
        .collection(_announcementsCollection)
        .where(
          Filter.or(
            Filter('targetType', whereIn: const ['all_advertisers', 'season']),
            Filter('targetStoreUid', isEqualTo: uid),
          ),
        )
        .snapshots()
        .map((snap) {
          final items = snap.docs
              .map((doc) => AdminAnnouncement.fromMap(doc.id, doc.data()))
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return items.take(40).toList();
        });
  }

  @override
  Future<void> publishAnnouncement(AdminAnnouncement announcement) async {
    final db = _db;
    if (db == null) {
      throw StateError('Firebase não inicializado para enviar comunicado.');
    }

    final ref = announcement.id.trim().isEmpty
        ? db.collection(_announcementsCollection).doc()
        : db.collection(_announcementsCollection).doc(announcement.id.trim());

    await ref.set({
      ...announcement.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    final notifType = switch (announcement.topic) {
      AnnouncementTopic.newSeason => AppNotificationType.newSeason,
      AnnouncementTopic.registrationsOpen =>
        AppNotificationType.registrationsOpen,
      AnnouncementTopic.closingSoon => AppNotificationType.closingSoon,
      AnnouncementTopic.campaignPublished =>
        AppNotificationType.campaignPublished,
      _ => AppNotificationType.announcement,
    };

    if (announcement.targetType == AnnouncementTargetType.specificStore &&
        announcement.targetStoreUid.trim().isNotEmpty) {
      await createNotification(
        AppNotification(
          id: '',
          recipientUid: announcement.targetStoreUid.trim(),
          title: announcement.title,
          body: announcement.body,
          type: notifType,
          createdAt: DateTime.now(),
          seasonId: announcement.targetSeasonId,
          announcementId: ref.id,
        ),
      );
      return;
    }

    // Entrega aos lojistas cadastrados (e participantes quando aplicável).
    final advertisers = await db
        .collection('users')
        .where('role', isEqualTo: 'advertiser')
        .get();
    final recipientUids = advertisers.docs.map((doc) => doc.id).toSet();

    for (var start = 0; start < recipientUids.length; start += 450) {
      final batch = db.batch();
      for (final uid in recipientUids.skip(start).take(450)) {
        final notifRef = db.collection(_notificationsCollection).doc();
        batch.set(notifRef, {
          ...AppNotification(
            id: notifRef.id,
            recipientUid: uid,
            title: announcement.title,
            body: announcement.body,
            type: notifType,
            createdAt: DateTime.now(),
            seasonId: announcement.targetSeasonId,
            announcementId: ref.id,
          ).toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
  }

  @override
  Future<void> createNotification(AppNotification notification) async {
    final db = _db;
    if (db == null || notification.recipientUid.trim().isEmpty) return;
    final ref = db.collection(_notificationsCollection).doc();
    await ref.set({
      ...notification.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Notifica todos os lojistas sobre marcos de temporada (ex.: inscrições abertas).
  Future<void> notifyAllAdvertisersSeasonEvent({
    required String seasonId,
    required AppNotificationType type,
    required String title,
    required String body,
  }) async {
    final db = _db;
    if (db == null) return;
    final advertisers = await db
        .collection('users')
        .where('role', isEqualTo: 'advertiser')
        .get();
    final recipientUids = advertisers.docs.map((doc) => doc.id).toList();
    for (var start = 0; start < recipientUids.length; start += 450) {
      final batch = db.batch();
      for (final uid in recipientUids.skip(start).take(450)) {
        final ref = db.collection(_notificationsCollection).doc();
        batch.set(ref, {
          ...AppNotification(
            id: ref.id,
            recipientUid: uid,
            title: title,
            body: body,
            type: type,
            seasonId: seasonId,
            createdAt: DateTime.now(),
          ).toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
  }
}
