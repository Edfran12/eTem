import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../../product_search/domain/entities/store_profile.dart';
import '../../../product_search/presentation/pages/store_profile_page.dart';
import '../../../product_search/presentation/widgets/etem_top_bar.dart';
import '../../../product_search/presentation/widgets/product_card.dart';
import '../../domain/entities/campaign.dart';

class BlackAwarenessCampaignLayout extends StatefulWidget {
  const BlackAwarenessCampaignLayout({
    super.key,
    required this.campaign,
    required this.products,
    this.onOpenMenu,
    this.onSelectLocation,
    this.onNavigateToSearch,
    this.onNavigateToFavorites,
    this.onNavigateToOffers,
    this.onNavigateToProfile,
  });

  final Campaign campaign;
  final List<Product> products;
  final VoidCallback? onOpenMenu;
  final VoidCallback? onSelectLocation;
  final VoidCallback? onNavigateToSearch;
  final VoidCallback? onNavigateToFavorites;
  final VoidCallback? onNavigateToOffers;
  final VoidCallback? onNavigateToProfile;

  @override
  State<BlackAwarenessCampaignLayout> createState() =>
      _BlackAwarenessCampaignLayoutState();
}

class _BlackAwarenessCampaignLayoutState
    extends State<BlackAwarenessCampaignLayout> {
  final ScrollController _storeScrollController = ScrollController();
  final ScrollController _productScrollController = ScrollController();
  String? _selectedCategory;

  static const _categories = [
    _CampaignCategory(
      title: 'Moda e Estilo',
      icon: Icons.checkroom_rounded,
      keywords: ['moda', 'estilo', 'roup', 'calç', 'sapato', 'tênis', 'tenis'],
    ),
    _CampaignCategory(
      title: 'Alimentação',
      icon: Icons.restaurant_menu_rounded,
      keywords: ['aliment', 'comida', 'doce', 'padaria', 'bolo', 'bebida'],
    ),
    _CampaignCategory(
      title: 'Beleza Afro',
      icon: Icons.spa_rounded,
      keywords: ['beleza', 'afro', 'cabelo', 'cosm', 'maqui', 'trança'],
    ),
    _CampaignCategory(
      title: 'Acessórios',
      icon: Icons.diamond_rounded,
      keywords: ['acess', 'biju', 'brinco', 'colar', 'bolsa', 'pulseira'],
    ),
    _CampaignCategory(
      title: 'Artesanato',
      icon: Icons.palette_rounded,
      keywords: ['artesan', 'cultura', 'feito à mão', 'feito a mão', 'arte'],
    ),
  ];

  @override
  void dispose() {
    _storeScrollController.dispose();
    _productScrollController.dispose();
    super.dispose();
  }

  List<Product> get _products {
    final ids = {
      ...widget.campaign.participantProductIds,
      ...widget.campaign.featuredProductIds,
    };
    final publishedProducts = widget.products.where(
      (product) => product.ownerUid.trim().isNotEmpty,
    );
    final campaignProducts = ids.isEmpty
        ? publishedProducts.toList()
        : publishedProducts
              .where((product) => ids.contains(product.id))
              .toList();
    final selectedCategory = _selectedCategory;
    if (selectedCategory == null) return campaignProducts;

    final category = _categories.firstWhere(
      (item) => item.title == selectedCategory,
    );
    return campaignProducts.where((product) {
      final searchable =
          '${product.name} ${product.category} ${product.description}'
              .toLowerCase();
      return category.keywords.any(searchable.contains);
    }).toList();
  }

  List<StoreProfile> get _stores {
    final ids = {
      ...widget.campaign.participantProductIds,
      ...widget.campaign.featuredProductIds,
    };
    final publishedProducts = widget.products.where(
      (product) => product.ownerUid.trim().isNotEmpty,
    );
    final campaignProducts = ids.isEmpty
        ? publishedProducts.toList()
        : publishedProducts
              .where((product) => ids.contains(product.id))
              .toList();
    return StoreProfile.fromProducts(campaignProducts);
  }

  Future<void> _scrollToEnd(ScrollController controller) async {
    if (!controller.hasClients) return;
    await controller.animateTo(
      controller.position.maxScrollExtent,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _navigate(VoidCallback? callback) async {
    await Navigator.of(context).maybePop();
    callback?.call();
  }

  @override
  Widget build(BuildContext context) {
    final campaignProducts = _products;
    final stores = _stores;
    final screenWidth = MediaQuery.sizeOf(context).width;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            EtemTopBar(
              onOpenMenu: widget.onOpenMenu ?? () => _navigate(null),
              locationLabel: 'Feira de Santana - BA',
              onSelectLocation: widget.onSelectLocation ?? () {},
              compareCount: 0,
              cartCount: 0,
              onTapCompare: () {},
              onTapCart: () {},
            ),
            _buildSearchBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    _buildHeroBanner(stores.length, _products.length),
                    const SizedBox(height: 14),
                    _buildCategoryTiles(screenWidth),
                    const SizedBox(height: 16),
                    _buildCallout(),
                    const SizedBox(height: 20),
                    _buildSectionHeader(
                      icon: Icons.storefront_rounded,
                      title: 'Lojas Participantes',
                      count: stores.length,
                      onViewAll: () => _scrollToEnd(_storeScrollController),
                    ),
                    const SizedBox(height: 10),
                    _buildStoreCarousel(stores),
                    const SizedBox(height: 22),
                    _buildSectionHeader(
                      icon: Icons.sell_rounded,
                      title: 'Produtos em Destaque',
                      count: _products.length,
                      onViewAll: () => _scrollToEnd(_productScrollController),
                    ),
                    const SizedBox(height: 10),
                    _buildProductCarousel(campaignProducts),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: const Color(0xFFF1F3F5),
              borderRadius: BorderRadius.circular(30),
              child: InkWell(
                onTap: () => _navigate(widget.onNavigateToSearch),
                borderRadius: BorderRadius.circular(30),
                child: const SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      SizedBox(width: 16),
                      Icon(Icons.search_rounded, color: AppColors.darkTeal),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Buscar produtos, lojas ou categorias...',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 13,
                          ),
                        ),
                      ),
                      SizedBox(width: 12),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: const Color(0xFFE6F7F0),
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: widget.onSelectLocation,
              borderRadius: BorderRadius.circular(18),
              child: const SizedBox(
                width: 48,
                height: 48,
                child: Icon(Icons.tune_rounded, color: AppColors.primaryGreen),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBanner(int storeCount, int productCount) {
    final width = MediaQuery.sizeOf(context).width - 32;
    final height = (width / 2.12).clamp(210.0, 430.0).toDouble();

    return Container(
      height: height,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF073B3A),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A073B3A),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _buildBannerImage(),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Color(0xE607321F),
                  Color(0xA607321F),
                  Color(0x1207321F),
                  Colors.transparent,
                ],
                stops: [0, 0.48, 0.72, 1],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF08A66A),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.star_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Temporada',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    _buildEndDateBadge(
                      widget.campaign.endDate ??
                          DateTime(DateTime.now().year, 11, 30),
                    ),
                  ],
                ),
                const Spacer(),
                SizedBox(width: width * 0.62, child: _buildCampaignTitle()),
                const SizedBox(height: 5),
                SizedBox(
                  width: width * 0.58,
                  child: Text(
                    widget.campaign.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildHeroMetric(
                      Icons.storefront_rounded,
                      '$storeCount lojas',
                    ),
                    Container(
                      height: 22,
                      width: 1,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      color: Colors.white70,
                    ),
                    _buildHeroMetric(
                      Icons.sell_rounded,
                      '$productCount ofertas',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBannerImage() {
    final imageData = widget.campaign.bannerImageData;
    if (imageData != null && imageData.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(imageData),
          fit: BoxFit.cover,
          alignment: Alignment.centerRight,
          errorBuilder: (_, _, _) => _bannerFallback(),
        );
      } catch (_) {
        return _bannerFallback();
      }
    }

    final imageUrl = widget.campaign.bannerImageUrl;
    if (widget.campaign.useBannerImage && imageUrl.isNotEmpty) {
      return Image.network(
        imageUrl,
        fit: BoxFit.cover,
        alignment: Alignment.centerRight,
        errorBuilder: (_, _, _) => _bannerFallback(),
        loadingBuilder: (_, child, progress) =>
            progress == null ? child : _bannerFallback(),
      );
    }
    return _bannerFallback();
  }

  Widget _bannerFallback() => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFF064A32), Color(0xFFDB9417)],
        begin: Alignment.centerLeft,
        end: Alignment.bottomRight,
      ),
    ),
  );

  Widget _buildCampaignTitle() {
    final words = widget.campaign.title.trim().split(RegExp(r'\s+'));
    final lastWord = words.removeLast();
    return RichText(
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 32,
          height: 1.02,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.7,
        ),
        children: [
          TextSpan(text: '${words.join(' ')}\n'),
          TextSpan(
            text: lastWord,
            style: const TextStyle(color: Color(0xFFFFC928)),
          ),
        ],
      ),
    );
  }

  Widget _buildEndDateBadge(DateTime date) {
    const months = [
      'jan',
      'fev',
      'mar',
      'abr',
      'mai',
      'jun',
      'jul',
      'ago',
      'set',
      'out',
      'nov',
      'dez',
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.calendar_month_rounded,
            size: 15,
            color: AppColors.darkTeal,
          ),
          const SizedBox(width: 4),
          Text(
            'Até ${date.day} ${months[date.month - 1]}',
            style: const TextStyle(
              color: AppColors.darkTeal,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroMetric(IconData icon, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: Colors.white, size: 17),
      const SizedBox(width: 5),
      Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );

  Widget _buildCategoryTiles(double screenWidth) {
    final itemWidth = ((screenWidth - 56) / 5).clamp(118.0, 160.0).toDouble();
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final category = _categories[index];
          final selected = _selectedCategory == category.title;
          return SizedBox(
            width: itemWidth,
            child: Material(
              color: selected
                  ? const Color(0xFFE2F4EB)
                  : const Color(0xFFF0F4F5),
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                onTap: () => setState(
                  () => _selectedCategory = selected ? null : category.title,
                ),
                borderRadius: BorderRadius.circular(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      category.icon,
                      size: 33,
                      color: const Color(0xFF087456),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      category.title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.darkTeal,
                        fontSize: 11.5,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCallout() {
    const message =
        'Consciência Negra é resistência, cultura e fortalecimento do nosso povo.';
    return Container(
      height: 112,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF0CD), Color(0xFFFFE3A1)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned(
            left: 14,
            top: 14,
            bottom: 10,
            child: Center(child: Text('✊🏾', style: TextStyle(fontSize: 58))),
          ),
          Positioned(
            right: -20,
            top: -24,
            bottom: -24,
            child: Container(
              width: 66,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFFFFC928),
                    Color(0xFF0D8B54),
                    Color(0xFFE44D21),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(92, 16, 52, 14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF073B2B),
                    fontSize: 14,
                    height: 1.15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Compre do comércio local e faça a diferença!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFF80431C),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required int count,
    required VoidCallback onViewAll,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: Color(0xFFDDF5EA),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: const Color(0xFF07966A), size: 21),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.darkTeal,
                fontSize: 17,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
          ),
          TextButton(
            onPressed: onViewAll,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF07845E),
              padding: const EdgeInsets.symmetric(horizontal: 3),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Ver todas',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
                Icon(Icons.chevron_right_rounded, size: 17),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreCarousel(List<StoreProfile> stores) {
    if (stores.isEmpty) {
      return _buildEmptyMessage(
        'As lojas locais ainda não publicaram produtos para esta campanha.',
      );
    }

    return SizedBox(
      height: 220,
      child: ListView.separated(
        controller: _storeScrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: stores.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) =>
            _CampaignStoreCard(store: stores[index]),
      ),
    );
  }

  Widget _buildProductCarousel(List<Product> products) {
    if (products.isEmpty) {
      return _buildEmptyMessage(
        'Nenhum produto corresponde a esta categoria no momento.',
      );
    }

    return SizedBox(
      height: 320,
      child: ListView.separated(
        controller: _productScrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: products.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) =>
            SizedBox(width: 224, child: ProductCard(product: products[index])),
      ),
    );
  }

  Widget _buildEmptyMessage(String message) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8EEF0)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.store_mall_directory_outlined,
            color: AppColors.primaryGreen,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return SafeArea(
      top: false,
      child: Container(
        height: 70,
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x12073B3A),
              blurRadius: 16,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            height: 70,
            backgroundColor: Colors.transparent,
            indicatorColor: Colors.transparent,
            elevation: 0,
            iconTheme: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return IconThemeData(
                color: selected
                    ? AppColors.primaryGreen
                    : const Color(0xFF64748B),
                size: 23,
              );
            }),
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return TextStyle(
                color: selected
                    ? const Color(0xFF087456)
                    : const Color(0xFF64748B),
                fontSize: 10,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              );
            }),
          ),
          child: NavigationBar(
            selectedIndex: 0,
            height: 70,
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            indicatorColor: Colors.transparent,
            elevation: 0,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            onDestinationSelected: (index) {
              switch (index) {
                case 0:
                  _navigate(null);
                case 1:
                  _navigate(widget.onNavigateToSearch);
                case 2:
                  _navigate(widget.onNavigateToFavorites);
                case 3:
                  _navigate(widget.onNavigateToOffers);
                case 4:
                  _navigate(widget.onNavigateToProfile);
              }
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Início',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_rounded),
                label: 'Categorias',
              ),
              NavigationDestination(
                icon: Icon(Icons.favorite_border_rounded),
                label: 'Favoritos',
              ),
              NavigationDestination(
                icon: Icon(Icons.sell_outlined),
                label: 'Ofertas',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                label: 'Perfil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CampaignStoreCard extends StatelessWidget {
  const _CampaignStoreCard({required this.store});

  final StoreProfile store;

  @override
  Widget build(BuildContext context) {
    final imageProduct = store.products.firstWhere(
      (product) => product.imageUrl.isNotEmpty,
      orElse: () => store.products.first,
    );
    final imageUrl = imageProduct.imageUrl.isNotEmpty
        ? imageProduct.imageUrl
        : store.logoUrl;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => StoreProfilePage(store: store),
          ),
        ),
        child: SizedBox(
          width: 230,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 7,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (imageUrl.isNotEmpty)
                      Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _storeFallback(store),
                      )
                    else
                      _storeFallback(store),
                    if (store.hasDistance)
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xE6109A69),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            '${store.distanceInKm.toStringAsFixed(1).replaceAll('.', ',')} km',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 9, 12, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.darkTeal,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        store.categories.take(2).join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 10.5,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${store.products.length} produtos disponíveis',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF087456),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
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

Widget _storeFallback(StoreProfile store) {
  final color = Color(store.primaryColorValue);
  return DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [color.withValues(alpha: 0.3), color],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: const Center(
      child: Icon(Icons.storefront_rounded, size: 42, color: Colors.white),
    ),
  );
}

class _CampaignCategory {
  const _CampaignCategory({
    required this.title,
    required this.icon,
    required this.keywords,
  });

  final String title;
  final IconData icon;
  final List<String> keywords;
}
