import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/demo_products.dart';
import '../../domain/entities/product.dart';
import '../product_search_styles.dart';
import '../widgets/location_filter_sheet.dart';
import '../widgets/nearby_stores_section.dart';
import '../widgets/nearby_products_section.dart';
import '../widgets/promo_banners_section.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key, this.loadPublishedPromos = false});

  final bool loadPublishedPromos;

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

  String get _cityLabel {
    final city = _cityController.text.trim();
    if (city.isEmpty) return 'Escolher cidade';
    return city;
  }

  @override
  Widget build(BuildContext context) {
    final city = _cityController.text.trim();
    final products = _visibleProducts;

    return Scaffold(
      backgroundColor: productSearchBackground,
      appBar: AppBar(
        backgroundColor: const Color(0xFFE6FAF3),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 58,
        titleSpacing: 18,
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.darkPetrol,
                borderRadius: BorderRadius.circular(10),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F073B3A),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.8,
                  ),
                  children: [
                    TextSpan(
                      text: 'e',
                      style: TextStyle(color: Colors.white),
                    ),
                    TextSpan(
                      text: 'T',
                      style: TextStyle(color: AppColors.primaryGreen),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _GreetingTitle(
                cityLabel: _cityLabel,
                nearbyOnly: _nearbyOnly,
                onTap: _openLocationFilters,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Stack(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    tooltip: 'Notificações em breve',
                    constraints: const BoxConstraints.tightFor(
                      width: 38,
                      height: 38,
                    ),
                    padding: EdgeInsets.zero,
                    icon: const Icon(
                      Icons.notifications_none_rounded,
                      color: AppColors.darkPetrol,
                      size: 20,
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Notificações serão conectadas futuramente.',
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 9,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryGreen,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 250,
            child: IgnorePointer(
              child: CustomPaint(painter: _HomeHeaderWavePainter()),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(top: 2, bottom: 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      NearbyStoresSection(
                        products: products,
                        city: city,
                        onMapTap: _showMapNotice,
                      ),
                      const SizedBox(height: 20),
                      PromoBannersSection(
                        loadPublishedFromCloud: widget.loadPublishedPromos,
                      ),
                      const SizedBox(height: 24),
                      NearbyProductsSection(
                        products: products,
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
        ],
      ),
    );
  }
}

class _GreetingTitle extends StatelessWidget {
  const _GreetingTitle({
    required this.cityLabel,
    required this.nearbyOnly,
    required this.onTap,
  });

  final String cityLabel;
  final bool nearbyOnly;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Você está em',
            style: TextStyle(
              color: Color(0xFF788685),
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                size: 14,
                color: AppColors.primaryGreen,
              ),
              const SizedBox(width: 2),
              Flexible(
                child: Text(
                  '$cityLabel • ${nearbyOnly ? 'Raio 2 km' : 'Toda a cidade'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.darkPetrol,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: productSearchMuted,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HomeHeaderWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFCFF5E7), Color(0xFFE6FAF3), Colors.white],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Offset.zero & size);

    final path = Path()
      ..lineTo(0, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height * 0.92,
        size.width * 0.62,
        size.height * 0.62,
      )
      ..quadraticBezierTo(
        size.width * 0.86,
        size.height * 0.42,
        size.width,
        size.height * 0.55,
      )
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _HomeHeaderWavePainter oldDelegate) => false;
}
