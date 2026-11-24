import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../../profile/data/repositories/store_repository.dart';
import '../../data/datasources/campaigns_store.dart';
import '../../data/repositories/season_submissions_repository.dart';
import '../../domain/entities/campaign.dart';
import '../../domain/entities/season_submission.dart';

class AdminSeasonReviewPage extends StatefulWidget {
  const AdminSeasonReviewPage({
    required this.adminUid,
    this.initialSeasonId,
    this.submissionsRepository,
    this.storeRepository,
    super.key,
  });

  final String adminUid;
  final String? initialSeasonId;
  final SeasonSubmissionsDataSource? submissionsRepository;
  final StoreManagementRepository? storeRepository;

  @override
  State<AdminSeasonReviewPage> createState() => _AdminSeasonReviewPageState();
}

class _AdminSeasonReviewPageState extends State<AdminSeasonReviewPage> {
  late final SeasonSubmissionsDataSource _repo;
  late final StoreManagementRepository _storeRepo;
  String? _selectedSeasonId;
  SubmissionStatus? _statusFilter;

  @override
  void initState() {
    super.initState();
    _repo = widget.submissionsRepository ?? SeasonSubmissionsRepository();
    _storeRepo = widget.storeRepository ?? StoreRepository();
    _selectedSeasonId = widget.initialSeasonId;
  }

