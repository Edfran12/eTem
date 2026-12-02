import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/adaptive_logo_box.dart';
import '../../../../core/widgets/step_wizard_sheet.dart';
import '../../../campaigns/presentation/pages/merchant_seasons_page.dart';
import '../../../chat/presentation/pages/conversations_list_page.dart';
import '../../../product_search/data/services/cep_location_service.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../data/repositories/store_repository.dart';
import '../../domain/entities/store_account_profile.dart';
import '../widgets/product_publish_wizard_sheet.dart';
import '../widgets/store_profile_wizard_sheet.dart';

class StoreManagementPage extends StatefulWidget {
  const StoreManagementPage({
    required this.ownerUid,
    required this.accountName,
    super.key,
    this.repository,
    this.openPublishOnStart = false,
  });

  final String ownerUid;
  final String accountName;
  final StoreManagementRepository? repository;
  final bool openPublishOnStart;

  @override
  State<StoreManagementPage> createState() => _StoreManagementPageState();
}

class _StoreManagementPageState extends State<StoreManagementPage> {
  late final StoreManagementRepository _repository;
  late Stream<List<Product>> _productsStream;
  late Future<StoreAccountProfile?> _profileFuture;
  int _nextProductSortOrder = 0;
  bool _didAutoOpenPublish = false;
  String? _selectedCategoryFilter;
  String? _expandedCategory;
  bool _hasInteractedWithCategoryAccordion = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? StoreRepository();
    _productsStream = _repository.watchProductsForOwner(widget.ownerUid);
    _profileFuture = _repository.getProfile(widget.ownerUid);
  }

  StoreAccountProfile _defaultProfile() => StoreAccountProfile(
    name: widget.accountName.trim().isEmpty
        ? 'Minha loja'
        : widget.accountName.trim(),
  );

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editProfile(StoreAccountProfile profile) async {
    final updatedProfile = await StoreProfileWizardSheet.show(
      context,
      ownerUid: widget.ownerUid,
      initialProfile: profile,
    );

    if (updatedProfile == null) return;
    var profileToSave = updatedProfile;
    if (profileToSave.latitude == null || profileToSave.longitude == null) {
      final syncCoords = CepLocationService.resolveCoordinatesSync(
        postalCode: profileToSave.postalCode,
        neighborhood: profileToSave.neighborhood,
        city: profileToSave.city,
        address: profileToSave.address,
      );
      if (syncCoords != null) {
        profileToSave = profileToSave.copyWith(
          latitude: syncCoords.latitude,
          longitude: syncCoords.longitude,
        );
      } else if (profileToSave.postalCode.trim().isNotEmpty) {
        final cepResult = await CepLocationService.lookupCep(
          profileToSave.postalCode,
        );
        if (cepResult != null) {
          profileToSave = profileToSave.copyWith(
            postalCode: cepResult.cep,
            latitude: cepResult.coordinates.latitude,
            longitude: cepResult.coordinates.longitude,
          );
        }
      } else if (profileToSave.city.trim().isNotEmpty) {
        final geocoded = await CepLocationService.geocodeAddress(
          street: profileToSave.address,
          neighborhood: profileToSave.neighborhood,
          city: profileToSave.city,
        );
        if (geocoded != null) {
          profileToSave = profileToSave.copyWith(
            latitude: geocoded.latitude,
            longitude: geocoded.longitude,
          );
        }
      }
    }
    try {
      await _repository.saveProfile(
        ownerUid: widget.ownerUid,
        profile: profileToSave,
      );
      if (!mounted) return;
      setState(() {
        _profileFuture = Future.value(profileToSave);
      });
      _showMessage('Perfil da loja atualizado.');
    } on Object catch (error) {
      if (mounted) _showMessage('Não foi possível salvar o perfil: $error');
    }
  }

  Future<void> _editProduct(
    StoreAccountProfile profile, {
    Product? product,
    String? initialCategory,
    int sortOrder = 0,
  }) async {
    if (profile.name.trim().isEmpty ||
        profile.neighborhood.trim().isEmpty ||
        profile.city.trim().isEmpty) {
      _showMessage(
        'Complete nome, bairro e cidade no perfil da loja primeiro.',
      );
      await _editProfile(profile);
      return;
    }

    final wasFeatured =
        product != null && profile.featuredProductIds.contains(product.id);
    final result = await ProductPublishWizardSheet.show(
      context,
      ownerUid: widget.ownerUid,
      profile: profile,
      initialProduct: product,
      initialCategory: initialCategory,
      initialFeatured: wasFeatured,
      sortOrder: sortOrder,
    );

    if (result == null) return;
    final updatedProduct = result.product;
    try {
      final existingProductId = product?.id;
      await _repository.saveProduct(
        updatedProduct,
        productId: existingProductId == null || existingProductId.isEmpty
            ? null
            : existingProductId,
      );
      if (existingProductId != null &&
          existingProductId.isNotEmpty &&
          result.featured != wasFeatured) {
        final nextFeatured = [...profile.featuredProductIds];
        if (result.featured) {
          if (!nextFeatured.contains(existingProductId)) {
            nextFeatured.add(existingProductId);
          }
        } else {
          nextFeatured.remove(existingProductId);
        }
        final updatedProfile = profile.copyWith(
          featuredProductIds: nextFeatured,
        );
        await _repository.saveProfile(
          ownerUid: widget.ownerUid,
          profile: updatedProfile,
        );
        if (mounted) {
          setState(() {
            _profileFuture = Future.value(updatedProfile);
          });
        }
      }
      if (mounted) {
        _showMessage(
          product == null
              ? 'Produto publicado na loja.'
              : 'Alterações do produto salvas.',
        );
      }
    } on Object catch (error) {
      if (mounted) _showMessage('Não foi possível salvar o produto: $error');
    }
  }

  Future<void> _deleteProduct(Product product) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir produto?'),
        content: Text('“${product.name}” deixará de aparecer na loja.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (shouldDelete != true) return;

    try {
      await _repository.deleteProduct(product.id);
      if (mounted) _showMessage('Produto excluído.');
    } on Object catch (error) {
      if (mounted) _showMessage('Não foi possível excluir o produto: $error');
    }
  }

  Future<void> _toggleProductFeatured(
    StoreAccountProfile profile,
    String productId,
  ) async {
    final currentList = [...profile.featuredProductIds];
    final isFeatured = currentList.contains(productId);
    if (isFeatured) {
      currentList.remove(productId);
    } else {
      currentList.add(productId);
    }
    final updated = profile.copyWith(featuredProductIds: currentList);
    try {
      await _repository.saveProfile(
        ownerUid: widget.ownerUid,
        profile: updated,
      );
      if (mounted) {
        setState(() {
          _profileFuture = Future.value(updated);
        });
        _showMessage(
          isFeatured
              ? 'Produto removido dos destaques da vitrine.'
              : 'Produto colocado em destaque na vitrine!',
        );
      }
    } on Object catch (error) {
      if (mounted) {
        _showMessage('Não foi possível atualizar o destaque: $error');
      }
    }
  }

  Future<void> _toggleProductVisibility(Product product) async {
    final published = !product.published;
    try {
      await _repository.setProductPublished(product.id, published);
      if (mounted) {
        _showMessage(
          published ? 'Produto publicado na vitrine.' : 'Produto ocultado.',
        );
      }
    } on Object catch (error) {
      if (mounted) _showMessage('Não foi possível atualizar o produto: $error');
    }
  }

  List<({String category, List<Product> items})> _groupProductsByCategory(
    StoreAccountProfile profile,
    List<Product> products,
  ) {
    final grouped = <String, List<Product>>{};
    for (final product in products) {
      final key = product.category.trim().isEmpty
          ? 'Sem categoria'
          : product.category.trim();
      grouped.putIfAbsent(key, () => <Product>[]).add(product);
    }

    final remainingKeys = grouped.keys.toSet();
    final orderedKeys = <String>[
      for (final configured in profile.categoryOrder)
        if (remainingKeys.remove(configured)) configured,
      ...(remainingKeys.toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()))),
    ];

    return [
      for (final key in orderedKeys) (category: key, items: grouped[key]!),
    ];
  }

  Future<void> _saveCategoryProductOrder(
    List<({String category, List<Product> items})> groups,
    String category,
    int oldIndex,
    int newIndex,
  ) async {
    if (oldIndex == newIndex) return;
    final flattened = <Product>[];
    for (final group in groups) {
      if (group.category == category) {
        final reordered = [...group.items];
        final moved = reordered.removeAt(oldIndex);
        reordered.insert(newIndex, moved);
        flattened.addAll(reordered);
      } else {
        flattened.addAll(group.items);
      }
    }
    try {
      await _repository.saveProductOrder(flattened);
      if (mounted) _showMessage('Ordem dos produtos atualizada.');
    } on Object catch (error) {
      if (mounted) {
        _showMessage('Não foi possível organizar os produtos: $error');
      }
    }
  }

  Future<void> _organizeCategories(
    StoreAccountProfile profile,
    List<Product> products,
  ) async {
    final categories = products.map((product) => product.category).toSet();
    final orderedCategories = profile.categoryOrder
        .where(categories.remove)
        .toList();
    final remainingCategories = categories.toList()..sort();
    final initialOrder = [...orderedCategories, ...remainingCategories];
    final updatedOrder = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Organizar categorias'),
          content: SizedBox(
            width: 360,
            height: initialOrder.length * 56.0 < 340
                ? initialOrder.length * 56.0
                : 340,
            child: ReorderableListView(
              children: [
                for (final category in initialOrder)
                  ListTile(
                    key: ValueKey(category),
                    title: Text(category),
                    trailing: const Icon(Icons.drag_handle_rounded),
                  ),
              ],
              onReorderItem: (oldIndex, newIndex) {
                setDialogState(() {
                  final category = initialOrder.removeAt(oldIndex);
                  initialOrder.insert(newIndex, category);
                });
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, List<String>.from(initialOrder)),
              child: const Text('Salvar ordem'),
            ),
          ],
        ),
      ),
    );
    if (updatedOrder == null) return;

    final updatedProfile = profile.copyWith(categoryOrder: updatedOrder);
    try {
      await _repository.saveProfile(
        ownerUid: widget.ownerUid,
        profile: updatedProfile,
      );
      if (!mounted) return;
      setState(() {
        _profileFuture = Future.value(updatedProfile);
      });
      _showMessage('Ordem das categorias atualizada.');
    } on Object catch (error) {
      if (mounted) {
        _showMessage('Não foi possível organizar categorias: $error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    return Scaffold(
      backgroundColor: tokens.sheetBg,
      appBar: AppBar(
        title: Text(
          'Personalizar minha loja',
          style: TextStyle(color: tokens.title, fontWeight: FontWeight.w800),
        ),
        backgroundColor: tokens.headerBg,
        foregroundColor: tokens.title,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: 'Participar de Temporadas',
            icon: Icon(
              Icons.calendar_month_outlined,
              color: tokens.brandGreen,
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => MerchantSeasonsPage(
                    ownerUid: widget.ownerUid,
                    storeName: widget.accountName,
                    storeRepository: _repository,
                  ),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Mensagens dos Clientes',
            icon: Icon(
              Icons.chat_bubble_outline_rounded,
              color: tokens.title,
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ConversationsListPage(
                    currentUid: widget.ownerUid,
                    currentUserName: widget.accountName,
                    currentUserRole: 'advertiser',
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<StoreAccountProfile?>(
        future: _profileFuture,
        builder: (context, profileSnapshot) {
          if (profileSnapshot.hasError) {
            return _LoadError(
              message: profileSnapshot.error.toString(),
              onRetry: () => setState(
                () => _profileFuture = _repository.getProfile(widget.ownerUid),
              ),
            );
          }
          if (profileSnapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          final profile = profileSnapshot.data ?? _defaultProfile();
          if (widget.openPublishOnStart && !_didAutoOpenPublish) {
            _didAutoOpenPublish = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _editProduct(profile, sortOrder: _nextProductSortOrder);
              }
            });
          }
          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              _StoreProfileCard(
                profile: profile,
                onEdit: () => _editProfile(profile),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Produtos da loja',
                      style: TextStyle(
                        color: tokens.title,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () =>
                        _editProduct(profile, sortOrder: _nextProductSortOrder),
                    icon: const Icon(Icons.publish_rounded),
                    label: const Text('Publicar produto'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              StreamBuilder<List<Product>>(
                stream: _productsStream,
                builder: (context, productsSnapshot) {
                  if (productsSnapshot.hasError) {
                    return _LoadError(
                      message: productsSnapshot.error.toString(),
                      onRetry: () => setState(() {
                        _productsStream = _repository.watchProductsForOwner(
                          widget.ownerUid,
                        );
                      }),
                    );
                  }
                  if (!productsSnapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(28),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final products = productsSnapshot.data!;
                  _nextProductSortOrder = products.length;
                  if (products.isEmpty) {
                    return const _EmptyProducts();
                  }

                  final groups = _groupProductsByCategory(profile, products);
                  final availableCategoryNames = groups
                      .map((g) => g.category)
                      .toSet();
                  final activeFilter =
                      _selectedCategoryFilter != null &&
                          availableCategoryNames.contains(
                            _selectedCategoryFilter,
                          )
                      ? _selectedCategoryFilter
                      : null;
                  final visibleGroups = activeFilter == null
                      ? groups
                      : groups
                            .where((g) => g.category == activeFilter)
                            .toList();
                  final effectiveExpanded = activeFilter ??
                      (_hasInteractedWithCategoryAccordion
                          ? _expandedCategory
                          : (groups.isNotEmpty ? groups.first.category : null));

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${products.length} ${products.length == 1 ? 'produto' : 'produtos'} · '
                              '${groups.length} ${groups.length == 1 ? 'categoria' : 'categorias'}',
                              style: TextStyle(
                                color: tokens.muted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () =>
                                _organizeCategories(profile, products),
                            icon: const Icon(Icons.category_outlined, size: 18),
                            label: const Text('Organizar categorias'),
                          ),
                        ],
                      ),
                      if (groups.length > 1) ...[
                        const SizedBox(height: 4),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  label: Text('Todas (${products.length})'),
                                  selected: activeFilter == null,
                                  selectedColor: tokens.chipSelectedBg,
                                  backgroundColor: tokens.cardBg,
                                  side: BorderSide(
                                    color: activeFilter == null
                                        ? tokens.brandGreen
                                        : tokens.border,
                                  ),
                                  labelStyle: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: activeFilter == null
                                        ? tokens.brandGreen
                                        : tokens.body,
                                  ),
                                  onSelected: (_) {
                                    setState(() {
                                      _selectedCategoryFilter = null;
                                    });
                                  },
                                ),
                              ),
                              for (final group in groups)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    visualDensity: VisualDensity.compact,
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    label: Text(
                                      '${group.category} (${group.items.length})',
                                    ),
                                    selected: activeFilter == group.category,
                                    selectedColor: tokens.chipSelectedBg,
                                    backgroundColor: tokens.cardBg,
                                    side: BorderSide(
                                      color: activeFilter == group.category
                                          ? tokens.brandGreen
                                          : tokens.border,
                                    ),
                                    labelStyle: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: activeFilter == group.category
                                          ? tokens.brandGreen
                                          : tokens.body,
                                    ),
                                    onSelected: (_) {
                                      setState(() {
                                        _selectedCategoryFilter =
                                            activeFilter == group.category
                                                ? null
                                                : group.category;
                                        _expandedCategory = group.category;
                                        _hasInteractedWithCategoryAccordion =
                                            true;
                                      });
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      for (final group in visibleGroups)
                        _CategoryProductsGroup(
                          key: ValueKey('cat-group-${group.category}'),
                          category: group.category,
                          items: group.items,
                          isExpanded: effectiveExpanded == group.category,
                          onToggle: () {
                            setState(() {
                              _hasInteractedWithCategoryAccordion = true;
                              _expandedCategory =
                                  effectiveExpanded == group.category
                                      ? null
                                      : group.category;
                            });
                          },
                          onAddProductInCategory: () => _editProduct(
                            profile,
                            initialCategory: group.category == 'Sem categoria'
                                ? null
                                : group.category,
                            sortOrder: _nextProductSortOrder,
                          ),
                          featuredProductIds: profile.featuredProductIds,
                          onReorder: (oldIndex, newIndex) =>
                              _saveCategoryProductOrder(
                                groups,
                                group.category,
                                oldIndex,
                                newIndex,
                              ),
                          onToggleFeatured: (productId) =>
                              _toggleProductFeatured(profile, productId),
                          onEdit: (item) =>
                              _editProduct(profile, product: item),
                          onDelete: _deleteProduct,
                          onToggleVisibility: _toggleProductVisibility,
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}

class _StoreProfileCard extends StatelessWidget {
  const _StoreProfileCard({required this.profile, required this.onEdit});

  final StoreAccountProfile profile;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final completedSteps = [
      profile.name.trim().isNotEmpty,
      profile.neighborhood.trim().isNotEmpty && profile.city.trim().isNotEmpty,
      profile.logoUrl.trim().isNotEmpty || profile.coverPhotoUrl.trim().isNotEmpty,
      profile.storeStory.trim().isNotEmpty ||
          profile.directorName1.trim().isNotEmpty,
      profile.bannerTitle.trim().isNotEmpty ||
          profile.promoCardPhotoUrl1.trim().isNotEmpty,
    ].where((done) => done).length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _StoreLogo(url: profile.logoUrl, size: 54),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name,
                      style: TextStyle(
                        color: tokens.title,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      [
                        profile.neighborhood,
                        profile.city,
                      ].where((part) => part.isNotEmpty).join(' · '),
                      style: TextStyle(color: tokens.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onEdit,
                tooltip: 'Editar perfil da loja',
                icon: Icon(Icons.edit_outlined, color: tokens.title),
              ),
            ],
          ),
          if (profile.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              profile.description,
              style: TextStyle(color: tokens.body, height: 1.4),
            ),
          ],
          if (profile.phone.isNotEmpty || profile.address.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              [
                profile.phone,
                profile.address,
              ].where((part) => part.isNotEmpty).join(' · '),
              style: TextStyle(color: tokens.muted, fontSize: 12),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: tokens.subtleBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tokens.border),
            ),
            child: Row(
              children: [
                Icon(Icons.auto_fix_high_rounded, size: 18, color: tokens.brandGreen),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$completedSteps de 5 etapas configuradas',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: tokens.title,
                    ),
                  ),
                ),
                FilledButton.tonal(
                  onPressed: onEdit,
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.softGreenBg,
                    foregroundColor: tokens.brandGreen,
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Personalizar',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryProductsGroup extends StatelessWidget {
  const _CategoryProductsGroup({
    super.key,
    required this.category,
    required this.items,
    required this.isExpanded,
    required this.onToggle,
    required this.onAddProductInCategory,
    required this.featuredProductIds,
    required this.onReorder,
    required this.onToggleFeatured,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleVisibility,
  });

  final String category;
  final List<Product> items;
  final bool isExpanded;
  final VoidCallback onToggle;
  final VoidCallback onAddProductInCategory;
  final List<String> featuredProductIds;
  final void Function(int oldIndex, int newIndex) onReorder;
  final ValueChanged<String> onToggleFeatured;
  final ValueChanged<Product> onEdit;
  final ValueChanged<Product> onDelete;
  final ValueChanged<Product> onToggleVisibility;

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final publishedCount = items.where((p) => p.published).length;
    final hiddenCount = items.length - publishedCount;
    final subtitleText = hiddenCount > 0
        ? '${items.length} ${items.length == 1 ? 'produto' : 'produtos'} · $hiddenCount ${hiddenCount == 1 ? 'oculto' : 'ocultos'}'
        : '${items.length} ${items.length == 1 ? 'produto' : 'produtos'}';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: tokens.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isExpanded
              ? tokens.brandGreen.withValues(alpha: 0.45)
              : tokens.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: isExpanded
                ? tokens.softGreenBg.withValues(alpha: tokens.isDark ? 0.45 : 0.6)
                : Colors.transparent,
            child: InkWell(
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: tokens.softGreenBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        isExpanded
                            ? Icons.folder_open_rounded
                            : Icons.folder_outlined,
                        size: 18,
                        color: tokens.brandGreen,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: tokens.title,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            subtitleText,
                            style: TextStyle(
                              color: tokens.muted,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Publicar em $category',
                      onPressed: onAddProductInCategory,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.add_circle_outline_rounded,
                        size: 20,
                        color: tokens.brandGreen,
                      ),
                    ),
                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: tokens.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isExpanded) ...[
            Divider(height: 1, color: tokens.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 2),
              child: ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: items.length,
                onReorderItem: onReorder,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return _ProductManagementTile(
                    key: ValueKey(item.id),
                    index: index,
                    product: item,
                    isFeatured: featuredProductIds.contains(item.id),
                    onToggleFeatured: () => onToggleFeatured(item.id),
                    onEdit: () => onEdit(item),
                    onDelete: () => onDelete(item),
                    onToggleVisibility: () => onToggleVisibility(item),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProductManagementTile extends StatelessWidget {
  const _ProductManagementTile({
    super.key,
    required this.index,
    required this.product,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleVisibility,
    this.isFeatured = false,
    this.onToggleFeatured,
  });

  final int index;
  final Product product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleVisibility;
  final bool isFeatured;
  final VoidCallback? onToggleFeatured;

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: tokens.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isFeatured ? const Color(0xFFFBBF24) : tokens.border,
          width: isFeatured ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: index,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Icon(Icons.drag_handle_rounded, color: tokens.muted),
            ),
          ),
          _ProductImage(url: product.imageUrl, size: 58),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: tokens.title,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (isFeatured)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        margin: const EdgeInsets.only(left: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          '★ Vitrine',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFD97706),
                          ),
                        ),
                      ),
                  ],
                ),
                Text(
                  '${product.category} · ${product.price}',
                  style: TextStyle(
                    color: tokens.brandGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  product.published
                      ? 'Visível na vitrine'
                      : 'Oculto da vitrine',
                  style: TextStyle(
                    color: product.published ? tokens.brandGreen : tokens.muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          if (onToggleFeatured != null)
            IconButton(
              onPressed: onToggleFeatured,
              tooltip: isFeatured
                  ? 'Remover destaque da vitrine'
                  : 'Destacar na vitrine',
              color: isFeatured
                  ? const Color(0xFFF59E0B)
                  : const Color(0xFFCBD5E1),
              icon: Icon(
                isFeatured ? Icons.star_rounded : Icons.star_outline_rounded,
              ),
            ),
          IconButton(
            onPressed: onToggleVisibility,
            tooltip: product.published ? 'Ocultar produto' : 'Publicar produto',
            color: product.published ? tokens.brandGreen : tokens.muted,
            icon: Icon(
              product.published
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Ações do produto',
            onSelected: (action) {
              if (action == 'edit') {
                onEdit();
              }
              if (action == 'delete') {
                onDelete();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'edit',
                child: ListTile(
                  leading: Icon(Icons.edit_outlined),
                  title: Text('Editar'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(Icons.delete_outline_rounded),
                  title: Text('Excluir'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StoreLogo extends StatelessWidget {
  const _StoreLogo({required this.url, required this.size});

  final String url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    return AdaptiveLogoBox(
      imageUrl: url,
      size: size,
      borderRadius: 12,
      borderColor: tokens.border,
      fallbackIcon: Icons.storefront_rounded,
      fallbackIconColor: tokens.brandGreen,
      fallbackBackgroundColor: tokens.softGreenBg,
    );
  }
}

class _ProductImage extends StatelessWidget {
  const _ProductImage({required this.url, required this.size});

  final String url;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: SizedBox(
      width: size,
      height: size,
      child: url.isEmpty
          ? const ColoredBox(
              color: Color(0xFFEAF7F1),
              child: Icon(
                Icons.inventory_2_outlined,
                color: AppColors.primaryGreen,
              ),
            )
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: Color(0xFFEAF7F1),
                child: Icon(
                  Icons.inventory_2_outlined,
                  color: AppColors.primaryGreen,
                ),
              ),
            ),
    ),
  );
}

class _EmptyProducts extends StatelessWidget {
  const _EmptyProducts();

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: tokens.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        children: [
          Icon(
            Icons.inventory_2_outlined,
            color: tokens.brandGreen,
            size: 34,
          ),
          const SizedBox(height: 8),
          Text(
            'Você ainda não cadastrou produtos.',
            textAlign: TextAlign.center,
            style: TextStyle(color: tokens.title),
          ),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 36),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onRetry,
            child: const Text('Tentar novamente'),
          ),
        ],
      ),
    ),
  );
}
