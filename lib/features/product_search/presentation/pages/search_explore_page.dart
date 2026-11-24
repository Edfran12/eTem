import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../profile/data/repositories/store_repository.dart';
import '../../data/services/cep_location_service.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_categories.dart';
import '../../domain/entities/store_profile.dart';
import '../widgets/location_filter_sheet.dart';
import '../widgets/product_card.dart';

class SearchExplorePage extends StatefulWidget {
  const SearchExplorePage({
    super.key,
    this.initialCategory,
    this.initialQuery,
    this.loadPublishedProducts = false,
    this.onBackToHome,
    this.onNavigateToFavorites,
    this.onNavigateToProfile,
  });

  final String? initialCategory;
  final String? initialQuery;
  final bool loadPublishedProducts;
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
    if (widget.loadPublishedProducts) {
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
      final matchesCity =
          cityText.isEmpty ||
          cityText.contains('toda') ||
          product.city.toLowerCase().contains(cityText);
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
    final products = _filteredProducts(availableProducts, userLocation);
    final categories = productCategories(availableProducts);
    if (!categories.contains(_selectedCategory)) _selectedCategory = 'Todos';
    final cityLabel = userLocation.topBarLabel;

    return Scaffold(
      backgroundColor: AppColors.iceBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Cabeçalho Focado: Campo de Busca + Filtros
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Buscar Produtos',
                        style: TextStyle(
                          color: AppColors.darkPetrol,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _openLocationFilters,
                        icon: const Icon(
                          Icons.location_on_rounded,
                          size: 14,
                          color: AppColors.primaryGreen,
                        ),
                        label: Text(
                          cityLabel,
                          style: const TextStyle(
                            color: AppColors.darkPetrol,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Linha Superior: Campo de Busca Moderno + Botão de Filtros
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4F7F5),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 12),
                              const Icon(
                                Icons.search_rounded,
                                color: AppColors.primaryGreen,
                                size: 21,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: (_) => setState(() {}),
                                  textInputAction: TextInputAction.search,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textDark,
                                  ),
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    hintText:
                                        'Buscar produto ou loja próxima...',
                                    hintStyle: const TextStyle(
                                      color: AppColors.textMuted,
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
                                            color: AppColors.textMuted,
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
                            color: AppColors.softMint,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.mintBorder),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.tune_rounded,
                            size: 20,
                            color: AppColors.primaryGreen,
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
                            color: AppColors.slateLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.location_on_rounded,
                                size: 13,
                                color: AppColors.primaryGreen,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                cityLabel,
                                style: const TextStyle(
                                  color: AppColors.darkTeal,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 2),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 14,
                                color: AppColors.textMuted,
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
                                          ? AppColors.primaryGreen
                                          : AppColors.textMuted,
                                    ),
                                    backgroundColor: Colors.white,
                                    selectedColor: AppColors.softMint,
                                    side: BorderSide(
                                      color: isSelected
                                          ? AppColors.primaryGreen
                                          : const Color(0xFFE2E8F0),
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
                                avatar: const Icon(
                                  Icons.near_me_rounded,
                                  size: 13,
                                  color: AppColors.primaryGreen,
                                ),
                                label: const Text('Até 2 km'),
                                selected: _nearbyOnly,
                                onSelected: (value) =>
                                    setState(() => _nearbyOnly = value),
                                labelStyle: TextStyle(
                                  fontSize: 11.5,
                                  color: _nearbyOnly
                                      ? AppColors.primaryGreen
                                      : AppColors.textMuted,
                                  fontWeight: _nearbyOnly
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                ),
                                backgroundColor: Colors.white,
                                selectedColor: AppColors.softMint,
                                side: BorderSide(
                                  color: _nearbyOnly
                                      ? AppColors.primaryGreen
                                      : const Color(0xFFE2E8F0),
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
                  Text(
                    '${products.length} ${products.length == 1 ? 'produto encontrado' : 'produtos encontrados'}',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    _nearbyOnly
                        ? 'Apenas lojas próximas'
                        : 'Mais próximos primeiro',
                    style: const TextStyle(
                      color: AppColors.primaryGreen,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: products.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.search_off_rounded,
                              size: 48,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Nenhum produto encontrado',
                              style: TextStyle(
                                color: AppColors.darkTeal,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Tente buscar por outro termo, limpar os filtros ou selecionar outra categoria.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textMuted,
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
                              child: const Text('Limpar filtros'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : GridView.builder(
                      padding: EdgeInsets.fromLTRB(
                        14,
                        8,
                        14,
                        MediaQuery.paddingOf(context).bottom + 24,
                      ),
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 220,
                            mainAxisExtent: 320,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                      itemCount: products.length,
                      itemBuilder: (context, index) =>
                          ProductCard(product: products[index]),
                    ),
            ),
          ],
        ),
      ),
    );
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
