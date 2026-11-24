import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../domain/entities/sponsor.dart';

abstract interface class SponsorDataSource {
  Stream<List<Sponsor>> watchSponsors({bool activeOnly = false});

  Future<void> saveSponsor(Sponsor sponsor);

  Future<void> toggleSponsorActive(String sponsorId, bool isActive);

  Future<void> deleteSponsor(String sponsorId);
}

class SponsorRepository implements SponsorDataSource {
  SponsorRepository({FirebaseFirestore? firestore}) : _firestore = firestore;

  static const _collection = 'sponsors';
  final FirebaseFirestore? _firestore;

  FirebaseFirestore? get _db {
    if (_firestore != null) return _firestore;
    if (Firebase.apps.isEmpty) return null;
    return FirebaseFirestore.instance;
  }

  @override
  Stream<List<Sponsor>> watchSponsors({bool activeOnly = false}) {
    final db = _db;
    if (db == null) return Stream.value(const []);

    return db.collection(_collection).orderBy('displayOrder').snapshots().map((
      snapshot,
    ) {
      final list = snapshot.docs
          .map((doc) => Sponsor.fromMap(doc.id, doc.data()))
          .where((sponsor) => !activeOnly || sponsor.isVisibleAt())
          .toList()
        ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
      return list;
    });
  }

  @override
  Future<void> saveSponsor(Sponsor sponsor) async {
    final db = _db;
    if (db == null) {
      throw StateError('Firebase não inicializado para salvar patrocinador.');
    }
    final collection = db.collection(_collection);
    final ref = sponsor.id.trim().isEmpty
        ? collection.doc()
        : collection.doc(sponsor.id.trim());
    final nextSponsor = sponsor.id.trim().isEmpty
        ? sponsor.copyWith(id: ref.id)
        : sponsor;
    await ref.set({
      ...nextSponsor.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
      if (sponsor.id.trim().isEmpty) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> toggleSponsorActive(String sponsorId, bool isActive) async {
    final db = _db;
    if (db == null) return;
    await db.collection(_collection).doc(sponsorId).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteSponsor(String sponsorId) async {
    final db = _db;
    if (db == null) return;
    await db.collection(_collection).doc(sponsorId).delete();
  }
}
