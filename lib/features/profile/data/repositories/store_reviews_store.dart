import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../product_search/domain/entities/store_profile.dart';

class StoreReviewEntry {
  const StoreReviewEntry({
    required this.id,
    required this.storeKey,
    required this.authorName,
    required this.stars,
    required this.comment,
    required this.createdAtIso,
  });

  final String id;
  final String storeKey;
  final String authorName;
  final int stars;
  final String comment;
  final String createdAtIso;

  Map<String, dynamic> toJson() => {
    'id': id,
    'storeKey': storeKey,
    'authorName': authorName,
    'stars': stars,
    'comment': comment,
    'createdAtIso': createdAtIso,
  };

  factory StoreReviewEntry.fromJson(Map<String, dynamic> json) =>
      StoreReviewEntry(
        id: (json['id'] as String?) ?? '',
        storeKey: (json['storeKey'] as String?) ?? '',
        authorName: (json['authorName'] as String?) ?? 'Cliente eTem',
        stars: ((json['stars'] as num?)?.toInt() ?? 5).clamp(1, 5),
        comment: (json['comment'] as String?) ?? '',
        createdAtIso: (json['createdAtIso'] as String?) ?? '',
      );
}

class StoreRatingSummary {
  const StoreRatingSummary({
    required this.rating,
    required this.reviewCount,
    this.reviews = const [],
  });

  final double rating;
  final int reviewCount;
  final List<StoreReviewEntry> reviews;

  Map<String, dynamic> toJson() => {
    'rating': rating,
    'reviewCount': reviewCount,
    'reviews': reviews.map((r) => r.toJson()).toList(),
  };

  factory StoreRatingSummary.fromJson(Map<String, dynamic> json) {
    final rawReviews = json['reviews'];
    final reviews = rawReviews is List
        ? rawReviews
              .whereType<Map<String, dynamic>>()
              .map(StoreReviewEntry.fromJson)
              .toList()
        : const <StoreReviewEntry>[];
    return StoreRatingSummary(
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
      reviews: reviews,
    );
  }
}

class StoreReviewsStore {
  StoreReviewsStore._();

  static const String _prefsKey = 'etem_store_reviews_v1';

  static final ValueNotifier<Map<String, StoreRatingSummary>> ratingsNotifier =
      ValueNotifier<Map<String, StoreRatingSummary>>(_initialSeedRatings());

  static bool _initialized = false;

  static String storeKeyFor(StoreProfile store) => store.ownerUid.trim().isNotEmpty
      ? 'owner:${store.ownerUid.trim()}'
      : 'demo:${store.name.trim().toLowerCase()}';

