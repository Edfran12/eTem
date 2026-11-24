import 'package:cloud_firestore/cloud_firestore.dart';

enum SubmissionStatus {
  pending('pending', 'Em avaliação'),
  approved('approved', 'Aprovado'),
  rejected('rejected', 'Rejeitado'),
  changesRequested('changes_requested', 'Alteração solicitada');

  const SubmissionStatus(this.value, this.label);

  final String value;
  final String label;

  static SubmissionStatus fromValue(String? raw) {
    return SubmissionStatus.values.firstWhere(
      (item) => item.value == raw,
      orElse: () => SubmissionStatus.pending,
    );
  }
}

/// Representa a inscrição de um produto existente em uma temporada, sem
/// duplicar o produto no catálogo principal `storeProducts`.
class SeasonSubmission {
  const SeasonSubmission({
    required this.id,
    required this.seasonId,
    required this.seasonTitle,
    required this.productId,
    required this.storeOwnerUid,
    required this.storeName,
    required this.productName,
    this.productCategory = '',
    this.productPrice = '',
    this.productImageUrl = '',
    this.status = SubmissionStatus.pending,
    this.rejectionReason = '',
    this.reviewNote = '',
    this.addedManuallyByAdmin = false,
    this.resubmissionCount = 0,
    required this.submittedAt,
    this.reviewedAt,
    this.reviewedByUid = '',
  });

  final String id;
  final String seasonId;
  final String seasonTitle;
  final String productId;
  final String storeOwnerUid;
  final String storeName;
  final String productName;
  final String productCategory;
  final String productPrice;
  final String productImageUrl;
  final SubmissionStatus status;
  final String rejectionReason;
  final String reviewNote;
  final bool addedManuallyByAdmin;
  final int resubmissionCount;
  final DateTime submittedAt;
  final DateTime? reviewedAt;
  final String reviewedByUid;

  static String buildId(String seasonId, String productId) =>
      '${seasonId.trim()}_${productId.trim()}';

  bool get canMerchantResubmit =>
      status == SubmissionStatus.rejected ||
      status == SubmissionStatus.changesRequested;

  SeasonSubmission copyWith({
    SubmissionStatus? status,
    String? rejectionReason,
    String? reviewNote,
    bool? addedManuallyByAdmin,
    int? resubmissionCount,
    DateTime? submittedAt,
    DateTime? reviewedAt,
    String? reviewedByUid,
  }) {
    return SeasonSubmission(
      id: id,
      seasonId: seasonId,
      seasonTitle: seasonTitle,
      productId: productId,
      storeOwnerUid: storeOwnerUid,
      storeName: storeName,
      productName: productName,
      productCategory: productCategory,
      productPrice: productPrice,
      productImageUrl: productImageUrl,
      status: status ?? this.status,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      reviewNote: reviewNote ?? this.reviewNote,
      addedManuallyByAdmin: addedManuallyByAdmin ?? this.addedManuallyByAdmin,
      resubmissionCount: resubmissionCount ?? this.resubmissionCount,
      submittedAt: submittedAt ?? this.submittedAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewedByUid: reviewedByUid ?? this.reviewedByUid,
    );
  }

  static DateTime? _parseDate(Object? raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  factory SeasonSubmission.fromMap(String id, Map<String, dynamic> data) {
    return SeasonSubmission(
      id: id,
      seasonId: data['seasonId'] as String? ?? '',
      seasonTitle: data['seasonTitle'] as String? ?? '',
      productId: data['productId'] as String? ?? '',
      storeOwnerUid: data['storeOwnerUid'] as String? ?? '',
      storeName: data['storeName'] as String? ?? '',
      productName: data['productName'] as String? ?? '',
      productCategory: data['productCategory'] as String? ?? '',
      productPrice: data['productPrice'] as String? ?? '',
      productImageUrl: data['productImageUrl'] as String? ?? '',
      status: SubmissionStatus.fromValue(data['status'] as String?),
      rejectionReason: data['rejectionReason'] as String? ?? '',
      reviewNote: data['reviewNote'] as String? ?? '',
      addedManuallyByAdmin: data['addedManuallyByAdmin'] as bool? ?? false,
      resubmissionCount: (data['resubmissionCount'] as num?)?.toInt() ?? 0,
      submittedAt: _parseDate(data['submittedAt']) ?? DateTime.now(),
      reviewedAt: _parseDate(data['reviewedAt']),
      reviewedByUid: data['reviewedByUid'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
    'seasonId': seasonId,
    'seasonTitle': seasonTitle,
    'productId': productId,
    'storeOwnerUid': storeOwnerUid,
    'storeName': storeName,
    'productName': productName,
    'productCategory': productCategory,
    'productPrice': productPrice,
    'productImageUrl': productImageUrl,
    'status': status.value,
    'rejectionReason': rejectionReason,
    'reviewNote': reviewNote,
    'addedManuallyByAdmin': addedManuallyByAdmin,
    'resubmissionCount': resubmissionCount,
    'submittedAt': Timestamp.fromDate(submittedAt),
    if (reviewedAt != null) 'reviewedAt': Timestamp.fromDate(reviewedAt!),
    'reviewedByUid': reviewedByUid,
  };
}
