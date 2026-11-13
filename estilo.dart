import 'package:flutter/material.dart';

void main() {
  runApp(const EtemApp());
}

class EtemApp extends StatelessWidget {
  const EtemApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'eTem!',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(
          seedColor: EtemColors.primaryGreen,
          primary: EtemColors.primaryGreen,
          secondary: EtemColors.darkTeal,
        ),
      ),
      home: const EtemHomeScreen(),
    );
  }
}

class EtemColors {
  static const Color primaryGreen = Color(0xFF15B976);
  static const Color darkTeal = Color(0xFF073B3A);
  static const Color darkTealLight = Color(0xFF0C5654);
  static const Color softMint = Color(0xFFE6FAF3);
  static const Color mintBorder = Color(0xFFCFF5E7);
  static const Color mintAccent = Color(0xFF5EF2B5);
  static const Color cardBgLight = Color(0xFFF4F9F7);
  static const Color textMuted = Color(0xFF64748B);
}

class EtemHomeScreen extends StatefulWidget {
  const EtemHomeScreen({super.key});

  @override
  State<EtemHomeScreen> createState() => _EtemHomeScreenState();
}

class _EtemHomeScreenState extends State<EtemHomeScreen> {
  int _selectedCategoryIndex = 0;
  int _currentNavIndex = 0;
  String _selectedRadius = 'Centro • Raio 2 km';

  final List<_CategoryData> _categories = const [
    _CategoryData('Todos', Icons.grid_view_rounded),
    _CategoryData('Mercado', Icons.shopping_cart_outlined),
    _CategoryData('Farmácia', Icons.local_pharmacy_outlined),
    _CategoryData('Eletrônicos', Icons.devices_outlined),
    _CategoryData('Casa', Icons.chair_outlined),
    _CategoryData('Moda', Icons.shopping_bag_outlined),
  ];

  final List<_ProductCompareData> _products = const [
    _ProductCompareData(
      title: 'Fone Bluetooth TWS Pro Cancelamento Ruído',
      badgeText: '-22% menor',
      badgeColor: EtemColors.primaryGreen,
      storesCountText: 'Tem em 5 lojas próximas',
      minPrice: 'R\$ 119,90',
      distance: '450m',
      icon: Icons.headphones_rounded,
    ),
    _ProductCompareData(
      title: 'Café Especial Torra Média 500g',
      badgeText: '4 ofertas',
      badgeColor: EtemColors.darkTeal,
      storesCountText: 'Tem em 4 lojas próximas',
      minPrice: 'R\$ 26,50',
      distance: '280m',
      icon: Icons.coffee_rounded,
    ),
    _ProductCompareData(
      title: 'Carregador Turbo USB-C 20W Original',
      badgeText: '-15% menor',
      badgeColor: EtemColors.primaryGreen,
      storesCountText: 'Tem em 6 lojas próximas',
      minPrice: 'R\$ 64,90',
      distance: '600m',
      icon: Icons.bolt_rounded,
    ),
  ];

  final List<_StoreData> _stores = const [
    _StoreData(
      initials: 'MV',
      name: 'Mercado Vida Boa',
      categoryAndHours: 'Supermercado • Aberto até 21h',
      rating: '4.8',
      distance: '320 m',
      highlight: '142 itens no eTem!',
      isDarkAvatar: false,
    ),
    _StoreData(
      initials: 'TC',
      name: 'TechCenter Acessórios',
      categoryAndHours: 'Eletrônicos • Aberto até 19h',
      rating: '4.9',
      distance: '450 m',
      highlight: 'Menor preço da região',
      isDarkAvatar: true,
    ),
    _StoreData(
      initials: 'FP',
      name: 'Farmácia Popular Central',
      categoryAndHours: 'Farmácia • Aberto 24h',
      rating: '4.7',
      distance: '580 m',
      highlight: 'Entrega ou retirada rápida',
      isDarkAvatar: false,
    ),
  ];

