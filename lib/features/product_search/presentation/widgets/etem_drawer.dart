import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../authentication/data/auth_gateway.dart';
import '../../../chat/data/repositories/chat_repository.dart';
import '../../../communication/data/repositories/communication_repository.dart';
import '../../../comparisons/data/comparisons_manager.dart';
import '../../../favorites/data/favorites_manager.dart';
import '../../../sponsors/data/repositories/sponsor_repository.dart';
import '../../../sponsors/domain/entities/sponsor.dart';
import '../../../sponsors/presentation/pages/sponsor_profile_page.dart';
import '../../../sponsors/presentation/widgets/side_menu_sponsors_carousel.dart';

/// Modelo legado de propaganda local compatível com chamadas e testes anteriores.
class EtemSponsoredAd {
  final String initials;
  final String storeName;
  final String distance;
  final String title;
  final String offerText;
  final String actionLabel;
  final String? storeLogoUrl;
  final String? storeLogoData;
  final String? imageUrl;
  final String? imageData;
  final String portraitAsset;
  final VoidCallback? onTap;

  const EtemSponsoredAd({
    required this.initials,
    required this.storeName,
    required this.distance,
    required this.offerText,
    this.title = 'Ofertas incríveis para você!',
    this.actionLabel = 'Conferir agora',
    this.storeLogoUrl,
    this.storeLogoData,
    this.imageUrl,
    this.imageData,
    this.portraitAsset = 'assets/menu/sorriso_conexao.png',
    this.onTap,
  });
}

