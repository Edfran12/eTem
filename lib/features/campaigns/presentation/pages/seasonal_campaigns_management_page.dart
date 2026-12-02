import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/step_wizard_sheet.dart';
import '../../data/datasources/campaigns_store.dart';
import '../../domain/entities/campaign.dart';
import 'admin_season_review_page.dart';
import 'seasonal_campaign_editor_page.dart';

enum _CollectionAdminFilter {
  all('Todas'),
  promotional('Promocionais'),
  thematic('Temáticas'),
  heroCarousel('Carrossel Home');

  const _CollectionAdminFilter(this.label);
  final String label;
}

class SeasonalCampaignsManagementPage extends StatefulWidget {
  const SeasonalCampaignsManagementPage({this.adminUid = '', super.key});

  final String adminUid;

  @override
  State<SeasonalCampaignsManagementPage> createState() =>
      _SeasonalCampaignsManagementPageState();
}

class _SeasonalCampaignsManagementPageState
    extends State<SeasonalCampaignsManagementPage> {
  _CollectionAdminFilter _filter = _CollectionAdminFilter.all;

  @override
  void initState() {
    super.initState();
    CampaignsStore.migrateLegacyIfNeeded();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    return Scaffold(
      backgroundColor: tokens.sheetBg,
      appBar: AppBar(
        title: Text(
          'Gestão de Coleções',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: tokens.title,
          ),
        ),
        backgroundColor: tokens.headerBg,
        foregroundColor: tokens.title,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: tokens.border, height: 1),
        ),
        actions: [
          IconButton(
            tooltip: tokens.isDark ? 'Ativar tema claro' : 'Ativar tema escuro',
            icon: Icon(
              tokens.isDark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
              color: tokens.brandGreen,
            ),
            onPressed: AppTheme.toggleThemeMode,
          ),
          IconButton(
            tooltip: 'Avaliar produtos inscritos',
            icon: Icon(
              Icons.fact_check_outlined,
              color: tokens.brandGreen,
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      AdminSeasonReviewPage(adminUid: widget.adminUid),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Restaurar padrões',
            icon: Icon(Icons.refresh_rounded, color: tokens.title),
            onPressed: () => _confirmReset(context),
          ),
        ],
      ),
      body: ValueListenableBuilder<List<Campaign>>(
        valueListenable: CampaignsStore.campaignsNotifier,
        builder: (context, rawCampaigns, _) {
          final ordered = List<Campaign>.from(rawCampaigns)
            ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
          final filtered = ordered.where((c) {
            return switch (_filter) {
              _CollectionAdminFilter.all => true,
              _CollectionAdminFilter.promotional =>
                c.effectiveCollectionType == CollectionType.promotional,
              _CollectionAdminFilter.thematic =>
                c.effectiveCollectionType == CollectionType.thematic,
              _CollectionAdminFilter.heroCarousel => c.showInHeroCarousel,
            };
          }).toList();
          final heroCount = ordered
              .where((c) => c.isPubliclyVisible() && c.showInHeroCarousel)
              .length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
            children: [
              // Botão Principal: Criar Nova Coleção
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF00A86B), Color(0xFF0D9488)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x2400A86B),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SeasonalCampaignEditorPage(),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(18),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_circle_outline_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                          SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              'Criar Nova Coleção',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Filtros rápidos por tipo e destaque
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _CollectionAdminFilter.values.map((item) {
                    final selected = _filter == item;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(item.label),
                        selected: selected,
                        showCheckmark: false,
                        selectedColor: tokens.chipSelectedBg,
                        backgroundColor: tokens.cardBg,
                        side: BorderSide(
                          color: selected ? tokens.brandGreen : tokens.border,
                        ),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: selected ? tokens.brandGreen : tokens.body,
                        ),
                        onSelected: (_) => setState(() => _filter = item),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Coleções Cadastradas',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: tokens.title,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '${ordered.length} total • $heroCount no carrossel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: tokens.muted,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              if (filtered.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Icon(
                          Icons.collections_bookmark_outlined,
                          size: 48,
                          color: tokens.muted,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          ordered.isEmpty
                              ? 'Nenhuma coleção cadastrada.'
                              : 'Nenhuma coleção neste filtro.',
                          style: TextStyle(
                            color: tokens.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (ordered.isEmpty)
                          TextButton(
                            onPressed: () => CampaignsStore.resetToDefaults(),
                            child: const Text('Carregar coleções de exemplo'),
                          )
                        else
                          TextButton(
                            onPressed: () => setState(
                              () => _filter = _CollectionAdminFilter.all,
                            ),
                            child: const Text('Mostrar todas'),
                          ),
                      ],
                    ),
                  ),
                )
              else
                ...filtered.map((camp) {
                  final globalIndex = ordered.indexWhere(
                    (item) => item.id == camp.id,
                  );
                  return _CampaignManagementCard(
                    campaign: camp,
                    canMoveUp: globalIndex > 0,
                    canMoveDown:
                        globalIndex >= 0 && globalIndex < ordered.length - 1,
                    onMoveUp: () => CampaignsStore.moveDisplayOrder(camp.id, -1),
                    onMoveDown: () =>
                        CampaignsStore.moveDisplayOrder(camp.id, 1),
                    onToggleHeroCarousel: (val) =>
                        CampaignsStore.setShowInHeroCarousel(camp.id, val),
                    onToggleActive: (val) {
                      CampaignsStore.toggleActive(camp.id, val);
                    },
                    onChangeLifecycle: (nextStatus) {
                      CampaignsStore.updateLifecycleStatus(camp.id, nextStatus);
                    },
                    onReviewSubmissions: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => AdminSeasonReviewPage(
                            adminUid: widget.adminUid,
                            initialSeasonId: camp.id,
                          ),
                        ),
                      );
                    },
                    onEdit: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SeasonalCampaignEditorPage(
                            initialCampaign: camp,
                          ),
                        ),
                      );
                    },
                    onDelete: () => _confirmDelete(context, camp),
                  );
                }),
            ],
          );
        },
      ),
    );
  }

  void _confirmDelete(BuildContext context, Campaign campaign) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir Coleção?'),
        content: Text(
          'Tem certeza que deseja remover a coleção "${campaign.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
            ),
            onPressed: () {
              CampaignsStore.deleteCampaign(campaign.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Coleção "${campaign.title}" excluída.'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: AppColors.darkTeal,
                ),
              );
            },
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
  }

  void _confirmReset(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restaurar Coleções?'),
        content: const Text(
          'Isso restaurará as coleções padrão: Consciência Negra, Natal, Verão e Inverno.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
            ),
            onPressed: () {
              CampaignsStore.resetToDefaults();
              Navigator.pop(ctx);
            },
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );
  }
}

