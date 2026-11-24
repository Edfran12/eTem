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
import '../widgets/store_profile_wizard_sheet.dart';

class StoreManagementPage extends StatefulWidget {
  const StoreManagementPage({
    required this.ownerUid,
    required this.accountName,
    super.key,
    this.repository,
  });

  final String ownerUid;
  final String accountName;
  final StoreManagementRepository? repository;

  @override
  State<StoreManagementPage> createState() => _StoreManagementPageState();
}

class _StoreManagementPageState extends State<StoreManagementPage> {
  final _productFormKey = GlobalKey<FormState>();
  late final StoreManagementRepository _repository;
  late Stream<List<Product>> _productsStream;
  late Future<StoreAccountProfile?> _profileFuture;
  int _nextProductSortOrder = 0;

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
      setState(() => _profileFuture = Future.value(profileToSave));
      _showMessage('Perfil da loja atualizado.');
    } on Object catch (error) {
      if (mounted) _showMessage('Não foi possível salvar o perfil: $error');
    }
  }

  Future<void> _editProduct(
    StoreAccountProfile profile, {
    Product? product,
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

    final name = TextEditingController(text: product?.name ?? '');
    final category = TextEditingController(text: product?.category ?? '');
    final description = TextEditingController(text: product?.description ?? '');
    final price = TextEditingController(text: product?.price ?? '');
    final oldPrice = TextEditingController(text: product?.oldPrice ?? '');
    final imageUrl = TextEditingController(text: product?.imageUrl ?? '');

    final updatedProduct = await showDialog<Product>(
      context: context,
      builder: (dialogContext) => _DialogControllerOwner(
        controllers: [name, category, description, price, oldPrice, imageUrl],
        child: AlertDialog(
          title: Text(product == null ? 'Publicar produto' : 'Editar produto'),
          content: Form(
            key: _productFormKey,
            child: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                  _textField(name, 'Nome do produto', required: true),
                  _textField(category, 'Categoria', required: true),
                  _textField(description, 'Descrição', maxLines: 3),
                  _textField(
                    price,
                    'Preço atual (ex.: 49,90)',
                    required: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    isPrice: true,
                  ),
                  _textField(
                    oldPrice,
                    'Preço anterior (opcional)',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    isPrice: true,
                    additionalValidator: (value) {
                      if (value == null || value.trim().isEmpty) return null;
                      final previousPrice = _parsePrice(value);
                      final currentPrice = _parsePrice(price.text);
                      if (previousPrice != null &&
                          currentPrice != null &&
                          previousPrice <= currentPrice) {
                        return 'O preço anterior deve ser maior que o atual.';
                      }
                      return null;
                    },
                  ),
                  StoreWizardImageUploadField(
                    ownerUid: widget.ownerUid,
                    controller: imageUrl,
                    label: 'Foto do Produto',
                    folder: 'etem/produtos/${widget.ownerUid}',
                    assetType: 'produto',
                  ),
                ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (!_productFormKey.currentState!.validate()) return;
                final currentPrice = _parsePrice(price.text)!;
                final previousPrice = _parsePrice(oldPrice.text);
                final discount =
                    previousPrice != null && previousPrice > currentPrice
                    ? ((previousPrice - currentPrice) / previousPrice * 100)
                          .round()
                    : 0;
                Navigator.pop(
                  dialogContext,
                  Product(
                    id: product?.id ?? '',
                    ownerUid: widget.ownerUid,
                    name: name.text.trim(),
                    store: profile.name,
                    category: category.text.trim(),
                    neighborhood: profile.neighborhood,
                    distanceInKm: 0,
                    hasDistance: false,
                    oldPrice: previousPrice == null
                        ? ''
                        : _formatPrice(previousPrice),
                    price: _formatPrice(currentPrice),
                    discount: discount,
                    city: profile.city,
                    description: description.text.trim(),
                    imageUrl: imageUrl.text.trim(),
                    storePhone: profile.phone,
                    storeAddress: profile.address,
                    storePostalCode: profile.postalCode,
                    storeLatitude: profile.latitude,
                    storeLongitude: profile.longitude,
                    storeDescription: profile.description,
                    storeLogoUrl: profile.logoUrl,
                    storeCoverPhotoUrl: profile.coverPhotoUrl,
                    storeImageKind: profile.imageKind,
                    storePrimaryColorValue: profile.primaryColorValue,
                    storeSecondaryColorValue: profile.secondaryColorValue,
                    storeBannerTitle: profile.bannerTitle,
                    storeBannerDescription: profile.bannerDescription,
                    storeCategoryOrder: profile.categoryOrder,
                    storeDirectorName1: profile.directorName1,
                    storeDirectorRole1: profile.directorRole1,
                    storeDirectorPhotoUrl1: profile.directorPhotoUrl1,
                    storeDirectorName2: profile.directorName2,
                    storeDirectorRole2: profile.directorRole2,
                    storeDirectorPhotoUrl2: profile.directorPhotoUrl2,
                    storePromoCardTitle1: profile.promoCardTitle1,
                    storePromoCardDescription1: profile.promoCardDescription1,
                    storePromoCardBadge1: profile.promoCardBadge1,
                    storePromoCardPhotoUrl1: profile.promoCardPhotoUrl1,
                    storePromoCardTitle2: profile.promoCardTitle2,
                    storePromoCardDescription2: profile.promoCardDescription2,
                    storePromoCardBadge2: profile.promoCardBadge2,
                    storePromoCardPhotoUrl2: profile.promoCardPhotoUrl2,
                    storeRating: profile.rating,
                    storeReviewCount: profile.reviewCount,
                    published: product?.published ?? true,
                    sortOrder: product?.sortOrder ?? sortOrder,
                  ),
                );
              },
              child: Text(
                product == null ? 'Publicar produto' : 'Salvar alterações',
              ),
            ),
          ],
        ),
      ),
    );

    if (updatedProduct == null) return;
    try {
      final existingProductId = product?.id;
      await _repository.saveProduct(
        updatedProduct,
        productId: existingProductId == null || existingProductId.isEmpty
            ? null
            : existingProductId,
      );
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
        setState(() => _profileFuture = Future.value(updated));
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

  Future<void> _saveProductOrder(
    List<Product> products,
    int oldIndex,
    int newIndex,
  ) async {
    if (oldIndex == newIndex) return;

    final reordered = [...products];
    final product = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, product);
    try {
      await _repository.saveProductOrder(reordered);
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
      setState(() => _profileFuture = Future.value(updatedProfile));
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
                  return Column(
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () =>
                              _organizeCategories(profile, products),
                          icon: const Icon(Icons.category_outlined, size: 18),
                          label: const Text('Organizar categorias'),
                        ),
                      ),
                      ReorderableListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        buildDefaultDragHandles: false,
                        itemCount: products.length,
                        onReorderItem: (oldIndex, newIndex) =>
                            _saveProductOrder(products, oldIndex, newIndex),
                        itemBuilder: (context, index) {
                          final item = products[index];
                          return _ProductManagementTile(
                            key: ValueKey(item.id),
                            index: index,
                            product: item,
                            isFeatured: profile.featuredProductIds.contains(
                              item.id,
                            ),
                            onToggleFeatured: () =>
                                _toggleProductFeatured(profile, item.id),
                            onEdit: () => _editProduct(profile, product: item),
                            onDelete: () => _deleteProduct(item),
                            onToggleVisibility: () =>
                                _toggleProductVisibility(item),
                          );
                        },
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

  Widget _textField(
    TextEditingController controller,
    String label, {
    bool required = false,
    bool isUrl = false,
    bool isPrice = false,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? additionalValidator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        validator: (value) {
          final text = value?.trim() ?? '';
          if (required && text.isEmpty) return 'Campo obrigatório.';
          if (isUrl && text.isNotEmpty) {
            final uri = Uri.tryParse(text);
            if (uri == null ||
                !uri.hasScheme ||
                !{'http', 'https'}.contains(uri.scheme)) {
              return 'Informe uma URL http ou https válida.';
            }
          }
          if (isPrice && text.isNotEmpty && _parsePrice(text) == null) {
            return 'Informe um preço válido.';
          }
          if (additionalValidator != null) return additionalValidator(value);
          return null;
        },
      ),
    );
  }

  double? _parsePrice(String value) {
    final text = value.trim().replaceAll(RegExp(r'[^0-9,.]'), '');
    if (text.isEmpty) return null;
    final normalized = text.contains(',')
        ? text.replaceAll('.', '').replaceAll(',', '.')
        : text;
    final amount = double.tryParse(normalized);
    return amount != null && amount > 0 ? amount : null;
  }

  String _formatPrice(double amount) =>
      'R\$ ${amount.toStringAsFixed(2).replaceAll('.', ',')}';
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

class _DialogControllerOwner extends StatefulWidget {
  const _DialogControllerOwner({
    required this.controllers,
    required this.child,
  });

  final List<TextEditingController> controllers;
  final Widget child;

  @override
  State<_DialogControllerOwner> createState() => _DialogControllerOwnerState();
}

class _DialogControllerOwnerState extends State<_DialogControllerOwner> {
  @override
  void dispose() {
    for (final controller in widget.controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
