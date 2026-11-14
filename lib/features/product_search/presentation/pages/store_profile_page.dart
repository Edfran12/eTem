import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/store_profile.dart';
import 'product_detail_page.dart';

class StoreProfilePage extends StatefulWidget {
  const StoreProfilePage({required this.store, super.key});

  final StoreProfile store;

  @override
  State<StoreProfilePage> createState() => _StoreProfilePageState();
}

class _StoreProfilePageState extends State<StoreProfilePage> {
  int _selectedTabIndex = 1; // Inicia na aba "Produtos" como no protótipo
  bool _isFollowing = false;

  final List<String> _sortOptions = ['Popularidade', 'Menor preço', 'Mais recentes'];
  int _sortIndex = 0;

  String get _currentSortLabel => _sortOptions[_sortIndex];

  void _cycleSort() {
    setState(() {
      _sortIndex = (_sortIndex + 1) % _sortOptions.length;
    });
  }

  void _toggleFollow() {
    setState(() {
      _isFollowing = !_isFollowing;
    });
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isFollowing
              ? 'Você agora segue ${widget.store.name} e receberá notificações de promoções!'
              : 'Você deixou de seguir ${widget.store.name}.',
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: AppColors.darkTeal,
      ),
    );
  }

  void _openCompareModal(Product product) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.softMint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'COMPARADOR ETEM!',
                  style: TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                product.name,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Comparação em lojas a até 2 km de você',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),

              // Esta Loja (Melhor Preço)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.softMint,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.primaryGreen, width: 1.5),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${widget.store.name} (Esta loja)',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.darkTeal,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.store.distanceInKm.toStringAsFixed(1)} km • Melhor preço perto de você',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.primaryGreen,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      product.price,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: AppColors.darkTeal,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Outras Lojas
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Outras lojas do bairro',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF334155),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Preço médio na sua região',
                          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                    Text(
                      product.oldPrice,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.darkTeal,
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text('Fechar', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ProductDetailPage(product: product),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text('Ver Produto', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  String _getStoreInitials(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.length >= 2) {
      return (words[0][0] + words[1][0]).toUpperCase();
    }
    return name.substring(0, math.min(2, name.length)).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final initials = _getStoreInitials(store.name);

    return Scaffold(
      backgroundColor: AppColors.iceBackground,
      body: SafeArea(
        child: Column(
          children: [
            // ÁREA SUPERIOR BRANCA: Barra de Ações + Cabeçalho da Loja + Abas
            Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x10073B3A),
                    blurRadius: 18,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Barra de Voltar + Ações
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                          color: AppColors.darkTeal,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.search_rounded, size: 22),
                              color: AppColors.darkTeal,
                              tooltip: 'Buscar na loja',
                              onPressed: () {
                                setState(() => _selectedTabIndex = 1);
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.share_outlined, size: 20),
                              color: AppColors.darkTeal,
                              tooltip: 'Compartilhar',
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Link da loja copiado!')),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Perfil da Loja (Avatar + Nome + Badge Verificada + Seguir)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              // Avatar estilizado
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      AppColors.darkTeal,
                                      Color(0xFF0F4C4A),
                                    ],
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x33073B3A),
                                      blurRadius: 14,
                                      offset: Offset(0, 6),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: RichText(
                                  text: TextSpan(
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.5,
                                    ),
                                    children: [
                                      TextSpan(text: initials.isNotEmpty ? initials[0] : 'L'),
                                      TextSpan(
                                        text: initials.length > 1 ? initials[1] : 'P',
                                        style: const TextStyle(color: AppColors.primaryGreen),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      store.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.verified_rounded,
                                          size: 14,
                                          color: AppColors.primaryGreen,
                                        ),
                                        const SizedBox(width: 4),
                                        const Text(
                                          'Verificada',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primaryGreen,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const Text('•', style: TextStyle(color: Color(0xFFCBD5E1))),
                                        const SizedBox(width: 6),
                                        Text(
                                          '${store.distanceInKm.toStringAsFixed(1)} km',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textMuted,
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

                        // Ações rápidas: Localização + Seguir
                        Row(
                          children: [
                            InkWell(
                              onTap: () => setState(() => _selectedTabIndex = 2),
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: const BoxDecoration(
                                  color: AppColors.softMint,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.location_on_rounded,
                                  size: 17,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: _toggleFollow,
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                decoration: BoxDecoration(
                                  color: _isFollowing ? AppColors.softMint : Colors.white,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: _isFollowing ? AppColors.primaryGreen : const Color(0xFFE2E8F0),
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x0A073B3A),
                                      blurRadius: 8,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  _isFollowing ? 'Seguindo ✓' : 'Seguir',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: _isFollowing ? AppColors.darkTeal : AppColors.primaryGreen,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Abas com Divisores Sutis (Vitrine, Produtos, Sobre a Loja)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _tabButton(label: 'Vitrine', tabIndex: 0),
                        Container(width: 1, height: 16, color: const Color(0xFFE2E8F0), margin: const EdgeInsets.only(bottom: 12)),
                        _tabButton(label: 'Produtos', tabIndex: 1),
                        Container(width: 1, height: 16, color: const Color(0xFFE2E8F0), margin: const EdgeInsets.only(bottom: 12)),
                        _tabButton(label: 'Sobre a Loja', tabIndex: 2),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // CONTEÚDO DINÂMICO DAS ABAS
            Expanded(
              child: IndexedStack(
                index: _selectedTabIndex,
                children: [
                  _buildVitrineView(),
                  _buildProdutosView(),
                  _buildSobreView(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabButton({required String label, required int tabIndex}) {
    final isSelected = _selectedTabIndex == tabIndex;
    return InkWell(
      onTap: () => setState(() => _selectedTabIndex = tabIndex),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8, top: 4),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? AppColors.primaryGreen : AppColors.textMuted,
                ),
              ),
            ),
            Container(
              height: 3,
              width: 50,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primaryGreen : Colors.transparent,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= ABA 1: PRODUTOS =================
  Widget _buildProdutosView() {
    final products = widget.store.products;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cards Promo com Ícones Saltando no Topo
          SizedBox(
            height: 220,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
              physics: const BouncingScrollPhysics(),
              children: [
                _buildJumpPromoCard(
                  title: 'ÁUDIO & FONES',
                  description: 'Ofertas com até 35% de desconto para retirar hoje.',
                  badgeLabel: 'Oferta Local',
                  headerGradient: const LinearGradient(
                    colors: [Color(0xFFFF5147), Color(0xFFFF7A45)],
                  ),
                  badgeGradient: const LinearGradient(
                    colors: [Color(0xFFFF7A45), Color(0xFFFF4D8D)],
                  ),
                  icon: Icons.headphones_rounded,
                  iconBoxBg: AppColors.darkTeal,
                  iconColor: AppColors.turquoise,
                  rotationAngle: -12 * math.pi / 180,
                ),
                const SizedBox(width: 14),
                _buildJumpPromoCard(
                  title: 'ACESSÓRIOS',
                  description: 'Cabos, powerbanks e carregadores pelo menor preço do bairro.',
                  badgeLabel: 'Menor Preço',
                  headerGradient: const LinearGradient(
                    colors: [AppColors.darkTeal, AppColors.primaryGreen],
                  ),
                  badgeColor: AppColors.primaryGreen,
                  icon: Icons.bolt_rounded,
                  iconBoxBg: Colors.white,
                  iconColor: AppColors.primaryGreen,
                  rotationAngle: 6 * math.pi / 180,
                ),
              ],
            ),
          ),

          // Barra Ordenar + Filtro
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  onTap: _cycleSort,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        const Text(
                          'Ordenar por: ',
                          style: TextStyle(fontSize: 13, color: AppColors.textMuted, fontWeight: FontWeight.w500),
                        ),
                        Text(
                          _currentSortLabel,
                          style: const TextStyle(fontSize: 13, color: AppColors.primaryGreen, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.tune_rounded, size: 20, color: AppColors.darkTeal),
                  onPressed: _cycleSort,
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
          ),

          // Grid de Produtos em 2 Colunas
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisExtent: 228,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: products.length,
              itemBuilder: (context, index) {
                final product = products[index];
                return _buildStoreProductCard(product);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJumpPromoCard({
    required String title,
    required String description,
    required String badgeLabel,
    required LinearGradient headerGradient,
    required IconData icon,
    required Color iconBoxBg,
    required Color iconColor,
    required double rotationAngle,
    LinearGradient? badgeGradient,
    Color? badgeColor,
  }) {
    return Container(
      width: 228,
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18073B3A),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cabeçalho Gradiente
              Container(
                height: 82,
                decoration: BoxDecoration(
                  gradient: headerGradient,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
                ),
              ),

              // Conteúdo Inferior
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textDark,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        gradient: badgeGradient,
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badgeLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Ícone Saltando no Topo
          Positioned(
            top: -16,
            left: 0,
            right: 0,
            child: Center(
              child: Transform.rotate(
                angle: rotationAngle,
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: iconBoxBg,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x2E073B3A),
                        blurRadius: 14,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, color: iconColor, size: 36),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreProductCard(Product product) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10073B3A),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openCompareModal(product),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Área da Imagem com Tag
                Stack(
                  children: [
                    Container(
                      height: 94,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.softMint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.devices_rounded,
                        color: AppColors.darkTeal,
                        size: 38,
                      ),
                    ),
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          product.discount > 0 ? '-${product.discount}%' : 'Menor preço',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Título em até 2 linhas
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                    height: 1.2,
                  ),
                ),
                const Spacer(),

                // Preço
                Text(
                  product.price,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primaryGreen,
                  ),
                ),
                const SizedBox(height: 3),

                // Estrelas + Avaliações
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '★★★★★',
                      style: TextStyle(
                        color: AppColors.primaryGreen,
                        fontSize: 10.5,
                        letterSpacing: -1,
                      ),
                    ),
                    Text(
                      '(48)',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ================= ABA 2: VITRINE =================
  Widget _buildVitrineView() {
    final categories = widget.store.categories;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Destaque do Bairro
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.darkTeal, AppColors.primaryGreen],
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x28073B3A),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'DESTAQUE DO BAIRRO',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFA7F3D0),
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Top 1 em ${categories.isNotEmpty ? categories.first : 'Produtos'}\ncom Menor Preço',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Mais de 70% dos produtos de ${widget.store.name} estão abaixo da média de preços da região.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFD1FAE5),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Categorias da Loja
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0C073B3A),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Categorias da loja',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkTeal,
                      ),
                    ),
                    Text(
                      '${widget.store.products.length} itens',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories.map((cat) {
                    final count = widget.store.products.where((p) => p.category == cat).length;
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.softMint,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$cat ($count)',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.darkTeal,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================= ABA 3: SOBRE A LOJA =================
  Widget _buildSobreView() {
    final store = widget.store;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
      child: Column(
        children: [
          // Card de Localização com Mapa Estilizado
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0C073B3A),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                // Mapa Estilizado com Pin
                Container(
                  height: 130,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.softMint,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.mintBorder),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Linhas decorativas de mapa
                      Positioned(
                        top: 30,
                        left: 0,
                        right: 0,
                        child: Container(height: 4, color: Colors.white.withOpacity(0.6)),
                      ),
                      Positioned(
                        top: 0,
                        bottom: 0,
                        left: 80,
                        child: Container(width: 4, color: Colors.white.withOpacity(0.6)),
                      ),
                      Positioned(
                        top: 0,
                        bottom: 0,
                        right: 90,
                        child: Container(width: 6, color: Colors.white.withOpacity(0.5)),
                      ),

                      // Marcador Central
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.primaryGreen,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x33073B3A),
                                  blurRadius: 10,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: const Icon(Icons.location_on_rounded, color: Colors.white, size: 22),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.darkTeal,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'A ${store.distanceInKm.toStringAsFixed(1)} km de você',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Endereço + Botão Rota
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Endereço',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${store.neighborhood}, ${store.city}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Traçando melhor rota para ${store.name}...')),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                      child: const Text('Traçar rota', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Informações Práticas da Loja
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0C073B3A),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                _infoRow(
                  label: 'Horário hoje',
                  value: 'Aberto • 09:00 às 19:00',
                  valueColor: AppColors.primaryGreen,
                ),
                const Divider(color: Color(0xFFF1F5F9), height: 22),
                _infoRow(
                  label: 'Retirada na loja',
                  value: 'Pronta em 15 min (Grátis)',
                  valueColor: AppColors.darkTeal,
                ),
                const Divider(color: Color(0xFFF1F5F9), height: 22),
                _infoRow(
                  label: 'Avaliação local',
                  value: '★ 4.9 (128 avaliações)',
                  valueColor: AppColors.darkTeal,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow({required String label, required String value, required Color valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
