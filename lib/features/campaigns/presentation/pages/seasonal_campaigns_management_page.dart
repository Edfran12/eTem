import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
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
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Gestão de Temporadas',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.darkTeal,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
        actions: [
          IconButton(
            tooltip: 'Avaliar inscrições de lojistas',
            icon: const Icon(
              Icons.fact_check_outlined,
              color: AppColors.primaryGreen,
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
            icon: const Icon(Icons.refresh_rounded, color: AppColors.darkTeal),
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
                        MaterialPageRoute(
                          builder: (_) => const SeasonalCampaignEditorPage(),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(18),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_circle_outline_rounded, color: Colors.white, size: 24),
                          SizedBox(width: 10),
                          Text(
                            'Criar Nova Temporada',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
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
                  const Text(
                    'Temporadas Cadastradas',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkTeal,
                    ),
                  ),
                  Text(
                    '${campaigns.length} cadastradas • ${campaigns.where((c) => c.isActive).length} ativas',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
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
                        const Icon(Icons.beach_access_rounded, size: 48, color: Color(0xFF94A3B8)),
                        const SizedBox(height: 12),
                        const Text(
                          'Nenhuma temporada cadastrada.',
                          style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600),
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
                        MaterialPageRoute(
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
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir Temporada?'),
        content: Text('Tem certeza que deseja remover a temporada "${campaign.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE11D48)),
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
    showDialog(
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
            style: FilledButton.styleFrom(backgroundColor: AppColors.primaryGreen),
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
    final lifecycle = campaign.effectiveLifecycleStatus();
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: campaign.isActive
              ? campaign.accentColor.withValues(alpha: 0.35)
              : const Color(0xFFE2E8F0),
          width: campaign.isActive ? 1.5 : 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06073B3A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Linha Topo: Ícone + Título + Status Ativo/Inativo e Switch
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: campaign.backgroundColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(campaign.iconEmoji, style: const TextStyle(fontSize: 22)),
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
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.darkTeal,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: campaign.isActive
                                  ? const Color(0xFF22C55E).withValues(alpha: 0.15)
                                  : const Color(0xFF94A3B8).withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              lifecycle.label.toUpperCase(),
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: campaign.isPubliclyVisible()
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFF475569),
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
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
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
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
            const SizedBox(height: 10),

            // Informações: Banner & Categorias
            Row(
              children: [
                Icon(
                  campaign.useBannerImage ? Icons.image_rounded : Icons.brush_rounded,
                  size: 15,
                  color: const Color(0xFF64748B),
                ),
                const SizedBox(width: 4),
                Text(
                  campaign.useBannerImage ? 'Banner com Imagem' : 'Banner Gradiente',
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 14),
                const Icon(Icons.category_rounded, size: 15, color: Color(0xFF64748B)),
                const SizedBox(width: 4),
                Text(
                  '${campaign.relatedCategories.length} categorias',
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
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
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      cat,
                      style: const TextStyle(fontSize: 10.5, color: AppColors.darkTeal, fontWeight: FontWeight.w700),
                    ),
                  );
                }).toList(),
              ),
            ],

            const SizedBox(height: 10),

            // Ações: Status, Avaliar, Editar e Excluir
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
                      children: const [
                        Icon(
                          Icons.swap_horiz_rounded,
                          size: 16,
                          color: AppColors.primaryGreen,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Status',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onReviewSubmissions,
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
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.darkTeal,
                  ),
                ),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text(
                    'Excluir',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFE11D48),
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
