import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../campaigns/data/datasources/campaigns_store.dart';
import '../../../campaigns/domain/entities/campaign.dart';
import '../../../campaigns/presentation/widgets/campaign_visual_style.dart';

/// Tela inicial dedicada ao lojista: ações rápidas da loja e campanhas liberadas
/// para adicionar produtos diretamente.
class MerchantHomeDashboard extends StatelessWidget {
  const MerchantHomeDashboard({
    required this.storeName,
    required this.onPublishProduct,
    required this.onOpenStorefront,
    required this.onOpenStoreManagement,
    required this.onOpenMessages,
    required this.onOpenSuppliers,
    required this.onOpenAllSeasons,
    required this.onAddProductToCampaign,
    super.key,
  });

  final String storeName;
  final VoidCallback onPublishProduct;
  final VoidCallback onOpenStorefront;
  final VoidCallback onOpenStoreManagement;
  final VoidCallback onOpenMessages;
  final VoidCallback onOpenSuppliers;
  final VoidCallback onOpenAllSeasons;
  final ValueChanged<Campaign> onAddProductToCampaign;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF082923) : Colors.white;
    final borderColor = isDark
        ? const Color(0xFF174E42)
        : const Color(0xFFE2ECE8);
    final titleColor = isDark ? const Color(0xFFF1F8F7) : AppColors.darkTeal;
    final mutedColor = isDark
        ? const Color(0xFF9BB8B8)
        : const Color(0xFF64748B);
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;
    final softGreenBg = isDark
        ? const Color(0xFF0E3D33)
        : const Color(0xFFE6F7F0);

    final effectiveStoreName = storeName.trim().isEmpty
        ? 'Minha Loja'
        : storeName.trim();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Painel principal da loja com ações imediatas
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: softGreenBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.storefront_rounded,
                            size: 14,
                            color: accentGreen,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'PAINEL DO LOJISTA',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: accentGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Olá, $effectiveStoreName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: titleColor,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Gerencie sua vitrine, publique novos produtos e participe das campanhas liberadas.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: mutedColor,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onPublishProduct,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.add_box_outlined, size: 18),
                        label: const Text(
                          'Publicar produto',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onOpenStorefront,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: accentGreen,
                          side: BorderSide(
                            color: accentGreen.withValues(alpha: 0.55),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.storefront_rounded, size: 18),
                        label: const Text(
                          'Ver vitrine',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _QuickMerchantShortcut(
                      icon: Icons.inventory_2_outlined,
                      label: 'Catálogo',
                      onTap: onOpenStoreManagement,
                    ),
                    const SizedBox(width: 8),
                    _QuickMerchantShortcut(
                      icon: Icons.forum_outlined,
                      label: 'Mensagens',
                      onTap: onOpenMessages,
                    ),
                    const SizedBox(width: 8),
                    _QuickMerchantShortcut(
                      icon: Icons.local_shipping_outlined,
                      label: 'Fornecedores',
                      onTap: onOpenSuppliers,
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 2. Campanhas liberadas para adicionar produtos
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: softGreenBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.campaign_rounded,
                  size: 18,
                  color: accentGreen,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Campanhas liberadas',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                      ),
                    ),
                    Text(
                      'Adicione produtos da sua loja nas temporadas abertas',
                      style: TextStyle(fontSize: 11.5, color: mutedColor),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onOpenAllSeasons,
                child: Text(
                  'Ver todas',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: accentGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          ValueListenableBuilder<List<Campaign>>(
            valueListenable: CampaignsStore.campaignsNotifier,
            builder: (context, allCampaigns, _) {
              final openCampaigns = allCampaigns
                  .where(
                    (c) =>
                        c.effectiveLifecycleStatus() !=
                            SeasonLifecycleStatus.canceled &&
                        c.isOpenForRegistrations(),
                  )
                  .toList();

              final displayCampaigns = openCampaigns.isNotEmpty
                  ? openCampaigns
                  : allCampaigns
                        .where(
                          (c) =>
                              c.effectiveLifecycleStatus() !=
                                  SeasonLifecycleStatus.canceled &&
                              c.effectiveLifecycleStatus() !=
                                  SeasonLifecycleStatus.ended,
                        )
                        .toList();

              if (displayCampaigns.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.event_available_outlined,
                        size: 30,
                        color: accentGreen,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Nenhuma campanha liberada no momento.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Assim que uma nova temporada abrir inscrições, ela aparecerá aqui.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: mutedColor),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: [
                  for (final campaign in displayCampaigns)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _MerchantCampaignCard(
                        campaign: campaign,
                        isOpenForRegistrations:
                            campaign.isOpenForRegistrations(),
                        onAddProduct: () => onAddProductToCampaign(campaign),
                      ),
                    ),
                ],
              );
            },
          ),

          const SizedBox(height: 6),

          // 3. Atalho de organização da loja e vitrine
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: softGreenBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.auto_fix_high_rounded,
                    size: 20,
                    color: accentGreen,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Personalizar loja e categorias',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Edite logo, fachada, endereço e organize produtos por categoria.',
                        style: TextStyle(fontSize: 11.5, color: mutedColor),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Abrir gestão da loja',
                  onPressed: onOpenStoreManagement,
                  icon: Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: accentGreen,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickMerchantShortcut extends StatelessWidget {
  const _QuickMerchantShortcut({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0C352E) : const Color(0xFFF3FAF7);
    final border = isDark ? const Color(0xFF1A574B) : const Color(0xFFD9EFE6);
    final fg = isDark ? const Color(0xFFE6F6F2) : AppColors.darkTeal;
    final iconColor = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;

    return Expanded(
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: iconColor),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MerchantCampaignCard extends StatelessWidget {
  const _MerchantCampaignCard({
    required this.campaign,
    required this.isOpenForRegistrations,
    required this.onAddProduct,
  });

  final Campaign campaign;
  final bool isOpenForRegistrations;
  final VoidCallback onAddProduct;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final palette = CampaignVisualPalette.resolve(campaign, brightness);
    final imageSource = resolveCampaignBannerSource(campaign);
    final hasMemoryImage = (campaign.bannerImageData ?? '').trim().isNotEmpty;
    final hasImage =
        campaign.useBannerImage && (hasMemoryImage || imageSource.isNotEmpty);

    Widget buildFallbackGradient() => Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.bannerGradient,
        ),
      ),
    );

    Widget buildBannerImage() {
      if (hasMemoryImage) {
        try {
          final bytes = base64Decode(campaign.bannerImageData!.trim());
          return Image.memory(
            bytes,
            fit: BoxFit.cover,
            alignment: Alignment.centerRight,
            errorBuilder: (_, _, _) => buildFallbackGradient(),
          );
        } catch (_) {
          // fallback para source/gradiente abaixo
        }
      }
      if (imageSource.isNotEmpty) {
        return buildCampaignSourceImage(
          imageSource,
          fit: BoxFit.cover,
          alignment: Alignment.centerRight,
          fallbackBuilder: (_) => buildFallbackGradient(),
        );
      }
      return buildFallbackGradient();
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.bannerGradient,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (hasImage)
            Positioned.fill(child: buildBannerImage()),
          if (hasImage)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    stops: const [0.0, 0.58, 1.0],
                    colors: [
                      palette.bannerGradient.first.withValues(alpha: 0.90),
                      palette.bannerGradient.first.withValues(alpha: 0.58),
                      Colors.black.withValues(alpha: 0.16),
                    ],
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.verified_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isOpenForRegistrations
                                ? (campaign.registrationEndDate != null
                                      ? 'Inscrições até ${campaign.registrationEndDate!.day.toString().padLeft(2, '0')}/${campaign.registrationEndDate!.month.toString().padLeft(2, '0')}'
                                      : 'Inscrições abertas')
                                : 'Temporada ativa',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (campaign.tag.trim().isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.32),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          campaign.tag.trim(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  campaign.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    height: 1.15,
                    shadows: [
                      Shadow(
                        color: Color(0x88000000),
                        blurRadius: 6,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
                if (campaign.subtitle.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    campaign.subtitle.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 12.5,
                      height: 1.3,
                      shadows: const [
                        Shadow(
                          color: Color(0x77000000),
                          blurRadius: 5,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onAddProduct,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.darkTeal,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                    label: const Text(
                      'Adicionar produto na campanha',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
