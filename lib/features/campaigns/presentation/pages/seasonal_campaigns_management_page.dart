import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/step_wizard_sheet.dart';
import '../../data/datasources/campaigns_store.dart';
import '../../domain/entities/campaign.dart';
import 'admin_season_review_page.dart';
import 'seasonal_campaign_editor_page.dart';

class SeasonalCampaignsManagementPage extends StatefulWidget {
  const SeasonalCampaignsManagementPage({this.adminUid = '', super.key});

  final String adminUid;

  @override
  State<SeasonalCampaignsManagementPage> createState() =>
      _SeasonalCampaignsManagementPageState();
}

class _SeasonalCampaignsManagementPageState
    extends State<SeasonalCampaignsManagementPage> {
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
          'Gestão de Temporadas',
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
            tooltip: 'Avaliar inscrições de lojistas',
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
        builder: (context, campaigns, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
            children: [
              // Botão Principal: Criar Nova Temporada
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
                              'Criar Nova Temporada',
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

              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Temporadas Cadastradas',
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
                      '${campaigns.length} cadastradas • ${campaigns.where((c) => c.isActive).length} ativas',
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

              if (campaigns.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Icon(
                          Icons.beach_access_rounded,
                          size: 48,
                          color: tokens.muted,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Nenhuma temporada cadastrada.',
                          style: TextStyle(
                            color: tokens.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () => CampaignsStore.resetToDefaults(),
                          child: const Text('Carregar temporadas de exemplo'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...campaigns.map((camp) {
                  return _CampaignManagementCard(
                    campaign: camp,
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
        title: const Text('Excluir Temporada?'),
        content: Text(
          'Tem certeza que deseja remover a temporada "${campaign.title}"?',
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
                  content: Text('Temporada "${campaign.title}" excluída.'),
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
        title: const Text('Restaurar Temporadas?'),
        content: const Text(
          'Isso restaurará as campanhas padrão: Consciência Negra, Verão, Inverno e Natal.',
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
    required this.onToggleActive,
    required this.onChangeLifecycle,
    required this.onReviewSubmissions,
    required this.onEdit,
    required this.onDelete,
  });

  final Campaign campaign;
  final ValueChanged<bool> onToggleActive;
  final ValueChanged<SeasonLifecycleStatus> onChangeLifecycle;
  final VoidCallback onReviewSubmissions;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final lifecycle = campaign.effectiveLifecycleStatus();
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
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              campaign.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: tokens.title,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: campaign.isPubliclyVisible()
                                  ? tokens.softGreenBg
                                  : tokens.subtleBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              lifecycle.label.toUpperCase(),
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: campaign.isPubliclyVisible()
                                    ? tokens.brandGreen
                                    : tokens.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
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

            Row(
              children: [
                Icon(
                  campaign.useBannerImage
                      ? Icons.image_rounded
                      : Icons.brush_rounded,
                  size: 15,
                  color: tokens.muted,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    campaign.useBannerImage
                        ? 'Banner com Imagem'
                        : 'Banner Gradiente',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: tokens.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Icon(Icons.category_rounded, size: 15, color: tokens.muted),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    '${campaign.relatedCategories.length} categorias',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: tokens.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            if (campaign.relatedCategories.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: campaign.relatedCategories.take(4).map((cat) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.subtleBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: tokens.border),
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: tokens.body,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],

            const SizedBox(height: 10),

            Wrap(
              alignment: WrapAlignment.end,
              spacing: 4,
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
                      horizontal: 10,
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
      ),
    );
  }
}
