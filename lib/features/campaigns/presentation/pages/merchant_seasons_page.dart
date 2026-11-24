import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../../profile/data/repositories/store_repository.dart';
import '../../data/datasources/campaigns_store.dart';
import '../../data/repositories/season_submissions_repository.dart';
import '../../domain/entities/campaign.dart';
import '../../domain/entities/season_submission.dart';

class MerchantSeasonsPage extends StatefulWidget {
  const MerchantSeasonsPage({
    required this.ownerUid,
    required this.storeName,
    this.storeRepository,
    this.submissionsRepository,
    super.key,
  });

  final String ownerUid;
  final String storeName;
  final StoreManagementRepository? storeRepository;
  final SeasonSubmissionsDataSource? submissionsRepository;

  @override
  State<MerchantSeasonsPage> createState() => _MerchantSeasonsPageState();
}

class _MerchantSeasonsPageState extends State<MerchantSeasonsPage> {
  late final StoreManagementRepository _storeRepo;
  late final SeasonSubmissionsDataSource _subRepo;

  @override
  void initState() {
    super.initState();
    _storeRepo = widget.storeRepository ?? StoreRepository();
    _subRepo = widget.submissionsRepository ?? SeasonSubmissionsRepository();
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'A definir';
    return '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  Future<void> _openSubmitProductSheet(
    Campaign season,
    List<SeasonSubmission> existingSubmissions,
  ) async {
    final submittedIds = existingSubmissions
        .where((s) => s.seasonId == season.id)
        .map((s) => s.productId)
        .toSet();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          maxChildSize: 0.92,
          minChildSize: 0.45,
          builder: (ctx, scrollController) => StreamBuilder<List<Product>>(
            stream: _storeRepo.watchProductsForOwner(widget.ownerUid),
            builder: (ctx, snapshot) {
              final products = snapshot.data ?? const <Product>[];
              return Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Inscrever produtos · ${season.title}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkTeal,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Selecione itens já cadastrados no seu catálogo para enviar à avaliação administrativa.',
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 14),
                    if (!snapshot.hasData &&
                        snapshot.connectionState == ConnectionState.waiting)
                      const Expanded(
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (products.isEmpty)
                      const Expanded(
                        child: Center(
                          child: Text(
                            'Cadastre produtos na sua loja antes de inscrevê-los em uma temporada.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF64748B)),
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: ListView.separated(
                          controller: scrollController,
                          itemCount: products.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (ctx, index) {
                            final product = products[index];
                            final alreadySubmitted = submittedIds.contains(
                              product.id,
                            );
                            return Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: SizedBox(
                                      width: 52,
                                      height: 52,
                                      child: product.imageUrl.isNotEmpty
                                          ? Image.network(
                                              product.imageUrl,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, _, _) =>
                                                  _fallbackIcon(),
                                            )
                                          : _fallbackIcon(),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          product.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.darkTeal,
                                          ),
                                        ),
                                        Text(
                                          '${product.category} · ${product.price}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.primaryGreen,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (alreadySubmitted)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE6F7F0),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        'Enviado',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primaryGreen,
                                        ),
                                      ),
                                    )
                                  else
                                    FilledButton(
                                      onPressed: () async {
                                        try {
                                          await _subRepo.submitProduct(
                                            season: season,
                                            product: product,
                                          );
                                          if (ctx.mounted) {
                                            Navigator.pop(ctx);
                                          }
                                          if (mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  '"${product.name}" enviado para avaliação em ${season.title}!',
                                                ),
                                                backgroundColor:
                                                    AppColors.darkTeal,
                                              ),
                                            );
                                          }
                                        } catch (error) {
                                          if (mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text('$error'),
                                                backgroundColor:
                                                    const Color(0xFFE11D48),
                                              ),
                                            );
                                          }
                                        }
                                      },
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.primaryGreen,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                      ),
                                      child: const Text(
                                        'Enviar',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _fallbackIcon() => Container(
    color: const Color(0xFFE6F7F0),
    alignment: Alignment.center,
    child: const Icon(
      Icons.inventory_2_outlined,
      color: AppColors.primaryGreen,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          title: const Text(
            'Participação em Temporadas',
            style: TextStyle(
              color: AppColors.darkTeal,
              fontWeight: FontWeight.w800,
            ),
          ),
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          bottom: const TabBar(
            labelColor: AppColors.primaryGreen,
            unselectedLabelColor: Color(0xFF64748B),
            indicatorColor: AppColors.primaryGreen,
            labelStyle: TextStyle(fontWeight: FontWeight.w800),
            tabs: [
              Tab(text: 'Temporadas'),
              Tab(text: 'Minhas Inscrições'),
            ],
          ),
        ),
        body: StreamBuilder<List<SeasonSubmission>>(
          stream: _subRepo.watchMerchantSubmissions(widget.ownerUid),
          builder: (context, subSnap) {
            final submissions = subSnap.data ?? const <SeasonSubmission>[];
            return TabBarView(
              children: [
                // Aba 1: Temporadas disponíveis e regras
                ValueListenableBuilder<List<Campaign>>(
                  valueListenable: CampaignsStore.campaignsNotifier,
                  builder: (context, allSeasons, _) {
                    final relevant = allSeasons
                        .where(
                          (c) =>
                              c.effectiveLifecycleStatus() !=
                              SeasonLifecycleStatus.canceled,
                        )
                        .toList();
                    if (relevant.isEmpty) {
                      return const Center(
                        child: Text(
                          'Nenhuma temporada disponível no momento.',
                          style: TextStyle(color: Color(0xFF64748B)),
                        ),
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: relevant.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final season = relevant[index];
                        final lifecycle = season.effectiveLifecycleStatus();
                        final canRegister = season.isOpenForRegistrations();
                        final myCount = submissions
                            .where((s) => s.seasonId == season.id)
                            .length;

                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: canRegister
                                  ? AppColors.primaryGreen.withValues(alpha: 0.45)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    season.iconEmoji,
                                    style: const TextStyle(fontSize: 22),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      season.title,
                                      style: const TextStyle(
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.darkTeal,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: canRegister
                                          ? const Color(0xFFE6F7F0)
                                          : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      lifecycle.label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: canRegister
                                            ? AppColors.primaryGreen
                                            : const Color(0xFF475569),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                season.description,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF475569),
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 12,
                                runSpacing: 6,
                                children: [
                                  _dateChip(
                                    Icons.how_to_reg_outlined,
                                    'Inscrições: ${_formatDate(season.registrationStartDate)} - ${_formatDate(season.registrationEndDate)}',
                                  ),
                                  _dateChip(
                                    Icons.rocket_launch_outlined,
                                    'Lançamento: ${_formatDate(season.effectiveLaunchDate)}',
                                  ),
                                  _dateChip(
                                    Icons.event_busy_outlined,
                                    'Encerramento: ${_formatDate(season.endDate)}',
                                  ),
                                ],
                              ),
                              if (season.rules.trim().isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: Text(
                                    'Regras: ${season.rules}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.darkTeal,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Text(
                                    '$myCount ${myCount == 1 ? 'produto inscrito' : 'produtos inscritos'}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                  const Spacer(),
                                  FilledButton.icon(
                                    onPressed: canRegister
                                        ? () => _openSubmitProductSheet(
                                            season,
                                            submissions,
                                          )
                                        : null,
                                    icon: const Icon(
                                      Icons.add_task_rounded,
                                      size: 17,
                                    ),
                                    label: Text(
                                      canRegister
                                          ? 'Inscrever produtos'
                                          : 'Inscrições indisponíveis',
                                    ),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.primaryGreen,
                                      foregroundColor: Colors.white,
                                    ),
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
                // Aba 2: Acompanhamento de inscrições do lojista
                subSnap.connectionState == ConnectionState.waiting &&
                        !subSnap.hasData
                    ? const Center(child: CircularProgressIndicator())
                    : submissions.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Text(
                            'Você ainda não enviou produtos para avaliação em temporadas.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF64748B)),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: submissions.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final sub = submissions[index];
                          final (badgeBg, badgeFg) = switch (sub.status) {
                            SubmissionStatus.approved => (
                              const Color(0xFFE6F7F0),
                              const Color(0xFF047857),
                            ),
                            SubmissionStatus.rejected => (
                              const Color(0xFFFEE2E2),
                              const Color(0xFFB91C1C),
                            ),
                            SubmissionStatus.changesRequested => (
                              const Color(0xFFFEF3C7),
                              const Color(0xFFB45309),
                            ),
                            SubmissionStatus.pending => (
                              const Color(0xFFE0F2FE),
                              const Color(0xFF0369A1),
                            ),
                          };

                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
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
                                            'Temporada: ${sub.seasonTitle} · ${sub.productPrice}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: badgeBg,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        sub.status.label,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: badgeFg,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (sub.rejectionReason.trim().isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Motivo da rejeição: ${sub.rejectionReason}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFFB91C1C),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                if (sub.reviewNote.trim().isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Observação da equipe: ${sub.reviewNote}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFFB45309),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                if (sub.canMerchantResubmit) ...[
                                  const SizedBox(height: 10),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: OutlinedButton.icon(
                                      onPressed: () async {
                                        final messenger = ScaffoldMessenger.of(
                                          context,
                                        );
                                        try {
                                          await _subRepo.resubmitProduct(
                                            submission: sub,
                                          );
                                          if (mounted) {
                                            messenger.showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'Produto reenviado para nova avaliação!',
                                                ),
                                                backgroundColor:
                                                    AppColors.darkTeal,
                                              ),
                                            );
                                          }
                                        } catch (error) {
                                          if (mounted) {
                                            messenger.showSnackBar(
                                              SnackBar(content: Text('$error')),
                                            );
                                          }
                                        }
                                      },
                                      icon: const Icon(
                                        Icons.refresh_rounded,
                                        size: 16,
                                      ),
                                      label: const Text(
                                        'Reenviar após ajustes',
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _dateChip(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.primaryGreen),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.darkTeal,
          ),
        ),
      ],
    );
  }
}
