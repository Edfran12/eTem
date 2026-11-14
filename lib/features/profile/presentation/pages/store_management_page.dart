import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../data/repositories/store_repository.dart';
import '../../domain/entities/store_account_profile.dart';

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
  final _profileFormKey = GlobalKey<FormState>();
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
    final name = TextEditingController(text: profile.name);
    final description = TextEditingController(text: profile.description);
    final phone = TextEditingController(text: profile.phone);
    final address = TextEditingController(text: profile.address);
    final neighborhood = TextEditingController(text: profile.neighborhood);
    final city = TextEditingController(text: profile.city);
    final logoUrl = TextEditingController(text: profile.logoUrl);
    final primaryColor = TextEditingController(
      text: _formatColorHex(profile.primaryColorValue),
    );
    final secondaryColor = TextEditingController(
      text: _formatColorHex(profile.secondaryColorValue),
    );
    final bannerTitle = TextEditingController(text: profile.bannerTitle);
    final bannerDescription = TextEditingController(
      text: profile.bannerDescription,
    );

    final updatedProfile = await showDialog<StoreAccountProfile>(
      context: context,
      builder: (dialogContext) => _DialogControllerOwner(
        controllers: [
          name,
          description,
          phone,
          address,
          neighborhood,
          city,
          logoUrl,
          primaryColor,
          secondaryColor,
          bannerTitle,
          bannerDescription,
        ],
        child: AlertDialog(
          title: const Text('Perfil da loja'),
          content: Form(
            key: _profileFormKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _textField(name, 'Nome da loja', required: true),
                  _textField(description, 'Descrição', maxLines: 3),
                  _textField(phone, 'Telefone'),
                  _textField(address, 'Endereço'),
                  _textField(neighborhood, 'Bairro', required: true),
                  _textField(city, 'Cidade', required: true),
                  _textField(
                    logoUrl,
                    'URL da logo',
                    keyboardType: TextInputType.url,
                    isUrl: true,
                  ),
                  _textField(bannerTitle, 'Título do destaque'),
                  _textField(
                    bannerDescription,
                    'Texto do destaque',
                    maxLines: 3,
                  ),
                  _colorField(
                    primaryColor,
                    'Cor principal da vitrine (#RRGGBB)',
                    profile.primaryColorValue,
                  ),
                  _colorField(
                    secondaryColor,
                    'Cor escura da vitrine (#RRGGBB)',
                    profile.secondaryColorValue,
                  ),
                ],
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
                if (!_profileFormKey.currentState!.validate()) return;
                Navigator.pop(
                  dialogContext,
                  profile.copyWith(
                    name: name.text.trim(),
                    description: description.text.trim(),
                    phone: phone.text.trim(),
                    address: address.text.trim(),
                    neighborhood: neighborhood.text.trim(),
                    city: city.text.trim(),
                    logoUrl: logoUrl.text.trim(),
                    bannerTitle: bannerTitle.text.trim(),
                    bannerDescription: bannerDescription.text.trim(),
                    primaryColorValue: _parseColorHex(primaryColor.text)!,
                    secondaryColorValue: _parseColorHex(secondaryColor.text)!,
                  ),
                );
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );

    if (updatedProfile == null) return;
    try {
      await _repository.saveProfile(
        ownerUid: widget.ownerUid,
        profile: updatedProfile,
      );
      if (!mounted) return;
      setState(() => _profileFuture = Future.value(updatedProfile));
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
                  _textField(
                    imageUrl,
                    'URL da imagem',
                    keyboardType: TextInputType.url,
                    isUrl: true,
                  ),
                ],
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
                    storeDescription: profile.description,
                    storeLogoUrl: profile.logoUrl,
                    storePrimaryColorValue: profile.primaryColorValue,
                    storeSecondaryColorValue: profile.secondaryColorValue,
                    storeBannerTitle: profile.bannerTitle,
                    storeBannerDescription: profile.bannerDescription,
                    storeCategoryOrder: profile.categoryOrder,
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
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F8),
      appBar: AppBar(
        title: const Text('Personalizar minha loja'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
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
                  const Expanded(
                    child: Text(
                      'Produtos da loja',
                      style: TextStyle(
                        color: AppColors.darkPetrol,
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

  Widget _colorField(
    TextEditingController controller,
    String label,
    int fallbackColor,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        textCapitalization: TextCapitalization.characters,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
          prefixIcon: AnimatedBuilder(
            animation: controller,
            builder: (context, _) => Padding(
              padding: const EdgeInsets.all(12),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(
                    _parseColorHex(controller.text) ?? fallbackColor,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: const SizedBox(width: 20, height: 20),
              ),
            ),
          ),
        ),
        validator: (value) => _parseColorHex(value ?? '') == null
            ? 'Use uma cor hexadecimal, por exemplo #15B976.'
            : null,
      ),
    );
  }

  int? _parseColorHex(String value) {
    final normalized = value.trim().replaceFirst('#', '');
    if (!RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(normalized)) return null;
    return int.tryParse('FF$normalized', radix: 16);
  }

  String _formatColorHex(int value) =>
      '#${(value & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5ECE9)),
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
                      style: const TextStyle(
                        color: AppColors.darkPetrol,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      [
                        profile.neighborhood,
                        profile.city,
                      ].where((part) => part.isNotEmpty).join(' · '),
                      style: const TextStyle(
                        color: Color(0xFF788685),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onEdit,
                tooltip: 'Editar perfil da loja',
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
          if (profile.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              profile.description,
              style: const TextStyle(color: AppColors.darkPetrol, height: 1.4),
            ),
          ],
          if (profile.phone.isNotEmpty || profile.address.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              [
                profile.phone,
                profile.address,
              ].where((part) => part.isNotEmpty).join(' · '),
              style: const TextStyle(color: Color(0xFF788685), fontSize: 12),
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
  });

  final int index;
  final Product product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleVisibility;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5ECE9)),
      ),
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: index,
            child: const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Icon(Icons.drag_handle_rounded, color: Color(0xFF788685)),
            ),
          ),
          _ProductImage(url: product.imageUrl, size: 58),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.darkPetrol,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${product.category} · ${product.price}',
                  style: const TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  product.published
                      ? 'Visível na vitrine'
                      : 'Oculto da vitrine',
                  style: TextStyle(
                    color: product.published
                        ? AppColors.primaryGreen
                        : const Color(0xFF788685),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onToggleVisibility,
            tooltip: product.published ? 'Ocultar produto' : 'Publicar produto',
            color: product.published
                ? AppColors.primaryGreen
                : const Color(0xFF788685),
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
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: SizedBox(
      width: size,
      height: size,
      child: url.isEmpty
          ? const ColoredBox(
              color: Color(0xFFD6F5E8),
              child: Icon(
                Icons.storefront_rounded,
                color: AppColors.primaryGreen,
              ),
            )
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: Color(0xFFD6F5E8),
                child: Icon(
                  Icons.storefront_rounded,
                  color: AppColors.primaryGreen,
                ),
              ),
            ),
    ),
  );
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
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE5ECE9)),
    ),
    child: const Column(
      children: [
        Icon(
          Icons.inventory_2_outlined,
          color: AppColors.primaryGreen,
          size: 34,
        ),
        SizedBox(height: 8),
        Text(
          'Você ainda não cadastrou produtos.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.darkPetrol),
        ),
      ],
    ),
  );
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
