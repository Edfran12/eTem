import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/demo_products.dart';
import '../../domain/entities/product.dart';
import '../product_search_styles.dart';
import '../widgets/location_filter_sheet.dart';
import '../widgets/product_card.dart';

class SearchExplorePage extends StatefulWidget {
  const SearchExplorePage({super.key, this.initialCategory});

  final String? initialCategory;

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

  static List<String> get _categories {
    final productCategories =
        demoProducts.map((product) => product.category).toSet().toList()
          ..sort();
    return ['Todos', ...productCategories];
  }

  @override
  void initState() {
    super.initState();
    _selectedCategory = _categories.contains(widget.initialCategory)
        ? widget.initialCategory!
        : 'Todos';
  }

  @override
  void dispose() {
    _searchController.dispose();
    _cityController.dispose();
    _postalCodeController.dispose();
    super.dispose();
  }

  List<Product> get _filteredProducts {
    final query = _searchController.text.trim().toLowerCase();
    final city = _cityController.text.trim().toLowerCase();

    final list = demoProducts.where((product) {
      final matchesQuery =
          query.isEmpty ||
          product.name.toLowerCase().contains(query) ||
          product.store.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query);
      final matchesCity =
          city.isEmpty || product.city.toLowerCase().contains(city);
      final matchesCategory =
          _selectedCategory == 'Todos' || product.category == _selectedCategory;
      final matchesDistance = !_nearbyOnly || product.distanceInKm <= 2;

      return matchesQuery && matchesCity && matchesCategory && matchesDistance;
    }).toList();

    if (_sortBy == 'distance') {
      list.sort((a, b) => a.distanceInKm.compareTo(b.distanceInKm));
    }
    return list;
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
    final products = _filteredProducts;
    final cityLabel = _cityController.text.trim().isEmpty
        ? 'Todas as cidades'
        : _cityController.text.trim();

    return Scaffold(
      backgroundColor: productSearchBackground,
      appBar: AppBar(
        title: const Text(
          'Buscar Produtos',
          style: TextStyle(
            color: AppColors.darkPetrol,
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        centerTitle: false,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          TextButton.icon(
            onPressed: _openLocationFilters,
            icon: const Icon(
              Icons.location_on_rounded,
              size: 16,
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
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE9EFED), height: 1),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F7F5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: productSearchBorder),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 12),
                      const Icon(
                        Icons.search_rounded,
                        color: productSearchMuted,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: 'O que você quer encontrar perto?',
                            hintStyle: const TextStyle(
                              color: productSearchMuted,
                              fontSize: 13,
                            ),
                            isDense: true,
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.clear_rounded,
                                      size: 18,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Filtros de localização',
                        onPressed: _openLocationFilters,
                        icon: const Icon(Icons.tune_rounded, size: 18),
                        color: const Color(0xFF138B69),
                      ),
                      const SizedBox(width: 4),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ..._categories.map((cat) {
                        final isSelected = _selectedCategory == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(cat),
                            selected: isSelected,
                            onSelected: (selected) {
                              if (selected) {
                                setState(() => _selectedCategory = cat);
                              }
                            },
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? AppColors.darkPetrol
                                  : const Color(0xFF607475),
                            ),
                            backgroundColor: Colors.white,
                            selectedColor: const Color(0xFFD6F5E8),
                            side: BorderSide(
                              color: isSelected
                                  ? AppColors.primaryGreen
                                  : productSearchBorder,
                            ),
                            shape: const StadiumBorder(),
                            visualDensity: VisualDensity.compact,
                          ),
                        );
                      }),
                      FilterChip(
                        avatar: const Icon(Icons.near_me_rounded, size: 14),
                        label: const Text('Até 2 km'),
                        selected: _nearbyOnly,
                        onSelected: (val) => setState(() => _nearbyOnly = val),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          color: _nearbyOnly
                              ? AppColors.darkPetrol
                              : const Color(0xFF607475),
                          fontWeight: _nearbyOnly
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                        backgroundColor: Colors.white,
                        selectedColor: const Color(0xFFD6F5E8),
                        side: BorderSide(
                          color: _nearbyOnly
                              ? AppColors.primaryGreen
                              : productSearchBorder,
                        ),
                        shape: const StadiumBorder(),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
                if (_searchController.text.isEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.trending_up_rounded,
                        size: 15,
                        color: AppColors.primaryGreen,
                      ),
                      const SizedBox(width: 5),
                      const Text(
                        'Populares:',
                        style: TextStyle(
                          color: Color(0xFF788685),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children:
                                [
                                  'Tênis',
                                  'Fone',
                                  'Cafeteira',
                                  'Smartwatch',
                                  'Panelas',
                                  'Camisa',
                                ].map((term) {
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ActionChip(
                                      label: Text(term),
                                      labelStyle: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.darkPetrol,
                                      ),
                                      backgroundColor: const Color(0xFFF2F5F4),
                                      side: BorderSide.none,
                                      padding: EdgeInsets.zero,
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () {
                                        _searchController.text = term;
                                        setState(() {});
                                      },
                                    ),
                                  );
                                }).toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    _cityController.text.trim().isEmpty
                        ? '${products.length} ${products.length == 1 ? 'produto encontrado' : 'produtos encontrados'}'
                        : '${products.length} ${products.length == 1 ? 'produto' : 'produtos'} em ${_cityController.text.trim()}',
                    style: const TextStyle(
                      color: Color(0xFF788685),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  _nearbyOnly
                      ? 'Apenas lojas próximas'
                      : 'Mais próximos primeiro',
                  style: const TextStyle(
                    color: Color(0xFF138B69),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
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
                            color: productSearchMuted,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Nenhum produto encontrado',
                            style: TextStyle(
                              color: AppColors.darkPetrol,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Tente buscar por outro termo, limpar os filtros ou selecionar outra categoria.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF788685),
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
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 220,
                          mainAxisExtent: 340,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      return ProductCard(product: products[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