  static Map<String, StoreRatingSummary> _initialSeedRatings() => {
    'demo:moda & estilo': const StoreRatingSummary(
      rating: 4.9,
      reviewCount: 128,
      reviews: [
        StoreReviewEntry(
          id: 'seed-moda-1',
          storeKey: 'demo:moda & estilo',
          authorName: 'Camila S.',
          stars: 5,
          comment: 'Atendimento excelente e peças de ótima qualidade!',
          createdAtIso: '2026-11-18T14:20:00.000',
        ),
        StoreReviewEntry(
          id: 'seed-moda-2',
          storeKey: 'demo:moda & estilo',
          authorName: 'Rafael M.',
          stars: 5,
          comment: 'Preços justos e retirada super rápida no Centro.',
          createdAtIso: '2026-11-15T10:10:00.000',
        ),
      ],
    ),
    'demo:eletrônicos fsa': const StoreRatingSummary(
      rating: 4.7,
      reviewCount: 84,
      reviews: [
        StoreReviewEntry(
          id: 'seed-eletro-1',
          storeKey: 'demo:eletrônicos fsa',
          authorName: 'Lucas A.',
          stars: 5,
          comment: 'Comprei meu fone bluetooth e funcionou perfeitamente.',
          createdAtIso: '2026-11-19T16:40:00.000',
        ),
      ],
    ),
    'demo:casa & conforto': const StoreRatingSummary(
      rating: 4.8,
      reviewCount: 62,
      reviews: [
        StoreReviewEntry(
          id: 'seed-casa-1',
          storeKey: 'demo:casa & conforto',
          authorName: 'Mariana P.',
          stars: 5,
          comment: 'Loja muito organizada com ótimos itens para casa.',
          createdAtIso: '2026-11-20T09:30:00.000',
        ),
      ],
    ),
  };

  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final merged = Map<String, StoreRatingSummary>.from(_initialSeedRatings());
      for (final entry in decoded.entries) {
        if (entry.value is Map<String, dynamic>) {
          merged[entry.key] = StoreRatingSummary.fromJson(
            entry.value as Map<String, dynamic>,
          );
        }
      }
      ratingsNotifier.value = merged;
    } catch (_) {
      // Ignora em ambientes sem plugin SharedPreferences disponível.
    }
  }

  /// Retorna o resumo consolidado da avaliação da loja, combinando os dados
  /// vindos do servidor/modelo com as avaliações recentes do cliente.
  static StoreRatingSummary summaryFor(StoreProfile store) {
    final key = storeKeyFor(store);
    final local = ratingsNotifier.value[key];
    if (local != null) {
      if (store.reviewCount > local.reviewCount && store.rating > 0) {
        return StoreRatingSummary(
          rating: store.rating,
          reviewCount: store.reviewCount,
          reviews: local.reviews,
        );
      }
      return local;
    }
    return StoreRatingSummary(
      rating: store.rating,
      reviewCount: store.reviewCount,
    );
  }

  /// Registra uma avaliação (1 a 5 estrelas) feita pelo cliente na loja.
  static Future<StoreRatingSummary> submitReview({
    required StoreProfile store,
    required int stars,
    String comment = '',
    String authorName = 'Cliente eTem',
  }) async {
    final clampedStars = stars.clamp(1, 5);
    final key = storeKeyFor(store);
    final current = summaryFor(store);

    final newCount = current.reviewCount + 1;
    final weightedAvg = current.reviewCount > 0
        ? ((current.rating * current.reviewCount) + clampedStars) / newCount
        : clampedStars.toDouble();
    final roundedAvg = double.parse(weightedAvg.toStringAsFixed(1));

    final entry = StoreReviewEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      storeKey: key,
      authorName: authorName.trim().isEmpty ? 'Cliente eTem' : authorName.trim(),
      stars: clampedStars,
      comment: comment.trim(),
      createdAtIso: DateTime.now().toIso8601String(),
    );

    final updatedSummary = StoreRatingSummary(
      rating: roundedAvg,
      reviewCount: newCount,
      reviews: [entry, ...current.reviews],
    );

    final nextMap = Map<String, StoreRatingSummary>.from(ratingsNotifier.value)
      ..[key] = updatedSummary;
    ratingsNotifier.value = nextMap;

    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode({
        for (final item in nextMap.entries) item.key: item.value.toJson(),
      });
      await prefs.setString(_prefsKey, encoded);
    } catch (_) {}

    if (store.ownerUid.trim().isNotEmpty && Firebase.apps.isNotEmpty) {
      await _syncRatingToFirestore(
        ownerUid: store.ownerUid.trim(),
        entry: entry,
        rating: roundedAvg,
        reviewCount: newCount,
      );
    }

    return updatedSummary;
  }

  static Future<void> _syncRatingToFirestore({
    required String ownerUid,
    required StoreReviewEntry entry,
    required double rating,
    required int reviewCount,
  }) async {
    try {
      final firestore = FirebaseFirestore.instance;
      await firestore.collection('storeReviews').add({
        ...entry.toJson(),
        'ownerUid': ownerUid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await firestore.collection('storeProfiles').doc(ownerUid).set({
        'rating': rating,
        'reviewCount': reviewCount,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      final products = await firestore
          .collection('storeProducts')
          .where('ownerUid', isEqualTo: ownerUid)
          .get();
      for (var start = 0; start < products.docs.length; start += 450) {
        final batch = firestore.batch();
        for (final doc in products.docs.skip(start).take(450)) {
          batch.update(doc.reference, {
            'storeRating': rating,
            'storeReviewCount': reviewCount,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        await batch.commit();
      }
    } catch (_) {
      // Falha silenciosa em modo offline/regras restritas; cache local já atualizado.
    }
  }
}
