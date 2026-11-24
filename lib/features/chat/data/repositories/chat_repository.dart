import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../communication/data/repositories/communication_repository.dart';
import '../../../communication/domain/entities/app_notification.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../domain/entities/chat_conversation.dart';
import '../../domain/entities/chat_message.dart';

abstract interface class ChatDataSource {
  Stream<List<ChatConversation>> watchUserConversations(String uid);

  Stream<int> watchUnreadMessagesCount(String uid);

  Stream<List<ChatMessage>> watchMessages(String conversationId);

  Future<ChatConversation> getOrCreateConversation({
    required String customerUid,
    required String customerName,
    required String storeOwnerUid,
    required String storeName,
    String storeLogoUrl = '',
    Product? initialProduct,
  });

  Future<void> sendMessage({
    required ChatConversation conversation,
    required String senderUid,
    required String senderName,
    required String text,
    Product? product,
  });

  Future<void> markConversationRead({
    required String conversationId,
    required String uid,
  });
}

class ChatRepository implements ChatDataSource {
  ChatRepository({
    FirebaseFirestore? firestore,
    CommunicationRepository? communicationRepository,
  }) : _firestore = firestore,
       _communicationRepository = communicationRepository;

  static const _collection = 'conversations';
  static const _messagesSubcollection = 'messages';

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
  Stream<List<ChatConversation>> watchUserConversations(String uid) {
    final db = _db;
    if (db == null || uid.trim().isEmpty) {
      return Stream.value(const []);
    }
    return db
        .collection(_collection)
        .where('participants', arrayContains: uid.trim())
        .orderBy('lastMessageAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ChatConversation.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Stream<int> watchUnreadMessagesCount(String uid) {
    return watchUserConversations(uid).map(
      (list) => list.fold<int>(
        0,
        (total, conv) => total + conv.unreadCountFor(uid.trim()),
      ),
    );
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    final db = _db;
    if (db == null || conversationId.trim().isEmpty) {
      return Stream.value(const []);
    }
    return db
        .collection(_collection)
        .doc(conversationId.trim())
        .collection(_messagesSubcollection)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ChatMessage.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Future<ChatConversation> getOrCreateConversation({
    required String customerUid,
    required String customerName,
    required String storeOwnerUid,
    required String storeName,
    String storeLogoUrl = '',
    Product? initialProduct,
  }) async {
    final db = _db;
    if (db == null) {
      throw StateError('Firebase não inicializado para iniciar conversa.');
    }
    final cUid = customerUid.trim();
    final sUid = storeOwnerUid.trim();
    if (cUid.isEmpty || sUid.isEmpty) {
      throw ArgumentError('Participantes inválidos para a conversa.');
    }
    final convId = ChatConversation.buildConversationId(cUid, sUid);
    final ref = db.collection(_collection).doc(convId);
    final snap = await ref.get();
    if (snap.exists && snap.data() != null) {
      return ChatConversation.fromMap(snap.id, snap.data()!);
    }

    final participants = [cUid, sUid];
    final payload = <String, dynamic>{
      'participants': participants,
      'customerUid': cUid,
      'customerName': customerName.trim().isNotEmpty
          ? customerName.trim()
          : 'Cliente eTem',
      'storeOwnerUid': sUid,
      'storeName': storeName.trim().isNotEmpty ? storeName.trim() : 'Loja',
      'storeLogoUrl': storeLogoUrl.trim(),
      'lastMessageText': '',
      'lastSenderUid': '',
      'lastProductId': initialProduct?.id ?? '',
      'lastProductName': initialProduct?.name ?? '',
      'unreadCounts': {cUid: 0, sUid: 0},
      'createdAt': FieldValue.serverTimestamp(),
      'lastMessageAt': FieldValue.serverTimestamp(),
    };
    await ref.set(payload, SetOptions(merge: true));

    return ChatConversation(
      id: convId,
      participants: participants,
      customerUid: cUid,
      customerName: payload['customerName'] as String,
      storeOwnerUid: sUid,
      storeName: payload['storeName'] as String,
      storeLogoUrl: storeLogoUrl.trim(),
      lastProductId: initialProduct?.id ?? '',
      lastProductName: initialProduct?.name ?? '',
      unreadCounts: {cUid: 0, sUid: 0},
      lastMessageAt: DateTime.now(),
    );
  }

  @override
  Future<void> sendMessage({
    required ChatConversation conversation,
    required String senderUid,
    required String senderName,
    required String text,
    Product? product,
  }) async {
    final db = _db;
    if (db == null) {
      throw StateError('Firebase não inicializado para enviar mensagem.');
    }
    final trimmedText = text.trim();
    if (trimmedText.isEmpty) return;

    final sUid = senderUid.trim();
    final recipientUid = conversation.participants.firstWhere(
      (id) => id != sUid,
      orElse: () => sUid == conversation.customerUid
          ? conversation.storeOwnerUid
          : conversation.customerUid,
    );

    final convRef = db.collection(_collection).doc(conversation.id);
    final msgRef = convRef.collection(_messagesSubcollection).doc();
    final batch = db.batch();

    batch.set(msgRef, {
      'senderUid': sUid,
      'senderName': senderName.trim().isNotEmpty ? senderName.trim() : 'Usuário',
      'text': trimmedText,
      'productId': product?.id ?? '',
      'productName': product?.name ?? '',
      'productPrice': product?.price ?? '',
      'productImageUrl': product?.imageUrl ?? '',
      'readBy': [sUid],
      'createdAt': FieldValue.serverTimestamp(),
    });

    final convUpdate = <String, dynamic>{
      'participants': conversation.participants,
      'customerUid': conversation.customerUid,
      'customerName': conversation.customerName,
      'storeOwnerUid': conversation.storeOwnerUid,
      'storeName': conversation.storeName,
      'storeLogoUrl': conversation.storeLogoUrl,
      'lastMessageText': trimmedText,
      'lastSenderUid': sUid,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'unreadCounts.$sUid': 0,
      if (recipientUid.isNotEmpty)
        'unreadCounts.$recipientUid': FieldValue.increment(1),
    };
    if (product != null) {
      convUpdate['lastProductId'] = product.id;
      convUpdate['lastProductName'] = product.name;
    }

    batch.set(convRef, convUpdate, SetOptions(merge: true));
    await batch.commit();

    if (recipientUid.isNotEmpty) {
      try {
        await _comm.createNotification(
          AppNotification(
            id: '',
            recipientUid: recipientUid,
            title: sUid == conversation.storeOwnerUid
                ? '${conversation.storeName} respondeu você'
                : 'Nova mensagem de ${senderName.trim().isNotEmpty ? senderName.trim() : 'Cliente'}',
            body: trimmedText,
            type: AppNotificationType.chat,
            conversationId: conversation.id,
            productId: product?.id ?? '',
            createdAt: DateTime.now(),
          ),
        );
      } catch (_) {
        // Não bloqueia entrega da mensagem se notificação falhar.
      }
    }
  }

  @override
  Future<void> markConversationRead({
    required String conversationId,
    required String uid,
  }) async {
    final db = _db;
    if (db == null || conversationId.trim().isEmpty || uid.trim().isEmpty) {
      return;
    }
    await db.collection(_collection).doc(conversationId.trim()).update({
      'unreadCounts.${uid.trim()}': 0,
    });
  }
}
