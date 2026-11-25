import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../communication/data/repositories/communication_repository.dart';
import '../../../communication/domain/entities/app_notification.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../domain/entities/campaign.dart';
import '../../domain/entities/season_submission.dart';

abstract interface class SeasonSubmissionsDataSource {
  Stream<List<SeasonSubmission>> watchMerchantSubmissions(String ownerUid);

  Stream<List<SeasonSubmission>> watchAllSubmissions({String? seasonId});

  Future<void> submitProduct({
    required Campaign season,
    required Product product,
  });

  Future<void> resubmitProduct({
    required SeasonSubmission submission,
    Product? refreshedProduct,
  });

  Future<void> approveSubmission({
    required SeasonSubmission submission,
    required String adminUid,
  });

  Future<void> rejectSubmission({
    required SeasonSubmission submission,
    required String adminUid,
    required String reason,
  });

  Future<void> requestChanges({
    required SeasonSubmission submission,
    required String adminUid,
    required String note,
  });

  Future<void> addProductManuallyByAdmin({
    required Campaign season,
    required Product product,
    required String adminUid,
  });

  Future<void> removeProductFromSeason({
    required SeasonSubmission submission,
  });
}

class SeasonSubmissionsRepository implements SeasonSubmissionsDataSource {
  SeasonSubmissionsRepository({
    FirebaseFirestore? firestore,
    CommunicationRepository? communicationRepository,
  }) : _firestore = firestore,
       _communicationRepository = communicationRepository;

  static const _collection = 'seasonSubmissions';
  static const _seasonsCollection = 'seasons';

  final FirebaseFirestore? _firestore;
  final CommunicationRepository? _communicationRepository;

  FirebaseFirestore? get _db {
    if (_firestore != null) return _firestore;
    if (Firebase.apps.isEmpty) return null;
    return FirebaseFirestore.instance;
  }

  CommunicationRepository get _comm =>
      _communicationRepository ?? CommunicationRepository(firestore: _db);

  @override
  Stream<List<SeasonSubmission>> watchMerchantSubmissions(String ownerUid) {
    final db = _db;
    if (db == null || ownerUid.trim().isEmpty) {
      return Stream.value(const []);
    }
    return db
        .collection(_collection)
        .where('storeOwnerUid', isEqualTo: ownerUid.trim())
        .snapshots()
        .map((snap) {
          final items = snap.docs
              .map((doc) => SeasonSubmission.fromMap(doc.id, doc.data()))
              .toList();
          items.sort(
            (a, b) => b.submittedAt.compareTo(a.submittedAt),
          );
          return items;
        });
  }

  @override
  Stream<List<SeasonSubmission>> watchAllSubmissions({String? seasonId}) {
    final db = _db;
    if (db == null) return Stream.value(const []);
    Query<Map<String, dynamic>> query = db.collection(_collection);
    if (seasonId != null && seasonId.trim().isNotEmpty) {
      query = query.where('seasonId', isEqualTo: seasonId.trim());
    }
    return query.snapshots().map((snap) {
      final items = snap.docs
          .map((doc) => SeasonSubmission.fromMap(doc.id, doc.data()))
          .toList();
      items.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
      return items;
    });
  }