class _CampaignManagementCard extends StatelessWidget {
  const _CampaignManagementCard({
    required this.campaign,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onToggleHeroCarousel,
    required this.onToggleActive,
    required this.onChangeLifecycle,
    required this.onReviewSubmissions,
    required this.onEdit,
    required this.onDelete,
  });

  final Campaign campaign;
  final bool canMoveUp;
  final bool canMoveDown;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final ValueChanged<bool> onToggleHeroCarousel;
  final ValueChanged<bool> onToggleActive;
  final ValueChanged<SeasonLifecycleStatus> onChangeLifecycle;
  final VoidCallback onReviewSubmissions;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final lifecycle = campaign.effectiveLifecycleStatus();
    final type = campaign.effectiveCollectionType;
    final isPromo = type == CollectionType.promotional;
    final productCount = {
      ...campaign.approvedProductIds,
      ...campaign.participantProductIds,
      ...campaign.featuredProductIds,
    }.length;
    final storeCount = campaign.participantStoreNames.toSet().length;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: tokens.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: campaign.isActive
              ? tokens.brandGreen.withValues(alpha: 0.45)
              : tokens.border,
          width: campaign.isActive ? 1.4 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: tokens.isDark ? 0.25 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: tokens.isDark
                        ? tokens.softGreenBg
                        : campaign.backgroundColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    campaign.iconEmoji,
                    style: const TextStyle(fontSize: 22),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        campaign.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: tokens.title,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _StatusPill(
                            label: type.label,
                            bg: isPromo
                                ? const Color(0xFFF59E0B).withValues(alpha: 0.16)
                                : tokens.subtleBg,
                            fg: isPromo
                                ? const Color(0xFFF59E0B)
                                : tokens.body,
                          ),
                          _StatusPill(
                            label: lifecycle.label.toUpperCase(),
                            bg: campaign.isPubliclyVisible()
                                ? tokens.softGreenBg
                                : tokens.subtleBg,
                            fg: campaign.isPubliclyVisible()
                                ? tokens.brandGreen
                                : tokens.muted,
                          ),
                          if (campaign.showInHeroCarousel)
                            _StatusPill(
                              label: 'CARROSSEL HOME',
                              bg: const Color(0xFF0284C7)
                                  .withValues(alpha: 0.16),
                              fg: tokens.isDark
                                  ? const Color(0xFF7DD3FC)
                                  : const Color(0xFF0369A1),
                            ),
                        ],
                      ),
                      if (campaign.subtitle.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          campaign.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.muted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: campaign.isActive,
                  activeTrackColor: AppColors.primaryGreen,
                  onChanged: onToggleActive,
                ),
              ],
            ),

            const SizedBox(height: 12),
            Divider(height: 1, color: tokens.border),
            const SizedBox(height: 10),

            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _MetaInfo(
                  icon: Icons.storefront_outlined,
                  label: '$storeCount lojas',
                  color: tokens.muted,
                ),
                _MetaInfo(
                  icon: Icons.inventory_2_outlined,
                  label: '$productCount produtos',
                  color: tokens.muted,
                ),
                _MetaInfo(
                  icon: Icons.category_rounded,
                  label: '${campaign.relatedCategories.length} categorias',
                  color: tokens.muted,
                ),
                _MetaInfo(
                  icon: campaign.allowStoreParticipation
                      ? Icons.check_circle_outline_rounded
                      : Icons.block_rounded,
                  label: campaign.allowStoreParticipation
                      ? 'Aceita lojas'
                      : 'Fechada p/ lojas',
                  color: tokens.muted,
                ),
              ],
            ),

            const SizedBox(height: 10),

            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Subir na ordem',
                      visualDensity: VisualDensity.compact,
                      onPressed: canMoveUp ? onMoveUp : null,
                      icon: Icon(
                        Icons.arrow_upward_rounded,
                        size: 18,
                        color: canMoveUp ? tokens.title : tokens.border,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Descer na ordem',
                      visualDensity: VisualDensity.compact,
                      onPressed: canMoveDown ? onMoveDown : null,
                      icon: Icon(
                        Icons.arrow_downward_rounded,
                        size: 18,
                        color: canMoveDown ? tokens.title : tokens.border,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          onToggleHeroCarousel(!campaign.showInHeroCarousel),
                      style: TextButton.styleFrom(
                        foregroundColor: campaign.showInHeroCarousel
                            ? const Color(0xFFF59E0B)
                            : tokens.muted,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      icon: Icon(
                        campaign.showInHeroCarousel
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 17,
                      ),
                      label: Text(
                        campaign.showInHeroCarousel
                            ? 'No carrossel'
                            : 'Destacar',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 2,
                  children: [
                    PopupMenuButton<SeasonLifecycleStatus>(
                      onSelected: onChangeLifecycle,
                      itemBuilder: (_) => SeasonLifecycleStatus.values
                          .map(
                            (st) => PopupMenuItem(
                              value: st,
                              child: Text(st.label),
                            ),
                          )
                          .toList(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.swap_horiz_rounded,
                              size: 16,
                              color: tokens.brandGreen,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Status',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: tokens.brandGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: onReviewSubmissions,
                      style: TextButton.styleFrom(
                        foregroundColor: tokens.brandGreen,
                      ),
                      icon: const Icon(Icons.fact_check_outlined, size: 16),
                      label: const Text(
                        'Inscrições',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text(
                        'Editar',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: TextButton.styleFrom(foregroundColor: tokens.title),
                    ),
                    TextButton.icon(
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline, size: 16),
                      label: const Text(
                        'Excluir',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: tokens.isDark
                            ? const Color(0xFFFDA4AF)
                            : const Color(0xFFE11D48),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}

class _MetaInfo extends StatelessWidget {
  const _MetaInfo({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
