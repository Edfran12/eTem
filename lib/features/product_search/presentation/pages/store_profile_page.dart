import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/store_profile.dart';
import '../../../profile/data/repositories/store_repository.dart';
import 'product_detail_page.dart';

class StoreProfilePage extends StatefulWidget {
  const StoreProfilePage({
    required this.store,
    super.key,
    this.repository,
    this.isOwnerMode = false,
    this.onEditProfile,
  });

  final StoreProfile store;
  final StoreManagementRepository? repository;
  /// Quando verdadeiro, exibe controles de edição (modo lojista).
  final bool isOwnerMode;
  /// Callback chamado ao tocar "Editar perfil" no modo lojista.
  final VoidCallback? onEditProfile;

  @override
  State<StoreProfilePage> createState() => _StoreProfilePageState();
}

class _StoreProfilePageState extends State<StoreProfilePage> {
  int _selectedTabIndex = 0;
  bool _isFollowing = false;
  String _selectedCategory = 'Todos';
  StoreManagementRepository? _repository;
  Stream<List<Product>>? _storeProductsStream;

  final List<String> _sortOptions = [
    'Popularidade',
    'Menor preço',
    'Mais recentes',
  ];
  int _sortIndex = 0;

  String get _currentSortLabel => _sortOptions[_sortIndex];
  Color get _primaryColor => Color(widget.store.primaryColorValue);
  Color get _secondaryColor => Color(widget.store.secondaryColorValue);
  Color get _secondaryTextColor => _secondaryColor.computeLuminance() > 0.5
      ? AppColors.textDark
      : _secondaryColor;
  Color get _primaryTextColor => _primaryColor.computeLuminance() > 0.5
      ? AppColors.textDark
      : Colors.white;
  Color get _bannerTextColor =>
      (_primaryColor.computeLuminance() + _secondaryColor.computeLuminance()) /
              2 >
          0.48
      ? AppColors.textDark
      : Colors.white;

