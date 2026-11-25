import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../cart/presentation/widgets/cart_feedback.dart';
import '../../../profile/data/repositories/store_repository.dart';
import '../../data/services/cep_location_service.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_categories.dart';
import '../../domain/entities/store_profile.dart';
import '../widgets/etem_top_bar.dart';
import '../widgets/location_filter_sheet.dart';
import '../widgets/product_card.dart';

class SearchExplorePage extends StatefulWidget {
  const SearchExplorePage({
    super.key,
    this.initialCategory,
    this.initialQuery,
    this.loadPublishedProducts = false,
    this.initialProducts,
    this.onOpenMenu,
    this.onBackToHome,
    this.onNavigateToFavorites,
    this.onNavigateToProfile,
  });

  final String? initialCategory;
  final String? initialQuery;
  final bool loadPublishedProducts;
  final List<Product>? initialProducts;
  final VoidCallback? onOpenMenu;
  final VoidCallback? onBackToHome;
  final VoidCallback? onNavigateToFavorites;
  final VoidCallback? onNavigateToProfile;

  @override
  State<SearchExplorePage> createState() => _SearchExplorePageState();
}

class _SearchExplorePageState extends State<SearchExplorePage> {
  final _searchController = TextEditingController();
  final _cityController = TextEditingController(text: 'Feira de Santana');
  final _postalCodeController = TextEditingController();

