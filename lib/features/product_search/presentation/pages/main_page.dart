import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/demo_products.dart';
import '../../domain/entities/product.dart';
import '../product_search_styles.dart';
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
  final _cityController = TextEditingController(text: 'Feira de Santana');
  final _postalCodeController = TextEditingController();

  bool _nearbyOnly = false;

  List<Product> get _visibleProducts {
    final city = _cityController.text.trim().toLowerCase();

    return demoProducts.where((product) {
      final matchesCity =
          city.isEmpty || product.city.toLowerCase().contains(city);
      final matchesDistance = !_nearbyOnly || product.distanceInKm <= 2;

      return matchesCity && matchesDistance;
    }).toList();
  }

  @override
  void dispose() {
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
        toolbarHeight: 76,
        titleSpacing: 18,
        title: const _GreetingTitle(),
        actions: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFF4F8F6),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE7EFEB)),
            ),
            child: IconButton(
              tooltip: 'Notificações',
              icon: const Icon(
                Icons.notifications_none_rounded,
                color: AppColors.darkPetrol,
                size: 21,
              ),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Notificações serão conectadas futuramente.'),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 16, 0),
            child: Tooltip(
              message: 'Abrir perfil',
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Perfil disponível na aba Perfil.'),
                      ),
                    );
                  },
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 44,
                    height: 44,
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [AppColors.primaryGreen, Color(0xFFB5EED6)],
                      ),
                    ),
                    child: const CircleAvatar(
                      backgroundColor: Color(0xFFEAF8F1),
                      child: Icon(
                        Icons.person_rounded,
                        size: 22,
                        color: AppColors.darkPetrol,
                      ),
                    ),
                  ),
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
                    onLocationTap: _openLocationFilters,
                  ),
                  const SizedBox(height: 18),
                  const PromoBannersSection(),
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
