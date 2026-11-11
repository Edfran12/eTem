import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/demo_products.dart';
import '../../domain/entities/product.dart';
import '../product_search_styles.dart';
import '../widgets/category_selector.dart';
import '../widgets/location_filter_sheet.dart';
import '../widgets/nearby_products_section.dart';
import '../widgets/product_search_header.dart';
import '../widgets/promo_banners_section.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  final _productController = TextEditingController();
  final _cityController = TextEditingController(text: 'Feira de Santana');
  final _postalCodeController = TextEditingController();

  String _selectedCategory = 'Todos';
  bool _nearbyOnly = false;

  List<Product> get _visibleProducts {
    final query = _productController.text.trim().toLowerCase();
    final city = _cityController.text.trim().toLowerCase();

    return demoProducts.where((product) {
      final matchesQuery =
          query.isEmpty ||
          product.name.toLowerCase().contains(query) ||
          product.store.toLowerCase().contains(query);
      final matchesCity =
          city.isEmpty || product.city.toLowerCase().contains(city);
      final matchesCategory =
          _selectedCategory == 'Todos' || product.category == _selectedCategory;
      final matchesDistance = !_nearbyOnly || product.distanceInKm <= 2;

      return matchesQuery && matchesCity && matchesCategory && matchesDistance;
    }).toList();
  }

  @override
  void dispose() {
    _productController.dispose();
    _cityController.dispose();
    _postalCodeController.dispose();
    super.dispose();
  }

  Future<void> _openLocationFilters() async {
    await showLocationFilterSheet(
      context: context,
      cityController: _cityController,
      postalCodeController: _postalCodeController,
    );
    if (mounted) setState(() {});
  }

  void _showMapNotice() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('O mapa será conectado futuramente.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final city = _cityController.text.trim();

    return Scaffold(
      backgroundColor: productSearchBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 20,
        title: const _GreetingTitle(),
        actions: [
          IconButton(
            tooltip: 'Notificações',
            icon: const Icon(
              Icons.notifications_outlined,
              color: AppColors.darkPetrol,
            ),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Notificações serão conectadas futuramente.'),
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Perfil disponível na aba Perfil.'),
                  ),
                );
              },
              child: const CircleAvatar(
                radius: 18,
                backgroundColor: Color(0xFFD6F5E8),
                child: Icon(
                  Icons.person_rounded,
                  size: 20,
                  color: AppColors.primaryGreen,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: 12, bottom: 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProductSearchHeader(
                    city: city,
                    productController: _productController,
                    onLocationTap: _openLocationFilters,
                    onProductChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 18),
                  const PromoBannersSection(),
                  const SizedBox(height: 18),
                  CategorySelector(
                    selected: _selectedCategory,
                    onSelected: (category) {
                      setState(() => _selectedCategory = category);
                    },
                  ),
                  const SizedBox(height: 24),
                  NearbyProductsSection(
                    products: _visibleProducts,
                    nearbyOnly: _nearbyOnly,
                    onNearbyChanged: (value) {
                      setState(() => _nearbyOnly = value);
                    },
                    onFiltersTap: _openLocationFilters,
                    onMapTap: _showMapNotice,
                  ),
                  const SizedBox(height: 14),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'Produtos, preços e distâncias são ilustrativos. A integração com lojas e consulta de CEP será adicionada depois.',
                      style: TextStyle(
                        color: productSearchMuted,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GreetingTitle extends StatelessWidget {
  const _GreetingTitle();

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Bom dia! 👋';
    if (hour < 18) return 'Boa tarde! 👋';
    return 'Boa noite! 👋';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _greeting,
          style: const TextStyle(
            color: AppColors.darkPetrol,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
        const Text(
          'O que você procura hoje?',
          style: TextStyle(
            color: Color(0xFF788685),
            fontSize: 12,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}