/// Abre o menu lateral moderno deslizando da esquerda com transição suave.
void abrirMenuEtem(
  BuildContext context, {
  AuthenticatedUser? user,
  String userRole = 'customer',
  EtemSponsoredAd? sponsoredAd,
  VoidCallback? onNavigateToHome,
  VoidCallback? onNavigateToExplore,
  VoidCallback? onNavigateToCategories,
  VoidCallback? onNavigateToStores,
  VoidCallback? onNavigateToSuppliers,
  VoidCallback? onNavigateToFeaturedSeason,
  VoidCallback? onNavigateToFavorites,
  VoidCallback? onNavigateToComparisons,
  VoidCallback? onNavigateToMessages,
  VoidCallback? onNavigateToAlerts,
  VoidCallback? onNavigateToAccount,
  VoidCallback? onNavigateToSupport,
  VoidCallback? onOpenMerchantStore,
  VoidCallback? onOpenMerchantSeasons,
  VoidCallback? onOpenMerchantMessages,
  VoidCallback? onOpenAdminSeasons,
  VoidCallback? onOpenAdminReview,
  VoidCallback? onOpenAdminSponsors,
  VoidCallback? onOpenAdminSuppliers,
  VoidCallback? onOpenAdminAnnouncements,
  VoidCallback? onOpenAdminUsers,
  ValueChanged<Sponsor>? onTapSponsor,
  ValueChanged<Sponsor?>? onOpenSponsorsProfile,
  int priceAlertsCount = 0,
}) {
  showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fechar menu',
    barrierColor: const Color(0x66073B3A),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (_, _, _) {
      return Align(
        alignment: Alignment.centerLeft,
        child: EtemSideMenu(
          user: user,
          userRole: userRole,
          sponsoredAd: sponsoredAd,
          priceAlertsCount: priceAlertsCount,
          onNavigateToHome: onNavigateToHome,
          onNavigateToExplore: onNavigateToExplore,
          onNavigateToCategories: onNavigateToCategories,
          onNavigateToStores: onNavigateToStores,
          onNavigateToSuppliers: onNavigateToSuppliers,
          onNavigateToFeaturedSeason: onNavigateToFeaturedSeason,
          onNavigateToFavorites: onNavigateToFavorites,
          onNavigateToComparisons: onNavigateToComparisons,
          onNavigateToMessages: onNavigateToMessages,
          onNavigateToAlerts: onNavigateToAlerts,
          onNavigateToAccount: onNavigateToAccount,
          onNavigateToSupport: onNavigateToSupport,
          onOpenMerchantStore: onOpenMerchantStore,
          onOpenMerchantSeasons: onOpenMerchantSeasons,
          onOpenMerchantMessages: onOpenMerchantMessages,
          onOpenAdminSeasons: onOpenAdminSeasons,
          onOpenAdminReview: onOpenAdminReview,
          onOpenAdminSponsors: onOpenAdminSponsors,
          onOpenAdminSuppliers: onOpenAdminSuppliers,
          onOpenAdminAnnouncements: onOpenAdminAnnouncements,
          onOpenAdminUsers: onOpenAdminUsers,
          onTapSponsor: onTapSponsor,
          onOpenSponsorsProfile: onOpenSponsorsProfile,
        ),
      );
    },
    transitionBuilder: (_, animation, _, child) {
      final slide = Tween<Offset>(
        begin: const Offset(-1, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
      final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      return SlideTransition(
        position: slide,
        child: FadeTransition(opacity: fade, child: child),
      );
    },
  );
}

class EtemSideMenu extends StatefulWidget {
  const EtemSideMenu({
    super.key,
    this.user,
    this.userRole = 'customer',
    this.sponsoredAd,
    this.priceAlertsCount = 0,
    this.onNavigateToHome,
    this.onNavigateToExplore,
    this.onNavigateToCategories,
    this.onNavigateToStores,
    this.onNavigateToSuppliers,
    this.onNavigateToFeaturedSeason,
    this.onNavigateToFavorites,
    this.onNavigateToComparisons,
    this.onNavigateToMessages,
    this.onNavigateToAlerts,
    this.onNavigateToAccount,
    this.onNavigateToSupport,
    this.onOpenMerchantStore,
    this.onOpenMerchantSeasons,
    this.onOpenMerchantMessages,
    this.onOpenAdminSeasons,
    this.onOpenAdminReview,
    this.onOpenAdminSponsors,
    this.onOpenAdminSuppliers,
    this.onOpenAdminAnnouncements,
    this.onOpenAdminUsers,
    this.onTapSponsor,
    this.onOpenSponsorsProfile,
    this.sponsorDataSource,
    this.chatDataSource,
    this.communicationDataSource,
  });

  final AuthenticatedUser? user;
  final String userRole;
  final EtemSponsoredAd? sponsoredAd;
  final int priceAlertsCount;
  final VoidCallback? onNavigateToHome;
  final VoidCallback? onNavigateToExplore;
  final VoidCallback? onNavigateToCategories;
  final VoidCallback? onNavigateToStores;
  final VoidCallback? onNavigateToSuppliers;
  final VoidCallback? onNavigateToFeaturedSeason;
  final VoidCallback? onNavigateToFavorites;
  final VoidCallback? onNavigateToComparisons;
  final VoidCallback? onNavigateToMessages;
  final VoidCallback? onNavigateToAlerts;
  final VoidCallback? onNavigateToAccount;
  final VoidCallback? onNavigateToSupport;
  final VoidCallback? onOpenMerchantStore;
  final VoidCallback? onOpenMerchantSeasons;
  final VoidCallback? onOpenMerchantMessages;
  final VoidCallback? onOpenAdminSeasons;
  final VoidCallback? onOpenAdminReview;
  final VoidCallback? onOpenAdminSponsors;
  final VoidCallback? onOpenAdminSuppliers;
  final VoidCallback? onOpenAdminAnnouncements;
  final VoidCallback? onOpenAdminUsers;
  final ValueChanged<Sponsor>? onTapSponsor;
  final ValueChanged<Sponsor?>? onOpenSponsorsProfile;
  final SponsorDataSource? sponsorDataSource;
  final ChatDataSource? chatDataSource;
  final CommunicationDataSource? communicationDataSource;

  @override
  State<EtemSideMenu> createState() => _EtemSideMenuState();
}

class _EtemSideMenuState extends State<EtemSideMenu> {
  late final SponsorDataSource _sponsorRepo;
  late final ChatDataSource _chatRepo;
  late final CommunicationDataSource _commRepo;

  @override
  void initState() {
    super.initState();
    _sponsorRepo = widget.sponsorDataSource ?? SponsorRepository();
    _chatRepo = widget.chatDataSource ?? ChatRepository();
    _commRepo = widget.communicationDataSource ?? CommunicationRepository();
    ComparisonsManager.instance.init();
  }

  String get _displayName {
    final name = widget.user?.displayName.trim() ?? '';
    return name.isNotEmpty ? name : 'Visitante eTem';
  }

  String get _email => widget.user?.email.trim() ?? 'Explore o comércio local';

  String get _roleBadgeLabel => switch (widget.userRole) {
    'admin' => 'Administrador',
    'advertiser' => 'Lojista',
    _ => 'Consumidor',
  };

  String get _initials {
    final parts = _displayName
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'ET';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  void _closeAndRun(VoidCallback? callback) {
    Navigator.of(context).maybePop();
    callback?.call();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final drawerWidth = (screenSize.width * 0.86).clamp(288.0, 368.0).toDouble();
    final isShortScreen = screenSize.height < 580;
    final currentUid = widget.user?.uid ?? '';
    final isAdmin = widget.userRole == 'admin';
    final isMerchant = widget.userRole == 'advertiser';

    return Material(
      color: Colors.transparent,
      child: Container(
        width: drawerWidth,
        height: double.infinity,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Color(0x28073B3A),
              blurRadius: 28,
              offset: Offset(6, 0),
            ),
          ],
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Cabeçalho superior com marca eTem + botão fechar
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 12, 6),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/logo/etem-logo.png',
                      width: 30,
                      height: 30,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'eTem',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppColors.darkTeal,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      tooltip: 'Fechar menu',
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.darkTeal,
                      ),
                    ),
                  ],
                ),
              ),

              // 2. Card de Perfil do Usuário no Topo
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: Material(
                  color: const Color(0xFFF6FCF9),
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => _closeAndRun(widget.onNavigateToAccount),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFD5EFE3)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppColors.primaryGreen,
                                  Color(0xFF0A8564),
                                ],
                              ),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              _initials,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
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
                                        _displayName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.darkTeal,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryGreen.withValues(
                                          alpha: 0.14,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        _roleBadgeLabel,
                                        style: const TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF077D59),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Color(0xFF94A3B8),
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const Divider(height: 1, color: Color(0xFFF1F5F9)),

              // 3. Navegação Organizada por Seções
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  children: [
                    const _DrawerSectionTitle('EXPLORAR'),
                    _DrawerNavItem(
                      icon: Icons.home_outlined,
                      label: 'Início',
                      onTap: () => _closeAndRun(widget.onNavigateToHome),
                    ),
                    _DrawerNavItem(
                      icon: Icons.explore_outlined,
                      label: 'Explorar produtos',
                      onTap: () => _closeAndRun(widget.onNavigateToExplore),
                    ),
                    _DrawerNavItem(
                      icon: Icons.grid_view_outlined,
                      label: 'Categorias',
                      onTap: () => _closeAndRun(
                        widget.onNavigateToCategories ??
                            widget.onNavigateToExplore,
                      ),
                    ),
                    _DrawerNavItem(
                      icon: Icons.storefront_outlined,
                      label: 'Lojas próximas',
                      onTap: () => _closeAndRun(widget.onNavigateToStores),
                    ),
                    _DrawerNavItem(
                      icon: Icons.local_shipping_outlined,
                      label: 'Fornecedores',
                      onTap: () => _closeAndRun(widget.onNavigateToSuppliers),
                    ),
                    _DrawerNavItem(
                      icon: Icons.auto_awesome_outlined,
                      label: 'Temporada em Destaque',
                      onTap: () =>
                          _closeAndRun(widget.onNavigateToFeaturedSeason),
                    ),

                    const SizedBox(height: 10),
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    const SizedBox(height: 10),

                    const _DrawerSectionTitle('MINHA CONTA & ATIVIDADE'),
                    ListenableBuilder(
                      listenable: FavoritesManager.instance,
                      builder: (context, _) => _DrawerNavItem(
                        icon: Icons.favorite_border_rounded,
                        label: 'Favoritos',
                        badgeCount: FavoritesManager.instance.items.length,
                        onTap: () =>
                            _closeAndRun(widget.onNavigateToFavorites),
                      ),
                    ),
                    ListenableBuilder(
                      listenable: ComparisonsManager.instance,
                      builder: (context, _) => _DrawerNavItem(
                        icon: Icons.compare_arrows_rounded,
                        label: 'Comparações salvas',
                        badgeCount: ComparisonsManager.instance.items.length,
                        onTap: () =>
                            _closeAndRun(widget.onNavigateToComparisons),
                      ),
                    ),
                    StreamBuilder<int>(
                      stream: _chatRepo.watchUnreadMessagesCount(currentUid),
                      builder: (context, snap) => _DrawerNavItem(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: 'Mensagens',
                        badgeCount: snap.data ?? 0,
                        onTap: () => _closeAndRun(widget.onNavigateToMessages),
                      ),
                    ),
                    StreamBuilder<int>(
                      stream: _commRepo.watchUnreadNotificationsCount(
                        currentUid,
                      ),
                      builder: (context, snap) {
                        final count =
                            snap.data ??
                            (currentUid.isEmpty ? widget.priceAlertsCount : 0);
                        return _DrawerNavItem(
                          icon: Icons.notifications_none_rounded,
                          label: 'Notificações',
                          badgeCount: count,
                          onTap: () => _closeAndRun(widget.onNavigateToAlerts),
                        );
                      },
                    ),
                    _DrawerNavItem(
                      icon: Icons.person_outline_rounded,
                      label: 'Minha conta',
                      onTap: () => _closeAndRun(widget.onNavigateToAccount),
                    ),

                    if (isMerchant) ...[
                      const SizedBox(height: 10),
                      const Divider(height: 1, color: Color(0xFFF1F5F9)),
                      const SizedBox(height: 10),
                      const _DrawerSectionTitle('ÁREA DO LOJISTA'),
                      _DrawerNavItem(
                        icon: Icons.inventory_2_outlined,
                        label: 'Gerenciar loja e produtos',
                        onTap: () => _closeAndRun(widget.onOpenMerchantStore),
                      ),
                      _DrawerNavItem(
                        icon: Icons.calendar_month_outlined,
                        label: 'Participar de temporadas',
                        onTap: () =>
                            _closeAndRun(widget.onOpenMerchantSeasons),
                      ),
                      _DrawerNavItem(
                        icon: Icons.forum_outlined,
                        label: 'Mensagens dos clientes',
                        onTap: () => _closeAndRun(
                          widget.onOpenMerchantMessages ??
                              widget.onNavigateToMessages,
                        ),
                      ),
                      _DrawerNavItem(
                        icon: Icons.campaign_outlined,
                        label: 'Comunicados e avisos',
                        onTap: () => _closeAndRun(widget.onNavigateToAlerts),
                      ),
                    ],

                    if (isAdmin) ...[
                      const SizedBox(height: 10),
                      const Divider(height: 1, color: Color(0xFFF1F5F9)),
                      const SizedBox(height: 10),
                      const _DrawerSectionTitle('ADMINISTRAÇÃO'),
                      _DrawerNavItem(
                        icon: Icons.event_note_outlined,
                        label: 'Gestão de Temporadas',
                        onTap: () => _closeAndRun(widget.onOpenAdminSeasons),
                      ),
                      _DrawerNavItem(
                        icon: Icons.fact_check_outlined,
                        label: 'Avaliar inscrições',
                        onTap: () => _closeAndRun(widget.onOpenAdminReview),
                      ),
                      _DrawerNavItem(
                        icon: Icons.workspace_premium_outlined,
                        label: 'Patrocinadores',
                        onTap: () => _closeAndRun(widget.onOpenAdminSponsors),
                      ),
                      _DrawerNavItem(
                        icon: Icons.factory_outlined,
                        label: 'Gestão de Fornecedores',
                        onTap: () => _closeAndRun(widget.onOpenAdminSuppliers),
                      ),
                      _DrawerNavItem(
                        icon: Icons.campaign_outlined,
                        label: 'Central de Comunicados',
                        onTap: () =>
                            _closeAndRun(widget.onOpenAdminAnnouncements),
                      ),
                      _DrawerNavItem(
                        icon: Icons.admin_panel_settings_outlined,
                        label: 'Usuários e lojas',
                        onTap: () => _closeAndRun(widget.onOpenAdminUsers),
                      ),
                    ],

                    const SizedBox(height: 8),
                    _DrawerNavItem(
                      icon: Icons.help_outline_rounded,
                      label: 'Suporte',
                      onTap: () => _closeAndRun(widget.onNavigateToSupport),
                    ),

                    if (isShortScreen) ...[
                      const SizedBox(height: 10),
                      _buildSponsorsArea(isAdmin),
                    ],
                  ],
                ),
              ),

              if (!isShortScreen) ...[
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 10),
                  child: _buildSponsorsArea(isAdmin),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSponsorsArea(bool isAdmin) {
    final legacyAd = widget.sponsoredAd;
    if (legacyAd != null) {
      return _LegacySponsorCard(
        ad: legacyAd,
        onTap: () {
          if (legacyAd.onTap != null) {
            legacyAd.onTap!.call();
          } else {
            Navigator.of(context).maybePop();
          }
        },
      );
    }

    return StreamBuilder<List<Sponsor>>(
      stream: _sponsorRepo.watchSponsors(activeOnly: true),
      builder: (context, snapshot) {
        final sponsors = snapshot.data ?? const <Sponsor>[];
        return SideMenuSponsorsCarousel(
          sponsors: sponsors,
          isAdmin: isAdmin,
          onManageSponsors: () => _closeAndRun(widget.onOpenAdminSponsors),
          onOpenSponsorsProfile: (currentSponsor) {
            Navigator.of(context).maybePop();
            if (widget.onOpenSponsorsProfile != null) {
              widget.onOpenSponsorsProfile!(currentSponsor);
            } else {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SponsorProfilePage(
                    sponsors: sponsors,
                    initialSponsor: currentSponsor,
                    onTapSponsor: widget.onTapSponsor,
                    repository: _sponsorRepo,
                  ),
                ),
              );
            }
          },
          onTapSponsor: (sponsor) {
            Navigator.of(context).maybePop();
            widget.onTapSponsor?.call(sponsor);
          },
        );
      },
    );
  }
}