  Future<String?> _promptReason({
    required String title,
    required String label,
    required String confirmLabel,
  }) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: label,
              border: const OutlineInputBorder(),
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Campo obrigatório.' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx, controller.text.trim());
            },
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _openAddManualProductModal() async {
    final seasons = CampaignsStore.campaignsNotifier.value;
    if (seasons.isEmpty) return;

    var chosenSeason = seasons.firstWhere(
      (s) => s.id == _selectedSeasonId,
      orElse: () => seasons.first,
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.92,
        builder: (ctx, scrollController) => StatefulBuilder(
          builder: (ctx, setModalState) => Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Adicionar produto manualmente à temporada',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkTeal,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<Campaign>(
                  isExpanded: true,
                  initialValue: chosenSeason,
                  decoration: const InputDecoration(
                    labelText: 'Temporada de destino',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: seasons
                      .map(
                        (s) => DropdownMenuItem(value: s, child: Text(s.title)),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setModalState(() => chosenSeason = val);
                  },
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: StreamBuilder<List<Product>>(
                    stream: _storeRepo.watchPublishedProducts(),
                    builder: (ctx, snapshot) {
                      final products = snapshot.data ?? const <Product>[];
                      if (!snapshot.hasData &&
                          snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (products.isEmpty) {
                        return const Center(
                          child: Text(
                            'Nenhum produto publicado nas lojas.',
                            style: TextStyle(color: Color(0xFF64748B)),
                          ),
                        );
                      }
                      return ListView.separated(
                        controller: scrollController,
                        itemCount: products.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (ctx, idx) {
                          final product = products[idx];
                          return ListTile(
                            tileColor: const Color(0xFFF8FAFC),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            title: Text(
                              product.name,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '${product.store} · ${product.category} · ${product.price}',
                            ),
                            trailing: FilledButton(
                              onPressed: () async {
                                await _repo.addProductManuallyByAdmin(
                                  season: chosenSeason,
                                  product: product,
                                  adminUid: widget.adminUid,
                                );
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        '"${product.name}" adicionado em ${chosenSeason.title}.',
                                      ),
                                      backgroundColor: AppColors.darkTeal,
                                    ),
                                  );
                                }
                              },
                              child: const Text('Incluir'),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final seasons = CampaignsStore.campaignsNotifier.value;
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Avaliação de Inscrições',
          style: TextStyle(
            color: AppColors.darkTeal,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Adicionar produto manualmente',
            icon: const Icon(
              Icons.add_box_outlined,
              color: AppColors.primaryGreen,
            ),
            onPressed: _openAddManualProductModal,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: const Color(0xFFE2E8F0)),
        ),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Column(
              children: [
                DropdownButtonFormField<String?>(
                  isExpanded: true,
                  initialValue: _selectedSeasonId,
                  decoration: const InputDecoration(
                    labelText: 'Filtrar por temporada',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Todas as temporadas'),
                    ),
                    ...seasons.map(
                      (s) => DropdownMenuItem<String?>(
                        value: s.id,
                        child: Text(s.title),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _selectedSeasonId = v),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Todos'),
                        selected: _statusFilter == null,
                        onSelected: (_) => setState(() => _statusFilter = null),
                      ),
                      const SizedBox(width: 6),
                      ...SubmissionStatus.values.map(
                        (st) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(st.label),
                            selected: _statusFilter == st,
                            onSelected: (_) =>
                                setState(() => _statusFilter = st),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<SeasonSubmission>>(
              stream: _repo.watchAllSubmissions(seasonId: _selectedSeasonId),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Erro ao carregar inscrições: ${snapshot.error}'),
                  );
                }
                if (!snapshot.hasData &&
                    snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = (snapshot.data ?? const <SeasonSubmission>[])
                    .where(
                      (s) => _statusFilter == null || s.status == _statusFilter,
                    )
                    .toList();
                if (items.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'Nenhuma inscrição encontrada para os filtros atuais.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF64748B)),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final sub = items[index];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: SizedBox(
                                  width: 54,
                                  height: 54,
                                  child: sub.productImageUrl.trim().isNotEmpty
                                      ? Image.network(
                                          sub.productImageUrl.trim(),
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) =>
                                              _thumbFallback(),
                                        )
                                      : _thumbFallback(),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      sub.productName,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.darkTeal,
                                      ),
                                    ),
                                    Text(
                                      'Loja: ${sub.storeName} · ${sub.productPrice}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.primaryGreen,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      'Temporada: ${sub.seasonTitle} · Status: ${sub.status.label}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (sub.rejectionReason.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Justificativa: ${sub.rejectionReason}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFFB91C1C),
                              ),
                            ),
                          ],
                          if (sub.reviewNote.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Observação: ${sub.reviewNote}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: () => _repo.approveSubmission(
                                  submission: sub,
                                  adminUid: widget.adminUid,
                                ),
                                icon: const Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 16,
                                ),
                                label: const Text('Aprovar'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primaryGreen,
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final note = await _promptReason(
                                    title: 'Solicitar alterações',
                                    label: 'Quais ajustes o lojista deve fazer?',
                                    confirmLabel: 'Enviar solicitação',
                                  );
                                  if (note != null) {
                                    await _repo.requestChanges(
                                      submission: sub,
                                      adminUid: widget.adminUid,
                                      note: note,
                                    );
                                  }
                                },
                                icon: const Icon(
                                  Icons.edit_note_rounded,
                                  size: 16,
                                ),
                                label: const Text('Solicitar ajustes'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final reason = await _promptReason(
                                    title: 'Rejeitar inscrição',
                                    label: 'Justificativa da rejeição',
                                    confirmLabel: 'Confirmar rejeição',
                                  );
                                  if (reason != null) {
                                    await _repo.rejectSubmission(
                                      submission: sub,
                                      adminUid: widget.adminUid,
                                      reason: reason,
                                    );
                                  }
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFE11D48),
                                ),
                                icon: const Icon(Icons.close_rounded, size: 16),
                                label: const Text('Rejeitar'),
                              ),
                              TextButton.icon(
                                onPressed: () => _repo.removeProductFromSeason(
                                  submission: sub,
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFF64748B),
                                ),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 16,
                                ),
                                label: const Text('Remover'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _thumbFallback() => Container(
    color: const Color(0xFFE6F7F0),
    alignment: Alignment.center,
    child: const Icon(
      Icons.inventory_2_outlined,
      color: AppColors.primaryGreen,
    ),
  );
}