  @override
  Future<void> submitProduct({
    required Campaign season,
    required Product product,
  }) async {
    final db = _db;
    if (db == null) {
      throw StateError('Firebase não inicializado.');
    }
    if (!season.isOpenForRegistrations()) {
      throw StateError(
        'As inscrições para "${season.title}" não estão abertas.',
      );
    }
    if (product.id.trim().isEmpty || product.ownerUid.trim().isEmpty) {
      throw ArgumentError('Produto inválido para inscrição.');
    }

    final docId = SeasonSubmission.buildId(season.id, product.id);
    final ref = db.collection(_collection).doc(docId);

    // Força status 'pending' — lojista nunca pode aprovar o próprio produto.
    // Evita ref.get() antes de criar o documento para não disparar permission-denied
    // nas regras de segurança quando o documento ainda não existe.
    await ref.set({
      'seasonId': season.id,
      'seasonTitle': season.title,
      'productId': product.id,
      'storeOwnerUid': product.ownerUid,
      'storeName': product.store,
      'productName': product.name,
      'productCategory': product.category,
      'productPrice': product.price,
      'productImageUrl': product.imageUrl,
      'status': SubmissionStatus.pending.value,
      'rejectionReason': '',
      'reviewNote': '',
      'addedManuallyByAdmin': false,
      'resubmissionCount': 0,
      'submittedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> resubmitProduct({
    required SeasonSubmission submission,
    Product? refreshedProduct,
  }) async {
    final db = _db;
    if (db == null) throw StateError('Firebase não inicializado.');
    if (!submission.canMerchantResubmit) {
      throw StateError('Este envio não aguarda reenvio no momento.');
    }

    final ref = db.collection(_collection).doc(submission.id);
    await ref.update({
      if (refreshedProduct != null) ...{
        'productName': refreshedProduct.name,
        'productCategory': refreshedProduct.category,
        'productPrice': refreshedProduct.price,
        'productImageUrl': refreshedProduct.imageUrl,
      },
      'status': SubmissionStatus.pending.value,
      'resubmissionCount': FieldValue.increment(1),
      'submittedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> approveSubmission({
    required SeasonSubmission submission,
    required String adminUid,
  }) async {
    final db = _db;
    if (db == null) throw StateError('Firebase não inicializado.');

    final batch = db.batch();
    final subRef = db.collection(_collection).doc(submission.id);
    final seasonRef = db.collection(_seasonsCollection).doc(submission.seasonId);

    batch.update(subRef, {
      'status': SubmissionStatus.approved.value,
      'rejectionReason': '',
      'reviewNote': '',
      'reviewedAt': FieldValue.serverTimestamp(),
      'reviewedByUid': adminUid,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    batch.set(seasonRef, {
      'approvedProductIds': FieldValue.arrayUnion([submission.productId]),
      'participantProductIds': FieldValue.arrayUnion([submission.productId]),
      'approvedStoreUids': FieldValue.arrayUnion([submission.storeOwnerUid]),
      'participantStoreNames': FieldValue.arrayUnion([submission.storeName]),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await batch.commit();

    await _comm.createNotification(
      AppNotification(
        id: '',
        recipientUid: submission.storeOwnerUid,
        title: 'Produto aprovado na temporada ${submission.seasonTitle}',
        body:
            '"${submission.productName}" foi aprovado e será exibido no lançamento oficial.',
        type: AppNotificationType.productApproved,
        seasonId: submission.seasonId,
        productId: submission.productId,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> rejectSubmission({
    required SeasonSubmission submission,
    required String adminUid,
    required String reason,
  }) async {
    final db = _db;
    if (db == null) throw StateError('Firebase não inicializado.');
    final trimmedReason = reason.trim();
    if (trimmedReason.isEmpty) {
      throw ArgumentError('Informe a justificativa da rejeição.');
    }

    final batch = db.batch();
    final subRef = db.collection(_collection).doc(submission.id);
    final seasonRef = db.collection(_seasonsCollection).doc(submission.seasonId);

    batch.update(subRef, {
      'status': SubmissionStatus.rejected.value,
      'rejectionReason': trimmedReason,
      'reviewedAt': FieldValue.serverTimestamp(),
      'reviewedByUid': adminUid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(seasonRef, {
      'approvedProductIds': FieldValue.arrayRemove([submission.productId]),
      'participantProductIds': FieldValue.arrayRemove([submission.productId]),
    }, SetOptions(merge: true));

    await batch.commit();

    await _comm.createNotification(
      AppNotification(
        id: '',
        recipientUid: submission.storeOwnerUid,
        title: 'Produto não aprovado: ${submission.productName}',
        body: 'Motivo: $trimmedReason',
        type: AppNotificationType.productRejected,
        seasonId: submission.seasonId,
        productId: submission.productId,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> requestChanges({
    required SeasonSubmission submission,
    required String adminUid,
    required String note,
  }) async {
    final db = _db;
    if (db == null) throw StateError('Firebase não inicializado.');
    final trimmedNote = note.trim();
    if (trimmedNote.isEmpty) {
      throw ArgumentError('Descreva as alterações solicitadas.');
    }

    await db.collection(_collection).doc(submission.id).update({
      'status': SubmissionStatus.changesRequested.value,
      'reviewNote': trimmedNote,
      'reviewedAt': FieldValue.serverTimestamp(),
      'reviewedByUid': adminUid,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await _comm.createNotification(
      AppNotification(
        id: '',
        recipientUid: submission.storeOwnerUid,
        title: 'Ajuste solicitado: ${submission.productName}',
        body: 'Solicitação para "${submission.seasonTitle}": $trimmedNote',
        type: AppNotificationType.changesRequested,
        seasonId: submission.seasonId,
        productId: submission.productId,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> addProductManuallyByAdmin({
    required Campaign season,
    required Product product,
    required String adminUid,
  }) async {
    final db = _db;
    if (db == null) throw StateError('Firebase não inicializado.');

    final docId = SeasonSubmission.buildId(season.id, product.id);
    final batch = db.batch();
    batch.set(db.collection(_collection).doc(docId), {
      'seasonId': season.id,
      'seasonTitle': season.title,
      'productId': product.id,
      'storeOwnerUid': product.ownerUid,
      'storeName': product.store,
      'productName': product.name,
      'productCategory': product.category,
      'productPrice': product.price,
      'productImageUrl': product.imageUrl,
      'status': SubmissionStatus.approved.value,
      'rejectionReason': '',
      'reviewNote': 'Incluído diretamente pela administração.',
      'addedManuallyByAdmin': true,
      'resubmissionCount': 0,
      'submittedAt': FieldValue.serverTimestamp(),
      'reviewedAt': FieldValue.serverTimestamp(),
      'reviewedByUid': adminUid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(db.collection(_seasonsCollection).doc(season.id), {
      'approvedProductIds': FieldValue.arrayUnion([product.id]),
      'participantProductIds': FieldValue.arrayUnion([product.id]),
      if (product.ownerUid.trim().isNotEmpty)
        'approvedStoreUids': FieldValue.arrayUnion([product.ownerUid]),
      if (product.store.trim().isNotEmpty)
        'participantStoreNames': FieldValue.arrayUnion([product.store]),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();

    if (product.ownerUid.trim().isNotEmpty) {
      await _comm.createNotification(
        AppNotification(
          id: '',
          recipientUid: product.ownerUid,
          title: 'Produto selecionado para ${season.title}',
          body:
              '"${product.name}" foi incluído pela equipe eTem na campanha ${season.title}.',
          type: AppNotificationType.productApproved,
          seasonId: season.id,
          productId: product.id,
          createdAt: DateTime.now(),
        ),
      );
    }
  }

  @override
  Future<void> removeProductFromSeason({
    required SeasonSubmission submission,
  }) async {
    final db = _db;
    if (db == null) throw StateError('Firebase não inicializado.');

    final batch = db.batch();
    batch.delete(db.collection(_collection).doc(submission.id));
    batch.set(db.collection(_seasonsCollection).doc(submission.seasonId), {
      'approvedProductIds': FieldValue.arrayRemove([submission.productId]),
      'participantProductIds': FieldValue.arrayRemove([submission.productId]),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }
}