  void _openLocationPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        final options = [
          'Centro • Raio 1 km',
          'Centro • Raio 2 km',
          'Centro • Raio 5 km',
          'Toda a cidade',
        ];
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Raio de busca local',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: EtemColors.darkTeal,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Mostrando lojas e preços próximos a você',
                style: TextStyle(fontSize: 13, color: EtemColors.textMuted),
              ),
              const SizedBox(height: 12),
              ...options.map(
                (option) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.location_on_rounded,
                    color: _selectedRadius == option
                        ? EtemColors.primaryGreen
                        : EtemColors.textMuted,
                  ),
                  title: Text(
                    option,
                    style: TextStyle(
                      fontWeight: _selectedRadius == option
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: EtemColors.darkTeal,
                    ),
                  ),
                  trailing: _selectedRadius == option
                      ? const Icon(Icons.check_circle_rounded,
                          color: EtemColors.primaryGreen)
                      : null,
                  onTap: () {
                    setState(() => _selectedRadius = option);
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Onda decorativa superior (mesma identidade das telas iniciais)
          SizedBox(
            height: 210,
            width: double.infinity,
            child: CustomPaint(painter: _TopWavePainter()),
          ),

          // Conteúdo principal
          SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 14),
                  _buildSearchBar(),
                  const SizedBox(height: 18),
                  _buildCategories(),
                  const SizedBox(height: 20),
                  _buildLocalBanner(),
                  const SizedBox(height: 24),
                  _buildCompareSection(),
                  const SizedBox(height: 24),
                  _buildNearbyStoresSection(),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              // Mini Logo eTem!
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: EtemColors.darkTeal,
                  borderRadius: BorderRadius.circular(12),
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
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.8,
                    ),
                    children: [
                      TextSpan(text: 'e', style: TextStyle(color: Colors.white)),
                      TextSpan(
                        text: 'T',
                        style: TextStyle(color: EtemColors.primaryGreen),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Você está em',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: EtemColors.textMuted,
                    ),
                  ),
                  InkWell(
                    onTap: _openLocationPicker,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            size: 15,
                            color: EtemColors.primaryGreen,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            _selectedRadius,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: EtemColors.darkTeal,
                            ),
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: EtemColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Botão de Notificações
          Stack(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.grey.shade200),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0D000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.notifications_none_rounded,
                    color: EtemColors.darkTeal,
                    size: 22,
                  ),
                  onPressed: () {},
                ),
              ),
              Positioned(
                top: 10,
                right: 11,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: EtemColors.primaryGreen,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A073B3A),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(
              Icons.search_rounded,
              color: EtemColors.primaryGreen,
              size: 22,
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Perguntou se tem? Busque aqui...',
                  hintStyle: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF94A3B8),
                  ),
                  border: InputBorder.none,
                  isDense: true,
                ),
                style: TextStyle(
                  fontSize: 14,
                  color: EtemColors.darkTeal,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            InkWell(
              onTap: () {},
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: EtemColors.softMint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  size: 18,
                  color: EtemColors.darkTeal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategories() {
    return SizedBox(
      height: 86,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final item = _categories[index];
          final isSelected = _selectedCategoryIndex == index;

          return GestureDetector(
            onTap: () => setState(() => _selectedCategoryIndex = index),
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? EtemColors.primaryGreen
                        : EtemColors.softMint,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isSelected
                          ? EtemColors.primaryGreen
                          : EtemColors.mintBorder,
                    ),
                    boxShadow: isSelected
                        ? const [
                            BoxShadow(
                              color: Color(0x3315B976),
                              blurRadius: 8,
                              offset: Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    item.icon,
                    size: 25,
                    color: isSelected ? Colors.white : EtemColors.primaryGreen,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected
                        ? EtemColors.darkTeal
                        : EtemColors.textMuted,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLocalBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            colors: [EtemColors.darkTeal, EtemColors.darkTealLight],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x26073B3A),
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Positioned(
                right: -24,
                bottom: -28,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: const BoxDecoration(
                    color: Color(0x2615B976),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0x3315B976),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'COMÉRCIO LOCAL',
                              style: TextStyle(
                                color: EtemColors.mintAccent,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            '38 lojas abertas\na menos de 2 km',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: () {
                              setState(() => _currentNavIndex = 1);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: EtemColors.primaryGreen,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: const StadiumBorder(),
                            ),
                            icon: const Text(
                              'Ver no mapa',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            label: const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: const Color(0x1FFFFFFF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.location_on_rounded,
                        size: 40,
                        color: EtemColors.mintAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompareSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Compare preços perto de você',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: EtemColors.darkTeal,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Mesmo produto em várias lojas da região',
                      style: TextStyle(
                        fontSize: 12,
                        color: EtemColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {},
                child: const Text(
                  'Ver tudo',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: EtemColors.primaryGreen,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 286,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: _products.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              return _ProductCompareCard(product: _products[index]);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyStoresSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Lojas perto de você',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: EtemColors.darkTeal,
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _currentNavIndex = 1),
                child: const Text(
                  'Mapa',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: EtemColors.primaryGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _stores.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              return _StoreTile(store: _stores[index]);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _currentNavIndex,
        onTap: (index) => setState(() => _currentNavIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        elevation: 0,
        selectedItemColor: EtemColors.primaryGreen,
        unselectedItemColor: const Color(0xFF94A3B8),
        selectedFontSize: 11,
        unselectedFontSize: 11,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Início',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.location_on_outlined),
            activeIcon: Icon(Icons.location_on_rounded),
            label: 'Mapa',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_rounded),
            label: 'Comparar',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite_border_rounded),
            activeIcon: Icon(Icons.favorite_rounded),
            label: 'Salvos',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

class _ProductCompareCard extends StatelessWidget {
  final _ProductCompareData product;

  const _ProductCompareCard({required this.product});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 192,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08073B3A),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Imagem / Ícone do Produto
          Container(
            height: 104,
            width: double.infinity,
            decoration: BoxDecoration(
              color: EtemColors.cardBgLight,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Stack(
              children: [
                Center(
                  child: Icon(
                    product.icon,
                    size: 46,
                    color: const Color(0xB3073B3A),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: product.badgeColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      product.badgeText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            product.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: EtemColors.darkTeal,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: EtemColors.primaryGreen,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  product.storesCountText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: EtemColors.primaryGreen,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Divider(height: 14, color: Colors.grey.shade200),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'A partir de',
                    style: TextStyle(fontSize: 10, color: EtemColors.textMuted),
                  ),
                  Text(
                    product.minPrice,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: EtemColors.darkTeal,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  product.distance,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: EtemColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 32,
            child: ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: EtemColors.softMint,
                foregroundColor: EtemColors.darkTeal,
                elevation: 0,
                padding: EdgeInsets.zero,
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Comparar preços →',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StoreTile extends StatelessWidget {
  final _StoreData store;

  const _StoreTile({required this.store});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: const [
            BoxShadow(
              color: Color(0x06073B3A),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: store.isDarkAvatar
                    ? EtemColors.darkTeal
                    : EtemColors.softMint,
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: Text(
                store.initials,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: store.isDarkAvatar
                      ? EtemColors.mintAccent
                      : EtemColors.darkTeal,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          store.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: EtemColors.darkTeal,
                          ),
                        ),
                      ),
                      Text(
                        '★ ${store.rating}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: EtemColors.primaryGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    store.categoryAndHours,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: EtemColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          store.distance,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: EtemColors.darkTeal,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          store.highlight,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: EtemColors.primaryGreen,
                          ),
                        ),
                      ),
                    ],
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

class _TopWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [EtemColors.mintBorder, EtemColors.softMint, Colors.white],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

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
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CategoryData {
  final String label;
  final IconData icon;
  const _CategoryData(this.label, this.icon);
}

class _ProductCompareData {
  final String title;
  final String badgeText;
  final Color badgeColor;
  final String storesCountText;
  final String minPrice;
  final String distance;
  final IconData icon;

  const _ProductCompareData({
    required this.title,
    required this.badgeText,
    required this.badgeColor,
    required this.storesCountText,
    required this.minPrice,
    required this.distance,
    required this.icon,
  });
}

class _StoreData {
  final String initials;
  final String name;
  final String categoryAndHours;
  final String rating;
  final String distance;
  final String highlight;
  final bool isDarkAvatar;

  const _StoreData({
    required this.initials,
    required this.name,
    required this.categoryAndHours,
    required this.rating,
    required this.distance,
    required this.highlight,
    required this.isDarkAvatar,
  });
}