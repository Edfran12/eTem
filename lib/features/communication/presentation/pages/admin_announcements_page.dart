import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../campaigns/data/datasources/campaigns_store.dart';
import '../../../profile/data/repositories/store_repository.dart';
import '../../../profile/domain/entities/store_account_profile.dart';
import '../../data/repositories/communication_repository.dart';
import '../../domain/entities/admin_announcement.dart';

class AdminAnnouncementsPage extends StatefulWidget {
  const AdminAnnouncementsPage({
    required this.adminUid,
    this.repository,
    super.key,
  });

  final String adminUid;
  final CommunicationDataSource? repository;

  @override
  State<AdminAnnouncementsPage> createState() => _AdminAnnouncementsPageState();
}

class _AdminAnnouncementsPageState extends State<AdminAnnouncementsPage> {
  late final CommunicationDataSource _repo;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? CommunicationRepository();
  }

  Future<void> _openComposeDialog() async {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    final storeUidCtrl = TextEditingController();
    final storeNameCtrl = TextEditingController();
    var targetType = AnnouncementTargetType.allAdvertisers;
    var topic = AnnouncementTopic.general;
    var selectedSeasonId = '';
    var selectedSeasonTitle = '';
    final formKey = GlobalKey<FormState>();
    final seasons = CampaignsStore.campaignsNotifier.value;

    final result = await showDialog<AdminAnnouncement>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Novo Comunicado aos Lojistas'),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<AnnouncementTargetType>(
                      isExpanded: true,
                      initialValue: targetType,
                      decoration: const InputDecoration(
                        labelText: 'Destinatários',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: AnnouncementTargetType.values
                          .map(
                            (t) =>
                                DropdownMenuItem(value: t, child: Text(t.label)),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setDialogState(() => targetType = val);
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<AnnouncementTopic>(
                      isExpanded: true,
                      initialValue: topic,
                      decoration: const InputDecoration(
                        labelText: 'Assunto / Categoria',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: AnnouncementTopic.values
                          .map(
                            (t) =>
                                DropdownMenuItem(value: t, child: Text(t.label)),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setDialogState(() => topic = val);
                      },
                    ),
                    if (targetType == AnnouncementTargetType.specificStore) ...[
                      const SizedBox(height: 10),
                      StreamBuilder<Map<String, StoreAccountProfile>>(
                        stream: StoreRepository().watchStoreProfiles(),
                        builder: (ctx, snap) {
                          final entries =
                              (snap.data ?? const <String, StoreAccountProfile>{})
                                  .entries
                                  .toList();
                          if (entries.isNotEmpty) {
                            return DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: storeUidCtrl.text.isEmpty
                                  ? null
                                  : storeUidCtrl.text,
                              decoration: const InputDecoration(
                                labelText: 'Selecionar loja',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                              items: entries
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e.key,
                                      child: Text(e.value.name),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (uid) {
                                if (uid == null) return;
                                final match = entries.firstWhere(
                                  (e) => e.key == uid,
                                );
                                storeUidCtrl.text = uid;
                                storeNameCtrl.text = match.value.name;
                              },
                              validator: (v) =>
                                  (v == null || v.isEmpty) ? 'Obrigatório' : null,
                            );
                          }
                          return TextFormField(
                            controller: storeUidCtrl,
                            decoration: const InputDecoration(
                              labelText: 'UID da loja',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            validator: (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'Obrigatório'
                                    : null,
                          );
                        },
                      ),
                    ],
                    if (targetType == AnnouncementTargetType.season &&
                        seasons.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue:
                            selectedSeasonId.isEmpty ? null : selectedSeasonId,
                        decoration: const InputDecoration(
                          labelText: 'Temporada relacionada',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: seasons
                            .map(
                              (s) => DropdownMenuItem(
                                value: s.id,
                                child: Text(s.title),
                              ),
                            )
                            .toList(),
                        onChanged: (id) {
                          if (id == null) return;
                          final s = seasons.firstWhere((e) => e.id == id);
                          selectedSeasonId = s.id;
                          selectedSeasonTitle = s.title;
                        },
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Título do comunicado',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Obrigatório' : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: bodyCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Mensagem aos lojistas',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Obrigatório' : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton.icon(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(
                  ctx,
                  AdminAnnouncement(
                    id: '',
                    title: titleCtrl.text.trim(),
                    body: bodyCtrl.text.trim(),
                    targetType: targetType,
                    topic: topic,
                    createdByUid: widget.adminUid,
                    createdAt: DateTime.now(),
                    targetStoreUid: storeUidCtrl.text.trim(),
                    targetStoreName: storeNameCtrl.text.trim(),
                    targetSeasonId: selectedSeasonId,
                    targetSeasonTitle: selectedSeasonTitle,
                  ),
                );
              },
              icon: const Icon(Icons.send_rounded, size: 17),
              label: const Text('Enviar'),
            ),
          ],
        ),
      ),
    );

    titleCtrl.dispose();
    bodyCtrl.dispose();
    storeUidCtrl.dispose();
    storeNameCtrl.dispose();

    if (result == null) return;
    await _repo.publishAnnouncement(result);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Comunicado enviado e notificações disparadas!'),
          backgroundColor: AppColors.darkTeal,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Central de Comunicados',
          style: TextStyle(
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openComposeDialog,
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.campaign_rounded),
        label: const Text(
          'Enviar comunicado',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: StreamBuilder<List<AdminAnnouncement>>(
        stream: _repo.watchAnnouncements(
          userRole: 'admin',
          userUid: widget.adminUid,
        ),
        builder: (context, snapshot) {
          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data ?? const [];
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Nenhum comunicado enviado ainda. Toque em "Enviar comunicado" para avisar lojas sobre prazos, temporadas e aprovações.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF64748B)),
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = items[index];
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
                            item.targetType.label,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          item.topic.label,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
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
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