class _DrawerSectionTitle extends StatelessWidget {
  const _DrawerSectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.9,
          color: Color(0xFF94A3B8),
        ),
      ),
    );
  }
}

class _DrawerNavItem extends StatelessWidget {
  const _DrawerNavItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFE9F8F2),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 19, color: AppColors.primaryGreen),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkTeal,
                  ),
                ),
              ),
              if (badgeCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badgeCount > 99 ? '99+' : '$badgeCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Preserva compatibilidade com chamadas que injetam `EtemSponsoredAd` diretamente.
class _LegacySponsorCard extends StatelessWidget {
  const _LegacySponsorCard({required this.ad, required this.onTap});

  final EtemSponsoredAd ad;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF6FCF9),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFD5EFE3)),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 48,
                height: 48,
                child: ad.storeLogoData != null
                    ? Image.memory(
                        base64Decode(ad.storeLogoData!),
                        fit: BoxFit.contain,
                      )
                    : (ad.storeLogoUrl != null
                          ? Image.network(ad.storeLogoUrl!, fit: BoxFit.contain)
                          : CircleAvatar(
                              backgroundColor: AppColors.primaryGreen,
                              child: Text(
                                ad.initials,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            )),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    ad.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkTeal,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ad.offerText,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: onTap,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: Text(ad.actionLabel),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
