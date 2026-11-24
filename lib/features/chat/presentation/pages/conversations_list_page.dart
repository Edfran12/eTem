import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/chat_repository.dart';
import '../../domain/entities/chat_conversation.dart';
import 'chat_room_page.dart';

class ConversationsListPage extends StatefulWidget {
  const ConversationsListPage({
    required this.currentUid,
    required this.currentUserName,
    this.currentUserRole = 'customer',
    this.repository,
    super.key,
  });

  final String currentUid;
  final String currentUserName;
  final String currentUserRole;
  final ChatDataSource? repository;

  @override
  State<ConversationsListPage> createState() => _ConversationsListPageState();
}

class _ConversationsListPageState extends State<ConversationsListPage> {
  late final ChatDataSource _repo;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? ChatRepository();
  }

  String _formatTimestamp(DateTime? date) {
    if (date == null) return '';
    final now = DateTime.now();
    final sameDay =
        date.year == now.year && date.month == now.month && date.day == now.day;
    if (sameDay) {
      return '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    }
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isMerchant = widget.currentUserRole == 'advertiser';
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          isMerchant ? 'Mensagens dos Clientes' : 'Mensagens',
          style: const TextStyle(
            color: AppColors.darkTeal,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: const Color(0xFFE2E8F0)),
        ),
      ),
      body: widget.currentUid.trim().isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Entre na sua conta para acompanhar suas conversas com as lojas.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF64748B)),
                ),
              ),
            )
          : StreamBuilder<List<ChatConversation>>(
              stream: _repo.watchUserConversations(widget.currentUid),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 44,
                            color: Color(0xFFE11D48),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Não foi possível carregar suas mensagens.\n${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Color(0xFF64748B)),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (!snapshot.hasData &&
                    snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final conversations = snapshot.data ?? const [];
                if (conversations.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE6F7F0),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: const Icon(
                              Icons.forum_outlined,
                              size: 38,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Nenhuma conversa iniciada',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.darkTeal,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isMerchant
                                ? 'Quando clientes enviarem dúvidas sobre produtos ou sobre sua loja, as conversas aparecerão aqui em tempo real.'
                                : 'Abra uma loja ou toque em "Perguntar na loja" em qualquer produto para iniciar um atendimento direto.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 13.5,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: conversations.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final conv = conversations[index];
                    final unread = conv.unreadCountFor(widget.currentUid);
                    final counterpart = conv.counterpartyNameFor(
                      widget.currentUid,
                    );
                    final showStoreAvatar =
                        widget.currentUid != conv.storeOwnerUid &&
                        conv.storeLogoUrl.trim().isNotEmpty;

                    return Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ChatRoomPage(
                                conversation: conv,
                                currentUid: widget.currentUid,
                                currentUserName: widget.currentUserName,
                                repository: _repo,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: unread > 0
                                  ? AppColors.primaryGreen.withValues(alpha: 0.45)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: const Color(0xFFE6F7F0),
                                backgroundImage: showStoreAvatar
                                    ? NetworkImage(conv.storeLogoUrl.trim())
                                    : null,
                                child: showStoreAvatar
                                    ? null
                                    : Icon(
                                        widget.currentUid == conv.storeOwnerUid
                                            ? Icons.person_rounded
                                            : Icons.storefront_rounded,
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
                                            counterpart,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.darkTeal,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          _formatTimestamp(conv.lastMessageAt),
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: unread > 0
                                                ? FontWeight.w800
                                                : FontWeight.w600,
                                            color: unread > 0
                                                ? AppColors.primaryGreen
                                                : const Color(0xFF94A3B8),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (conv.lastProductName.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.local_offer_outlined,
                                            size: 12,
                                            color: AppColors.primaryGreen,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              conv.lastProductName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.primaryGreen,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            conv.lastMessageText.isEmpty
                                                ? 'Conversa iniciada'
                                                : conv.lastMessageText,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: unread > 0
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: unread > 0
                                                  ? AppColors.darkTeal
                                                  : const Color(0xFF64748B),
                                            ),
                                          ),
                                        ),
                                        if (unread > 0) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryGreen,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              '$unread',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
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
            ),
    );
  }
}