  @override
  void initState() {
    super.initState();
    if (widget.repository != null) {
      _repository = widget.repository;
      if (widget.store.ownerUid.isNotEmpty) {
        _storeProductsStream = widget.repository!.watchPublishedProductsForOwner(
          widget.store.ownerUid,
        );
      }
    } else if (widget.store.ownerUid.isNotEmpty) {
      try {
        final repo = StoreRepository();
        _repository = repo;
        _storeProductsStream = repo.watchPublishedProductsForOwner(
          widget.store.ownerUid,
        );
      } catch (_) {
        // Firebase not initialized in tests or offline
      }
    }
  }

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
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Color.lerp(_primaryColor, Colors.white, 0.9)!,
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
                  color: Color.lerp(_primaryColor, Colors.white, 0.9)!,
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
                          widget.store.hasDistance
                              ? '${widget.store.distanceInKm.toStringAsFixed(1)} km • Melhor preço perto de você'
                              : 'Preço disponível na loja',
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
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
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
                      child: const Text(
                        'Fechar',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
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
                      child: const Text(
                        'Ver Produto',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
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
            // Banner de preview (modo lojista)
            if (widget.isOwnerMode)
              Material(
                color: const Color(0xFF1A4D4B),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.visibility_outlined,
                        color: Color(0xFF7CE0C0),
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Prévia da sua vitrine — é assim que os clientes veem sua loja.',
                          style: TextStyle(
                            color: Color(0xFFB2EDD8),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 20,
                          ),
                          color: AppColors.darkTeal,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const Text(
                          'Perfil da loja',
                          style: TextStyle(
                            color: AppColors.darkPetrol,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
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
                                  const SnackBar(
                                    content: Text('Link da loja copiado!'),
                                  ),
                                );
                              },
                            ),
                            if (widget.isOwnerMode)
                              IconButton(
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  size: 20,
                                ),
                                color: AppColors.primaryGreen,
                                tooltip: 'Editar perfil da loja',
                                onPressed: widget.onEditProfile ??
                                    () => ScaffoldMessenger.of(context)
                                        .showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Acesse "Gerenciar loja e produtos" para editar.',
                                        ),
                                      ),
                                    ),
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
                                clipBehavior: Clip.antiAlias,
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
                                child: store.logoUrl.isEmpty
                                    ? _StoreInitialsMark(initials: initials)
                                    : Image.network(
                                        store.logoUrl,
                                        width: 52,
                                        height: 52,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) =>
                                            _StoreInitialsMark(
                                              initials: initials,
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
                                        Icon(
                                          store.ownerUid.isEmpty
                                              ? Icons.verified_rounded
                                              : Icons.storefront_rounded,
                                          size: 14,
                                          color: AppColors.primaryGreen,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          store.ownerUid.isEmpty
                                              ? 'Verificada'
                                              : 'Loja local',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primaryGreen,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const Text(
                                          '•',
                                          style: TextStyle(
                                            color: Color(0xFFCBD5E1),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          store.hasDistance
                                              ? '${store.distanceInKm.toStringAsFixed(1)} km'
                                              : '${store.neighborhood} · ${store.city}',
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

                        // Ações rápidas: Localização + Seguir / Editar
                        Row(
                          children: [
                            if (!widget.isOwnerMode) ...[
                              InkWell(
                                onTap: () =>
                                    setState(() => _selectedTabIndex = 2),
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: Color.lerp(
                                      _primaryColor,
                                      Colors.white,
                                      0.9,
                                    ),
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
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _isFollowing
                                        ? AppColors.softMint
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: _isFollowing
                                          ? AppColors.primaryGreen
                                          : const Color(0xFFE2E8F0),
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
                                      color: _isFollowing
                                          ? AppColors.darkTeal
                                          : AppColors.primaryGreen,
                                    ),
                                  ),
                                ),
                              ),
                            ] else
                              InkWell(
                                onTap: widget.onEditProfile ??
                                    () => ScaffoldMessenger.of(context)
                                        .showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Use "Gerenciar loja" para editar.',
                                        ),
                                      ),
                                    ),
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.softMint,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: AppColors.primaryGreen,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x0A073B3A),
                                        blurRadius: 8,
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: const Text(
                                    'Editar vitrine',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.darkTeal,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (store.description.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          store.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),

                  // Abas com Divisores Sutis (Vitrine, Produtos, Sobre a Loja)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _tabButton(label: 'Vitrine', tabIndex: 0),
                        Container(
                          width: 1,
                          height: 16,
                          color: const Color(0xFFE2E8F0),
                          margin: const EdgeInsets.only(bottom: 12),
                        ),
                        _tabButton(label: 'Produtos', tabIndex: 1),
                        Container(
                          width: 1,
                          height: 16,
                          color: const Color(0xFFE2E8F0),
                          margin: const EdgeInsets.only(bottom: 12),
                        ),
                        _tabButton(label: 'Sobre a Loja', tabIndex: 2),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // CONTEÚDO DINÂMICO DAS ABAS
            Expanded(child: _buildStoreTabs()),
          ],
        ),
      ),
    );
  }

  Widget _buildStoreTabs() {
    final stream = _storeProductsStream;
    if (stream == null) {
      return _storeTabs(widget.store.products);
    }

    return StreamBuilder<List<Product>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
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
                      () => _storeProductsStream = _repository
                          ?.watchPublishedProductsForOwner(
                            widget.store.ownerUid,
                          ),
                    ),
                    child: const Text('Tentar novamente'),
                  ),
                ],
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return _storeTabs(snapshot.data!);
      },
    );
  }

  Widget _storeTabs(List<Product> products) => IndexedStack(
    index: _selectedTabIndex,
    children: [
      _buildVitrineView(products),
      _buildProdutosView(products),
      _buildSobreView(),
    ],
  );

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
                  color: isSelected ? _primaryColor : AppColors.textMuted,
                ),
              ),
            ),
            Container(
              height: 3,
              width: 50,
              decoration: BoxDecoration(
                color: isSelected ? _primaryColor : Colors.transparent,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= ABA 1: PRODUTOS =================
  Widget _buildProdutosView(List<Product> products) {
    // Obter todas as categorias existentes
    final categories = <String>{'Todos'};
    for (final p in products) {
      if (p.category.trim().isNotEmpty) {
        categories.add(p.category.trim());
      }
    }

    // Filtrar por categoria
    var displayedProducts = _selectedCategory == 'Todos'
        ? products
        : products.where((p) => p.category.trim() == _selectedCategory).toList();

    // Ordenar produtos
    if (_sortIndex == 1) {
      // Menor preço
      displayedProducts = [...displayedProducts]..sort((a, b) {
        final priceA = double.tryParse(
              a.price.replaceAll(RegExp(r'[^0-9,]'), '').replaceAll(',', '.'),
            ) ??
            0;
        final priceB = double.tryParse(
              b.price.replaceAll(RegExp(r'[^0-9,]'), '').replaceAll(',', '.'),
            ) ??
            0;
        return priceA.compareTo(priceB);
      });
    }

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
                  description:
                      'Ofertas com até 35% de desconto para retirar hoje.',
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
                  description:
                      'Cabos, powerbanks e carregadores pelo menor preço do bairro.',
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

          // Título da Seção
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
            child: Text(
              'Produtos de ${widget.store.name}',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
          ),

          // Seletor Horizontal de Categorias
          if (categories.length > 1) ...[
            const SizedBox(height: 6),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final cat = categories.elementAt(index);
                  final isSelected = _selectedCategory == cat;
                  final count = cat == 'Todos'
                      ? products.length
                      : products.where((p) => p.category.trim() == cat).length;
                  return InkWell(
                    onTap: () => setState(() => _selectedCategory = cat),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? _primaryColor
                            : Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: isSelected
                              ? _primaryColor
                              : const Color(0xFFE2E8F0),
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: _primaryColor.withValues(alpha: 0.25),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$cat ($count)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: isSelected
                              ? _primaryTextColor
                              : AppColors.textDark,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],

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
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          _currentSortLabel,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.primaryGreen,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: AppColors.darkTeal,
                  ),
                  onPressed: _cycleSort,
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
          ),

          // Grid de Produtos em 2 Colunas
          if (displayedProducts.isEmpty)
            Padding(
              padding: const EdgeInsets.all(28),
              child: Center(
                child: Column(
                  children: [
                    const Icon(
                      Icons.search_off_rounded,
                      size: 40,
                      color: Color(0xFF94A3B8),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Nenhum produto nesta categoria.',
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () =>
                          setState(() => _selectedCategory = 'Todos'),
                      child: const Text('Ver todas as categorias'),
                    ),
                  ],
                ),
              ),
            )
          else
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
                itemCount: displayedProducts.length,
                itemBuilder: (context, index) {
                  final product = displayedProducts[index];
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
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(22),
                  ),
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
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
                        color: Color.lerp(_primaryColor, Colors.white, 0.9)!,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: product.imageUrl.isEmpty
                          ? Center(
                              child: Icon(
                                Icons.devices_rounded,
                                color: _secondaryTextColor,
                                size: 38,
                              ),
                            )
                          : Image.network(
                              product.imageUrl,
                              width: double.infinity,
                              height: 94,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Center(
                                child: Icon(
                                  Icons.devices_rounded,
                                  color: _secondaryTextColor,
                                  size: 38,
                                ),
                              ),
                            ),
                    ),
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: _primaryColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          product.discount > 0
                              ? '-${product.discount}%'
                              : 'Menor preço',
                          style: TextStyle(
                            color: _primaryTextColor,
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
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: _primaryColor,
                  ),
                ),
                const SizedBox(height: 3),

                // Estrelas + Avaliações
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '★★★★★',
                      style: TextStyle(
                        color: _primaryColor,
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
  Widget _buildVitrineView(List<Product> products) {
    final categorySet = products.map((product) => product.category).toSet();
    final categories = widget.store.categoryOrder
        .where(categorySet.remove)
        .toList();
    final remainingCategories = categorySet.toList()..sort();
    categories.addAll(remainingCategories);
    final bannerTitle = widget.store.bannerTitle.trim().isEmpty
        ? 'Top 1 em ${categories.isNotEmpty ? categories.first : 'Produtos'}\ncom Menor Preço'
        : widget.store.bannerTitle.trim();
    final bannerDescription = widget.store.bannerDescription.trim().isEmpty
        ? 'Mais de 70% dos produtos de ${widget.store.name} estão abaixo da média de preços da região.'
        : widget.store.bannerDescription.trim();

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
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_secondaryColor, _primaryColor],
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
                Text(
                  'DESTAQUE DO BAIRRO',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    color: Color.lerp(_bannerTextColor, _primaryColor, 0.28)!,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  bannerTitle,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: _bannerTextColor,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  bannerDescription,
                  style: TextStyle(
                    fontSize: 12,
                    color: _bannerTextColor.withValues(alpha: 0.82),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Destaques da Vitrine selecionados pelo Lojista
          if (widget.store.featuredProductIds.isNotEmpty) ...[
            Builder(
              builder: (context) {
                final featuredProducts = products
                    .where((p) => widget.store.featuredProductIds.contains(p.id))
                    .toList();
                if (featuredProducts.isEmpty) return const SizedBox.shrink();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.stars_rounded,
                            color: Color(0xFFF59E0B),
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          const Expanded(
                            child: Text(
                              'Destaques da Vitrine',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${featuredProducts.length} em destaque',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFD97706),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 236,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: featuredProducts.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          return SizedBox(
                            width: 165,
                            child: _buildStoreProductCard(
                              featuredProducts[index],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                );
              },
            ),
          ],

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
                    Text(
                      'Categorias da loja',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _secondaryTextColor,
                      ),
                    ),
                    Text(
                      '${products.length} itens',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _primaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories.map((cat) {
                    final count = products
                        .where((p) => p.category == cat)
                        .length;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Color.lerp(_primaryColor, Colors.white, 0.88)!,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$cat ($count)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _secondaryTextColor,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Produtos de ${widget.store.name}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _selectedTabIndex = 1),
                  child: const Text('Ver todos'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (products.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Nenhum produto cadastrado nesta loja ainda.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else
            GridView.builder(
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
                return _buildStoreProductCard(products[index]);
              },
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // História da Loja (Área Institucional)
          if (store.storeStory.trim().isNotEmpty ||
              store.description.trim().isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              margin: const EdgeInsets.only(bottom: 14),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Color.lerp(_primaryColor, Colors.white, 0.88)!,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.auto_stories_rounded,
                          color: _primaryColor,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Nossa História',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: _secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    store.storeStory.trim().isNotEmpty
                        ? store.storeStory.trim()
                        : store.description.trim(),
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: Color(0xFF334155),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Responsáveis & Direção da Loja (Até 2 pessoas)
          if (store.directorName1.trim().isNotEmpty ||
              store.directorName2.trim().isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              margin: const EdgeInsets.only(bottom: 14),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2FE),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.people_alt_rounded,
                          color: Color(0xFF0284C7),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Responsáveis pela Loja',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      if (store.directorName1.trim().isNotEmpty)
                        Expanded(
                          child: _buildDirectorCard(
                            name: store.directorName1.trim(),
                            role: store.directorRole1.trim(),
                            photoUrl: store.directorPhotoUrl1.trim(),
                          ),
                        ),
                      if (store.directorName1.trim().isNotEmpty &&
                          store.directorName2.trim().isNotEmpty)
                        const SizedBox(width: 12),
                      if (store.directorName2.trim().isNotEmpty)
                        Expanded(
                          child: _buildDirectorCard(
                            name: store.directorName2.trim(),
                            role: store.directorRole2.trim(),
                            photoUrl: store.directorPhotoUrl2.trim(),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ] else if (widget.isOwnerMode) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.badge_outlined,
                    color: AppColors.primaryGreen,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Apresente sua equipe e diretores',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        Text(
                          'Mostre os rostos por trás da loja para gerar confiança.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: widget.onEditProfile,
                    child: const Text('Adicionar'),
                  ),
                ],
              ),
            ),
          ],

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
                        child: Container(
                          height: 4,
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        bottom: 0,
                        left: 80,
                        child: Container(
                          width: 4,
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        bottom: 0,
                        right: 90,
                        child: Container(
                          width: 6,
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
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
                            child: const Icon(
                              Icons.location_on_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.darkTeal,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              store.hasDistance
                                  ? 'A ${store.distanceInKm.toStringAsFixed(1)} km de você'
                                  : '${store.neighborhood} · ${store.city}',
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
                            store.address.isNotEmpty
                                ? store.address
                                : '${store.neighborhood}, ${store.city}',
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
                          SnackBar(
                            content: Text(
                              'Traçando melhor rota para ${store.name}...',
                            ),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      child: const Text(
                        'Traçar rota',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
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
                if (store.phone.isNotEmpty) ...[
                  const Divider(color: Color(0xFFF1F5F9), height: 22),
                  _infoRow(
                    label: 'Telefone',
                    value: store.phone,
                    valueColor: AppColors.darkTeal,
                  ),
                ],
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

  Widget _infoRow({
    required String label,
    required String value,
    required Color valueColor,
  }) {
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

  Widget _buildDirectorCard({
    required String name,
    required String role,
    required String photoUrl,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Color.lerp(_primaryColor, Colors.white, 0.85),
            backgroundImage:
                photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
            child: photoUrl.isEmpty
                ? Icon(
                    Icons.person_rounded,
                    color: _primaryColor,
                    size: 30,
                  )
                : null,
          ),
          const SizedBox(height: 8),
          Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          if (role.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              role,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StoreInitialsMark extends StatelessWidget {
  const _StoreInitialsMark({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) => RichText(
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
  );
}