  late String _selectedCategory;
  bool _nearbyOnly = false;
  static const _sortBy = 'distance';
  Stream<List<Product>>? _publishedProductsStream;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery?.trim().isNotEmpty == true) {
      _searchController.text = widget.initialQuery!.trim();
    }
    final loc = UserLocationStore.locationNotifier.value;
    _cityController.text = loc.allCities
        ? ''
        : (loc.state.isEmpty ? loc.city : '${loc.city} - ${loc.state}');
    _postalCodeController.text = loc.formattedCep;
    UserLocationStore.locationNotifier.addListener(_onLocationChanged);
    if (widget.initialProducts == null && widget.loadPublishedProducts) {
      _publishedProductsStream = StoreRepository().watchPublishedProducts();
    }
    _selectedCategory = widget.initialCategory?.trim().isNotEmpty == true
        ? widget.initialCategory!.trim()
        : 'Todos';
  }

  void _onLocationChanged() {
    if (!mounted) return;
    final loc = UserLocationStore.locationNotifier.value;
    setState(() {
      _cityController.text = loc.allCities
          ? ''
          : (loc.state.isEmpty ? loc.city : '${loc.city} - ${loc.state}');
      _postalCodeController.text = loc.formattedCep;
    });
  }

  @override
  void dispose() {
    UserLocationStore.locationNotifier.removeListener(_onLocationChanged);
    _searchController.dispose();
    _cityController.dispose();
    _postalCodeController.dispose();
    super.dispose();
  }

  List<Product> _filteredProducts(
    Iterable<Product> availableProducts,
    UserLocationState userLocation,
  ) {
    final query = _searchController.text.trim().toLowerCase();
    final cityText = (userLocation.allCities
            ? ''
            : (userLocation.city.isNotEmpty
                  ? userLocation.city
                  : _cityController.text))
        .split(' - ')
        .first
        .trim()
        .toLowerCase();
    final storesByKey = <String, StoreProfile>{
      for (final store in StoreProfile.fromProducts(availableProducts))
        '${store.ownerUid}|${store.name.toLowerCase()}': store,
    };
    CepLocationService.ensureStoresGeocoded(storesByKey.values);

    final list = <Product>[];
    for (final product in availableProducts) {
      final matchesQuery =
          query.isEmpty ||
          product.name.toLowerCase().contains(query) ||
          product.store.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query);
      final productCity = product.city.trim().toLowerCase();
      final matchesCity =
          cityText.isEmpty ||
          cityText.contains('toda') ||
          productCity.contains(cityText) ||
          (productCity.isNotEmpty && cityText.contains(productCity));
      final matchesCategory =
          _selectedCategory == 'Todos' || product.category == _selectedCategory;
      if (!matchesQuery || !matchesCity || !matchesCategory) continue;

      final storeKey = '${product.ownerUid}|${product.store.toLowerCase()}';
      final store = storesByKey[storeKey];
      final computedKm = store != null
          ? CepLocationService.distanceToStore(store, userLocation)
          : null;
      final resolvedProduct = computedKm != null
          ? product.copyWith(distanceInKm: computedKm, hasDistance: true)
          : product;

      final maxRadius = _nearbyOnly ? 2.0 : userLocation.maxDistanceKm;
      final matchesDistance =
          maxRadius == null ||
          (resolvedProduct.hasDistance &&
              resolvedProduct.distanceInKm <= maxRadius);
      if (matchesDistance) {
        list.add(resolvedProduct);
      }
    }

    if (_sortBy == 'distance') {
      list.sort((first, second) {
        if (first.hasDistance != second.hasDistance) {
          return first.hasDistance ? -1 : 1;
        }
        return first.distanceInKm.compareTo(second.distanceInKm);
      });
    }
    return list;
  }

  Widget _buildSearchPage(List<Product> availableProducts) {
    return ValueListenableBuilder<UserLocationState>(
      valueListenable: UserLocationStore.locationNotifier,
      builder: (context, userLocation, _) => ValueListenableBuilder<int>(
        valueListenable: UserLocationStore.storeCoordsRevision,
        builder: (context, _, _) =>
            _buildSearchScaffold(availableProducts, userLocation),
      ),
    );
  }

  Widget _buildSearchScaffold(
    List<Product> availableProducts,
    UserLocationState userLocation,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = isDark
        ? const Color(0xFF051F20)
        : AppColors.iceBackground;
    final surfaceBg = isDark ? const Color(0xFF0A2A2D) : Colors.white;
    final subtleBg = isDark
        ? const Color(0xFF0F363A)
        : const Color(0xFFF4F7F5);
    final pillBg = isDark ? const Color(0xFF0F363A) : AppColors.slateLight;
    final softGreenBg = isDark ? const Color(0xFF0D3D38) : AppColors.softMint;
    final softGreenBorder = isDark
        ? const Color(0xFF1B5E54)
        : AppColors.mintBorder;
    final borderColor = isDark
        ? const Color(0xFF174549)
        : const Color(0xFFE2E8F0);
    final headerDivider = isDark
        ? const Color(0xFF174549)
        : const Color(0xFFF1F5F9);
    final titleColor = isDark ? const Color(0xFFF1F8F7) : AppColors.darkPetrol;
    final bodyColor = isDark ? const Color(0xFFF1F8F7) : AppColors.textDark;
    final mutedColor = isDark ? const Color(0xFF9BB8B8) : AppColors.textMuted;
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;

    final products = _filteredProducts(availableProducts, userLocation);
    final categories = productCategories(availableProducts);
    if (!categories.contains(_selectedCategory)) _selectedCategory = 'Todos';
    final cityLabel = userLocation.topBarLabel;

    return Scaffold(
      backgroundColor: scaffoldBg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Cabeçalho Focado: Campo de Busca + Filtros
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              decoration: BoxDecoration(
                color: surfaceBg,
                border: Border(
                  bottom: BorderSide(color: headerDivider, width: 1.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      EtemBrandMenuLeading(onOpenMenu: widget.onOpenMenu),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: TextButton.icon(
                                onPressed: _openLocationFilters,
                                icon: Icon(
                                  Icons.location_on_rounded,
                                  size: 14,
                                  color: accentGreen,
                                ),
                                label: Text(
                                  cityLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: titleColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            CartIconBadgeButton(
                              size: 36,
                              iconSize: 20,
                              iconColor: titleColor,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Buscar Produtos',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: titleColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Linha Superior: Campo de Busca Moderno + Botão de Filtros
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: subtleBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: borderColor),
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 12),
                              Icon(
                                Icons.search_rounded,
                                color: accentGreen,
                                size: 21,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: (_) => setState(() {}),
                                  textInputAction: TextInputAction.search,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: bodyColor,
                                  ),
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    hintText:
                                        'Buscar produto ou loja próxima...',
                                    hintStyle: TextStyle(
                                      color: mutedColor,
                                      fontSize: 13,
                                    ),
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    suffixIcon:
                                        _searchController.text.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(
                                              Icons.clear_rounded,
                                              size: 18,
                                            ),
                                            color: mutedColor,
                                            onPressed: () {
                                              _searchController.clear();
                                              setState(() {});
                                            },
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: _openLocationFilters,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: softGreenBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: softGreenBorder),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.tune_rounded,
                            size: 20,
                            color: accentGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      InkWell(
                        onTap: _openLocationFilters,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: pillBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.location_on_rounded,
                                size: 13,
                                color: accentGreen,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                cityLabel,
                                style: TextStyle(
                                  color: titleColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 14,
                                color: mutedColor,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            children: [
                              ...categories.map((category) {
                                final isSelected =
                                    _selectedCategory == category;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ChoiceChip(
                                    label: Text(category),
                                    selected: isSelected,
                                    onSelected: (selected) {
                                      if (selected) {
                                        setState(
                                          () => _selectedCategory = category,
                                        );
                                      }
                                    },
                                    labelStyle: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: isSelected
                                          ? accentGreen
                                          : mutedColor,
                                    ),
                                    backgroundColor: surfaceBg,
                                    selectedColor: softGreenBg,
                                    side: BorderSide(
                                      color: isSelected
                                          ? accentGreen
                                          : borderColor,
                                    ),
                                    shape: const StadiumBorder(),
                                    visualDensity: VisualDensity.compact,
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                    ),
                                  ),
                                );
                              }),
                              FilterChip(
                                avatar: Icon(
                                  Icons.near_me_rounded,
                                  size: 13,
                                  color: accentGreen,
                                ),
                                label: const Text('Até 2 km'),
                                selected: _nearbyOnly,
                                onSelected: (value) =>
                                    setState(() => _nearbyOnly = value),
                                labelStyle: TextStyle(
                                  fontSize: 11.5,
                                  color: _nearbyOnly ? accentGreen : mutedColor,
                                  fontWeight: _nearbyOnly
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                ),
                                backgroundColor: surfaceBg,
                                selectedColor: softGreenBg,
                                side: BorderSide(
                                  color: _nearbyOnly
                                      ? accentGreen
                                      : borderColor,
                                ),
                                shape: const StadiumBorder(),
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${products.length} ${products.length == 1 ? 'produto encontrado' : 'produtos encontrados'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: mutedColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _nearbyOnly
                          ? 'Apenas lojas próximas'
                          : 'Mais próximos primeiro',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: accentGreen,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  if (_selectedCategory == 'Todos' &&
                      _searchController.text.trim().isEmpty &&
                      categories.length > 1)
                    SliverToBoxAdapter(
                      child: _buildCategoriesDirectory(
                        categories: categories
                            .where((c) => c != 'Todos')
                            .toList(),
                        availableProducts: availableProducts,
                        isDark: isDark,
                        surfaceBg: surfaceBg,
                        borderColor: borderColor,
                        titleColor: titleColor,
                        mutedColor: mutedColor,
                        accentGreen: accentGreen,
                      ),
                    ),
                  if (products.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.search_off_rounded,
                                size: 48,
                                color: mutedColor,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Nenhum produto encontrado',
                                style: TextStyle(
                                  color: titleColor,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Tente buscar por outro termo, limpar os filtros ou selecionar outra categoria.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: mutedColor,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 16),
                              TextButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _selectedCategory = 'Todos';
                                    _nearbyOnly = false;
                                  });
                                },
                                child: Text(
                                  'Limpar filtros',
                                  style: TextStyle(color: accentGreen),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        14,
                        8,
                        14,
                        MediaQuery.paddingOf(context).bottom + 24,
                      ),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 220,
                              mainAxisExtent: 320,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                            ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) =>
                              ProductCard(product: products[index]),
                          childCount: products.length,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoriesDirectory({
    required List<String> categories,
    required List<Product> availableProducts,
    required bool isDark,
    required Color surfaceBg,
    required Color borderColor,
    required Color titleColor,
    required Color mutedColor,
    required Color accentGreen,
  }) {
    final counts = <String, int>{};
    for (final p in availableProducts) {
      counts[p.category] = (counts[p.category] ?? 0) + 1;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              'Explorar por categoria',
              style: TextStyle(
                color: titleColor,
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 82,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final category = categories[index];
                final count = counts[category] ?? 0;
                final style = _categoryStyle(category);
                return SizedBox(
                  width: 132,
                  child: Material(
                    color: surfaceBg,
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => setState(() => _selectedCategory = category),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderColor),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: style.color.withValues(
                                  alpha: isDark ? 0.22 : 0.14,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                style.icon,
                                size: 18,
                                color: isDark
                                    ? Color.lerp(
                                        style.color,
                                        Colors.white,
                                        0.30,
                                      )
                                    : style.color,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    category,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: titleColor,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    count == 0
                                        ? 'Ver itens'
                                        : '$count ${count == 1 ? 'item' : 'itens'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: count == 0
                                          ? accentGreen
                                          : mutedColor,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static ({IconData icon, Color color}) _categoryStyle(String category) {
    final normalized = category.toLowerCase();
    if (normalized.contains('mercado') || normalized.contains('aliment')) {
      return (icon: Icons.shopping_basket_rounded, color: const Color(0xFF16A34A));
    }
    if (normalized.contains('farm') || normalized.contains('saúde')) {
      return (icon: Icons.local_pharmacy_rounded, color: const Color(0xFFE11D48));
    }
    if (normalized.contains('eletrôn') ||
        normalized.contains('eletron') ||
        normalized.contains('celul') ||
        normalized.contains('tech')) {
      return (icon: Icons.devices_rounded, color: const Color(0xFF0284C7));
    }
    if (normalized.contains('casa') || normalized.contains('móve')) {
      return (icon: Icons.weekend_rounded, color: const Color(0xFFD97706));
    }
    if (normalized.contains('moda') ||
        normalized.contains('vestu') ||
        normalized.contains('calçad')) {
      return (icon: Icons.checkroom_rounded, color: const Color(0xFF9333EA));
    }
    if (normalized.contains('belez') || normalized.contains('estét')) {
      return (icon: Icons.spa_rounded, color: const Color(0xFFDB2777));
    }
    return (icon: Icons.grid_view_rounded, color: AppColors.primaryGreen);
  }

  Future<void> _openLocationFilters() async {
    await showLocationFilterSheet(
      context: context,
      cityController: _cityController,
      postalCodeController: _postalCodeController,
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (widget.initialProducts != null) {
      return _buildSearchPage(widget.initialProducts!);
    }
    final stream = _publishedProductsStream;
    if (stream == null) return _buildSearchPage(const []);

    return StreamBuilder<List<Product>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Não foi possível carregar os produtos: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => setState(
                        () => _publishedProductsStream = StoreRepository()
                            .watchPublishedProducts(),
                      ),
                      child: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return _buildSearchPage(snapshot.data!);
      },
    );
  }
}
