import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/step_wizard_sheet.dart';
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
    this.initialSeasonId,
    super.key,
  });

  final String ownerUid;
  final String storeName;
  final StoreManagementRepository? storeRepository;
  final SeasonSubmissionsDataSource? submissionsRepository;
  final String? initialSeasonId;

  @override
  State<MerchantSeasonsPage> createState() => _MerchantSeasonsPageState();
}

class _MerchantSeasonsPageState extends State<MerchantSeasonsPage> {
  late final StoreManagementRepository _storeRepo;
  late final SeasonSubmissionsDataSource _subRepo;
  bool _didAutoOpenInitialSeason = false;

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
    final submittedByProductId = {
      for (final s in existingSubmissions.where((s) => s.seasonId == season.id))
        s.productId: s,
    };

    final sheetTokens = WizardThemeTokens.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetTokens.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final tokens = WizardThemeTokens.of(ctx);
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
                          color: tokens.border,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Inscrever produtos · ${season.title}',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: tokens.title,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Selecione itens já cadastrados no seu catálogo para enviar à avaliação administrativa.',
                      style: TextStyle(fontSize: 12.5, color: tokens.muted),
                    ),
                    const SizedBox(height: 14),
                    if (!snapshot.hasData &&
                        snapshot.connectionState == ConnectionState.waiting)
                      const Expanded(
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (products.isEmpty)
                      Expanded(
                        child: Center(
                          child: Text(
                            'Cadastre produtos na sua loja antes de inscrevê-los em uma temporada.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: tokens.muted),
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
                            final existingSub = submittedByProductId[product.id];
                            final alreadySubmitted = existingSub != null;
                            return Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: tokens.cardBg,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: tokens.border),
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
                                                  _fallbackIcon(tokens),
                                            )
                                          : _fallbackIcon(tokens),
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
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: tokens.title,
                                          ),
                                        ),
                                        Text(
                                          '${product.category} · ${product.price}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: tokens.brandGreen,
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
                                        color: existingSub.status ==
                                                SubmissionStatus.approved
                                            ? tokens.softGreenBg
                                            : (tokens.isDark
                                                  ? const Color(0xFF33260B)
                                                  : const Color(0xFFFEF3C7)),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            existingSub.status ==
                                                    SubmissionStatus.approved
                                                ? Icons.check_circle_rounded
                                                : Icons.hourglass_top_rounded,
                                            size: 13,
                                            color: existingSub.status ==
                                                    SubmissionStatus.approved
                                                ? tokens.brandGreen
                                                : (tokens.isDark
                                                      ? const Color(0xFFFBBF24)
                                                      : const Color(0xFFD97706)),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            existingSub.status ==
                                                    SubmissionStatus.pending
                                                ? 'Pendente'
                                                : existingSub.status.label,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              color: existingSub.status ==
                                                      SubmissionStatus.approved
                                                  ? tokens.brandGreen
                                                  : (tokens.isDark
                                                        ? const Color(
                                                            0xFFFDE68A,
                                                          )
                                                        : const Color(
                                                            0xFFD97706,
                                                          )),
                                            ),
                                          ),
                                        ],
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
                                                duration: const Duration(
                                                  seconds: 6,
                                                ),
                                                behavior:
                                                    SnackBarBehavior.floating,
                                                content: Text(
                                                  '"${product.name}" enviado para validação em ${season.title}. '
                                                  'A aprovação leva alguns minutos — aguarde enquanto o produto fica pendente.',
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

  Widget _fallbackIcon(WizardThemeTokens tokens) => Container(
    color: tokens.softGreenBg,
    alignment: Alignment.center,
    child: Icon(
      Icons.inventory_2_outlined,
      color: tokens.brandGreen,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: tokens.sheetBg,
        appBar: AppBar(
          title: Text(
            'Participação em Temporadas',
            style: TextStyle(
              color: tokens.title,
              fontWeight: FontWeight.w800,
            ),
          ),
          backgroundColor: tokens.headerBg,
          foregroundColor: tokens.title,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          bottom: TabBar(
            labelColor: tokens.brandGreen,
            unselectedLabelColor: tokens.muted,
            indicatorColor: tokens.brandGreen,
            dividerColor: tokens.border,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800),
            tabs: const [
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
                    if (widget.initialSeasonId != null &&
                        !_didAutoOpenInitialSeason) {
                      final target = relevant
                          .where((c) => c.id == widget.initialSeasonId)
                          .firstOrNull;
                      if (target != null) {
                        _didAutoOpenInitialSeason = true;
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) {
                            _openSubmitProductSheet(target, submissions);
                          }
                        });
                      }
                    }
                    if (relevant.isEmpty) {
                      return Center(
                        child: Text(
                          'Nenhuma temporada disponível no momento.',
                          style: TextStyle(color: tokens.muted),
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
                        final seasonSubs = submissions
                            .where((s) => s.seasonId == season.id)
                            .toList();
                        final myCount = seasonSubs.length;
                        final pendingSubs = seasonSubs
                            .where((s) => s.status == SubmissionStatus.pending)
                            .toList();

                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: tokens.cardBg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: canRegister
                                  ? tokens.brandGreen.withValues(alpha: 0.45)
                                  : tokens.border,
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
                                      style: TextStyle(
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w800,
                                        color: tokens.title,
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
                                          ? tokens.softGreenBg
                                          : tokens.subtleBg,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      lifecycle.label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: canRegister
                                            ? tokens.brandGreen
                                            : tokens.muted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                season.description,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: tokens.body,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 12,
                                runSpacing: 6,
                                children: [
                                  _dateChip(
                                    tokens,
                                    Icons.how_to_reg_outlined,
                                    'Inscrições: ${_formatDate(season.registrationStartDate)} - ${_formatDate(season.registrationEndDate)}',
                                  ),
                                  _dateChip(
                                    tokens,
                                    Icons.rocket_launch_outlined,
                                    'Lançamento: ${_formatDate(season.effectiveLaunchDate)}',
                                  ),
                                  _dateChip(
                                    tokens,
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
                                    color: tokens.subtleBg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: tokens.border),
                                  ),
                                  child: Text(
                                    'Regras: ${season.rules}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: tokens.body,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                              if (pendingSubs.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: tokens.isDark
                                        ? const Color(0xFF2D220A)
                                        : const Color(0xFFFFFBEB),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: tokens.isDark
                                          ? const Color(0xFF78510B)
                                          : const Color(0xFFFDE68A),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.hourglass_top_rounded,
                                            size: 15,
                                            color: tokens.isDark
                                                ? const Color(0xFFFBBF24)
                                                : const Color(0xFFD97706),
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              'Aguardando validação (leva alguns minutos para aprovação)',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w800,
                                                color: tokens.isDark
                                                    ? const Color(0xFFFDE68A)
                                                    : const Color(0xFFB45309),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: [
                                          for (final pending in pendingSubs)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: tokens.isDark
                                                    ? const Color(0xFF1F1707)
                                                    : Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                border: Border.all(
                                                  color: tokens.isDark
                                                      ? const Color(0xFF92610E)
                                                      : const Color(0xFFFCD34D),
                                                ),
                                              ),
                                              child: Text(
                                                '${pending.productName} · Pendente',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: tokens.isDark
                                                      ? const Color(0xFFFDE68A)
                                                      : const Color(0xFF92400E),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Text(
                                    '$myCount ${myCount == 1 ? 'produto inscrito' : 'produtos inscritos'}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: tokens.muted,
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
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                            'Você ainda não enviou produtos para avaliação em temporadas.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: tokens.muted),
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
                              tokens.softGreenBg,
                              tokens.brandGreen,
                            ),
                            SubmissionStatus.rejected => (
                              tokens.isDark
                                  ? const Color(0xFF3F1317)
                                  : const Color(0xFFFEE2E2),
                              tokens.isDark
                                  ? const Color(0xFFFCA5A5)
                                  : const Color(0xFFB91C1C),
                            ),
                            SubmissionStatus.changesRequested => (
                              tokens.isDark
                                  ? const Color(0xFF33260B)
                                  : const Color(0xFFFEF3C7),
                              tokens.isDark
                                  ? const Color(0xFFFDE68A)
                                  : const Color(0xFFB45309),
                            ),
                            SubmissionStatus.pending => (
                              tokens.isDark
                                  ? const Color(0xFF0C2E42)
                                  : const Color(0xFFE0F2FE),
                              tokens.isDark
                                  ? const Color(0xFF7DD3FC)
                                  : const Color(0xFF0369A1),
                            ),
                          };

                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: tokens.cardBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: tokens.border),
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
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: tokens.title,
                                            ),
                                          ),
                                          Text(
                                            'Temporada: ${sub.seasonTitle} · ${sub.productPrice}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: tokens.muted,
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

  Widget _dateChip(WizardThemeTokens tokens, IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: tokens.brandGreen),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: tokens.body,
          ),
        ),
      ],
    );
  }
}
