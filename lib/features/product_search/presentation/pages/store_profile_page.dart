import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../media/data/repositories/media_asset_repository.dart';
import '../../../media/domain/entities/media_asset.dart';
import '../../../media/presentation/widgets/media_gallery_dialog.dart';
import '../../data/datasources/cloudinary_image_uploader.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/store_profile.dart';
import '../../../profile/data/repositories/store_repository.dart';
import '../../../profile/data/repositories/store_reviews_store.dart';
import '../../../profile/domain/entities/store_account_profile.dart';
import '../../../profile/presentation/pages/store_management_page.dart';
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
  late StoreProfile _currentStore;
  StreamSubscription<StoreAccountProfile?>? _profileSubscription;

  final List<String> _sortOptions = [
    'Popularidade',
    'Menor preço',
    'Mais recentes',
  ];
  int _sortIndex = 0;

  String get _currentSortLabel => _sortOptions[_sortIndex];
  Color get _primaryColor => Color(_currentStore.primaryColorValue);
  Color get _secondaryColor => Color(_currentStore.secondaryColorValue);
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
    _currentStore = widget.store;
    if (widget.repository != null) {
      _repository = widget.repository;
    } else if (widget.store.ownerUid.isNotEmpty) {
      try {
        _repository = StoreRepository();
      } catch (_) {
        // Firebase not initialized in tests or offline
      }
    }

    if (_repository != null && widget.store.ownerUid.isNotEmpty) {
      _storeProductsStream = _repository!.watchPublishedProductsForOwner(
        widget.store.ownerUid,
      );
      try {
        _profileSubscription = _repository!
            .watchProfile(widget.store.ownerUid)
            .listen((profile) {
          if (profile != null && mounted) {
            setState(() {
              _currentStore = _currentStore.copyWith(
                name: profile.name,
                neighborhood: profile.neighborhood,
                city: profile.city,
                description: profile.description,
                storeStory: profile.storeStory,
                phone: profile.phone,
                address: profile.address,
                postalCode: profile.postalCode,
                latitude: profile.latitude,
                longitude: profile.longitude,
                logoUrl: profile.logoUrl,
                coverPhotoUrl: profile.coverPhotoUrl,
                imageKind: profile.imageKind,
                primaryColorValue: profile.primaryColorValue,
                secondaryColorValue: profile.secondaryColorValue,
                bannerTitle: profile.bannerTitle,
                bannerDescription: profile.bannerDescription,
                categoryOrder: profile.categoryOrder,
                featuredProductIds: profile.featuredProductIds,
                directorName1: profile.directorName1,
                directorRole1: profile.directorRole1,
                directorPhotoUrl1: profile.directorPhotoUrl1,
                directorName2: profile.directorName2,
                directorRole2: profile.directorRole2,
                directorPhotoUrl2: profile.directorPhotoUrl2,
                promoCardTitle1: profile.promoCardTitle1,
                promoCardDescription1: profile.promoCardDescription1,
                promoCardBadge1: profile.promoCardBadge1,
                promoCardPhotoUrl1: profile.promoCardPhotoUrl1,
                promoCardTitle2: profile.promoCardTitle2,
                promoCardDescription2: profile.promoCardDescription2,
                promoCardBadge2: profile.promoCardBadge2,
                promoCardPhotoUrl2: profile.promoCardPhotoUrl2,
                rating: profile.rating,
                reviewCount: profile.reviewCount,
              );
            });
          }
        });
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _profileSubscription?.cancel();
    super.dispose();
  }

  Future<void> _reloadStoreProfile() async {
    if (_repository == null || _currentStore.ownerUid.isEmpty) return;
    try {
      final updated = await _repository!.getProfile(_currentStore.ownerUid);
      if (updated != null && mounted) {
        setState(() {
          _currentStore = _currentStore.copyWith(
            name: updated.name,
            neighborhood: updated.neighborhood,
            city: updated.city,
            description: updated.description,
            storeStory: updated.storeStory,
            phone: updated.phone,
            address: updated.address,
            logoUrl: updated.logoUrl,
            coverPhotoUrl: updated.coverPhotoUrl,
            imageKind: updated.imageKind,
            primaryColorValue: updated.primaryColorValue,
            secondaryColorValue: updated.secondaryColorValue,
            bannerTitle: updated.bannerTitle,
            bannerDescription: updated.bannerDescription,
            categoryOrder: updated.categoryOrder,
            featuredProductIds: updated.featuredProductIds,
            directorName1: updated.directorName1,
            directorRole1: updated.directorRole1,
            directorPhotoUrl1: updated.directorPhotoUrl1,
            directorName2: updated.directorName2,
            directorRole2: updated.directorRole2,
            directorPhotoUrl2: updated.directorPhotoUrl2,
          );
        });
      }
    } catch (_) {}
  }

  Future<void> _openStoreManagement() async {
    if (widget.onEditProfile != null) {
      widget.onEditProfile!();
      await _reloadStoreProfile();
      return;
    }
    if (_currentStore.ownerUid.isNotEmpty) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => StoreManagementPage(
            ownerUid: _currentStore.ownerUid,
            accountName: _currentStore.name,
            repository: _repository,
          ),
        ),
      );
      if (mounted) {
        await _reloadStoreProfile();
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Acesse seu perfil para gerenciar sua loja.'),
        ),
      );
    }
  }

  void _cycleSort() {
    setState(() {
      _sortIndex = (_sortIndex + 1) % _sortOptions.length;
    });
  }

  Future<String?> _uploadImageToCloudinary({
    required BuildContext context,
    required String folder,
    required String assetType,
    ImageSource source = ImageSource.gallery,
  }) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked == null) return null;

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 12),
                Text('Enviando imagem para o Cloudinary...'),
              ],
            ),
            duration: Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      final bytes = await picked.readAsBytes();
      final result = await CloudinaryImageUploader.upload(
        bytes: bytes,
        fileName: picked.name,
        folder: folder,
        tags: [assetType, 'userId_${_currentStore.ownerUid}'],
      );

      try {
        await MediaAssetRepository.saveAsset(
          MediaAsset(
            id: '',
            imageUrl: result.secureUrl,
            publicId: result.publicId,
            userId: _currentStore.ownerUid,
            type: assetType,
            createdAt: DateTime.now(),
            fileName: picked.name,
          ),
        );
      } catch (_) {}

      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto enviada para o Cloudinary com sucesso!'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      return result.secureUrl;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro no upload para Cloudinary: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
      return null;
    }
  }

  Future<String?> _pickImageSource({
    required String title,
    required String folder,
    required String assetType,
  }) async {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Upload direto para o Cloudinary (sem precisar digitar link):',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.photo_library_rounded,
                    color: Color(0xFF0284C7),
                  ),
                ),
                title: const Text('Escolher da Galeria',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Fotos salvas no seu aparelho'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final url = await _uploadImageToCloudinary(
                    context: context,
                    folder: folder,
                    assetType: assetType,
                    source: ImageSource.gallery,
                  );
                  if (url != null && mounted) {
                    Navigator.maybePop(context, url);
                  }
                },
              ),
              const SizedBox(height: 6),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.photo_camera_rounded,
                    color: Color(0xFF16A34A),
                  ),
                ),
                title: const Text('Tirar Foto com a Câmera',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Tirar foto na hora'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final url = await _uploadImageToCloudinary(
                    context: context,
                    folder: folder,
                    assetType: assetType,
                    source: ImageSource.camera,
                  );
                  if (url != null && mounted) {
                    Navigator.maybePop(context, url);
                  }
                },
              ),
              const SizedBox(height: 6),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3E8FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.cloud_queue_rounded,
                    color: Color(0xFF7C3AED),
                  ),
                ),
                title: const Text('Minhas Fotos no Cloudinary',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Escolher foto enviada anteriormente'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final selected = await MediaGalleryDialog.show(
                    context,
                    userId: _currentStore.ownerUid,
                    initialType: assetType,
                  );
                  if (selected != null && selected.isNotEmpty && mounted) {
                    Navigator.maybePop(context, selected);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _changeStoreLogo() async {
    final newUrl = await _pickImageSource(
      title: 'Logotipo da Loja',
      folder: 'etem/perfis/${_currentStore.ownerUid}',
      assetType: 'perfil',
    );
    if (newUrl == null || newUrl.isEmpty) return;

    setState(() {
      _currentStore = _currentStore.copyWith(
        logoUrl: newUrl,
        imageKind: 'logo',
      );
    });

    if (_repository != null && _currentStore.ownerUid.isNotEmpty) {
      try {
        final existing = await _repository!.getProfile(_currentStore.ownerUid);
        final profileToSave =
            existing?.copyWith(logoUrl: newUrl, imageKind: 'logo') ??
            StoreAccountProfile(
              name: _currentStore.name,
              description: _currentStore.description,
              storeStory: _currentStore.storeStory,
              phone: _currentStore.phone,
              address: _currentStore.address,
              postalCode: _currentStore.postalCode,
              latitude: _currentStore.latitude,
              longitude: _currentStore.longitude,
              neighborhood: _currentStore.neighborhood,
              city: _currentStore.city,
              logoUrl: newUrl,
              coverPhotoUrl: _currentStore.coverPhotoUrl,
              imageKind: 'logo',
              primaryColorValue: _currentStore.primaryColorValue,
              secondaryColorValue: _currentStore.secondaryColorValue,
              bannerTitle: _currentStore.bannerTitle,
              bannerDescription: _currentStore.bannerDescription,
              categoryOrder: _currentStore.categoryOrder,
              featuredProductIds: _currentStore.featuredProductIds,
              rating: _currentStore.rating,
              reviewCount: _currentStore.reviewCount,
            );
        await _repository!.saveProfile(
          ownerUid: _currentStore.ownerUid,
          profile: profileToSave,
        );
      } catch (_) {}
    }
  }

  Future<void> _quickUploadProductImage(Product product) async {
    final newUrl = await _pickImageSource(
      title: 'Foto de ${product.name}',
      folder: 'etem/produtos/${_currentStore.ownerUid}',
      assetType: 'produto',
    );
    if (newUrl == null || newUrl.isEmpty) return;

    if (_repository != null) {
      try {
        await _repository!.saveProduct(
          product.copyWith(imageUrl: newUrl),
          productId: product.id,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Foto de "${product.name}" atualizada!'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Não foi possível salvar produto: $e')),
          );
        }
      }
    }
  }

  Future<void> _changeDirectorPhoto(int directorNumber) async {
    final title = directorNumber == 1
        ? 'Foto de ${_currentStore.directorName1.isNotEmpty ? _currentStore.directorName1 : "Responsável 1"}'
        : 'Foto de ${_currentStore.directorName2.isNotEmpty ? _currentStore.directorName2 : "Responsável 2"}';
    final newUrl = await _pickImageSource(
      title: title,
      folder: 'etem/diretores/${_currentStore.ownerUid}',
      assetType: 'perfil',
    );
    if (newUrl == null || newUrl.isEmpty) return;

    setState(() {
      _currentStore = directorNumber == 1
          ? _currentStore.copyWith(directorPhotoUrl1: newUrl)
          : _currentStore.copyWith(directorPhotoUrl2: newUrl);
    });

    if (_repository != null && _currentStore.ownerUid.isNotEmpty) {
      try {
        final profile = await _repository!.getProfile(_currentStore.ownerUid);
        if (profile != null) {
          final updated = directorNumber == 1
              ? profile.copyWith(directorPhotoUrl1: newUrl)
              : profile.copyWith(directorPhotoUrl2: newUrl);
          await _repository!.saveProfile(
            ownerUid: _currentStore.ownerUid,
            profile: updated,
          );
        }
      } catch (_) {}
    }
  }

  Future<void> _toggleProductFeatured(String productId) async {
    final list = [..._currentStore.featuredProductIds];
    final isFeatured = list.contains(productId);
    if (isFeatured) {
      list.remove(productId);
    } else {
      list.add(productId);
    }
    setState(() {
      _currentStore = _currentStore.copyWith(featuredProductIds: list);
    });
    if (_repository != null && _currentStore.ownerUid.isNotEmpty) {
      try {
        final profile = await _repository!.getProfile(_currentStore.ownerUid);
        if (profile != null) {
          await _repository!.saveProfile(
            ownerUid: _currentStore.ownerUid,
            profile: profile.copyWith(featuredProductIds: list),
          );
        }
      } catch (_) {}
    }
  }

  void _openProductActions(Product product) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 44,
                      height: 44,
                      color: const Color(0xFFF1F5F9),
                      child: product.imageUrl.isNotEmpty
                          ? Image.network(product.imageUrl, fit: BoxFit.cover)
                          : const Icon(Icons.shopping_bag_outlined, color: AppColors.textMuted),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          product.price,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.add_a_photo_outlined, color: AppColors.primaryGreen),
                ),
                title: const Text('Trocar Foto no Cloudinary', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Envie foto direto da galeria ou câmera'),
                onTap: () {
                  Navigator.pop(ctx);
                  _quickUploadProductImage(product);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.edit_outlined, color: Color(0xFF0284C7)),
                ),
                title: const Text('Editar Dados do Produto', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Nome, categoria, preço e detalhes'),
                onTap: () {
                  Navigator.pop(ctx);
                  _openProductEditor(product);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _currentStore.featuredProductIds.contains(product.id)
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: const Color(0xFFD97706),
                  ),
                ),
                title: Text(
                  _currentStore.featuredProductIds.contains(product.id)
                      ? 'Remover dos Destaques'
                      : 'Colocar em Destaque na Vitrine',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Aparece no carrossel de destaques da vitrine'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _toggleProductFeatured(product.id);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.compare_arrows_rounded, color: AppColors.darkTeal),
                ),
                title: const Text('Comparador eTem (Visão do Cliente)', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Veja a comparação de preços no bairro'),
                onTap: () {
                  Navigator.pop(ctx);
                  _openCompareModal(product);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openProductEditor(Product? product) async {
    final name = TextEditingController(text: product?.name ?? '');
    final category = TextEditingController(text: product?.category ?? '');
    final description = TextEditingController(text: product?.description ?? '');
    final price = TextEditingController(text: product?.price.replaceAll('R\$', '').trim() ?? '');
    final oldPrice = TextEditingController(text: product?.oldPrice.replaceAll('R\$', '').trim() ?? '');
    final imageUrl = TextEditingController(text: product?.imageUrl ?? '');

    final formKey = GlobalKey<FormState>();

    final updatedProduct = await showDialog<Product>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(product == null ? 'Publicar Novo Produto' : 'Editar Produto'),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 400,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: name,
                      decoration: const InputDecoration(labelText: 'Nome do produto', border: OutlineInputBorder()),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Campo obrigatório' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: category,
                      decoration: const InputDecoration(labelText: 'Categoria (ex: Calçados, Roupas)', border: OutlineInputBorder()),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Campo obrigatório' : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: price,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Preço (ex: 49,90)', border: OutlineInputBorder()),
                            validator: (v) => v == null || v.trim().isEmpty ? 'Obrigatório' : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: oldPrice,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Preço Antigo', border: OutlineInputBorder()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _profileImageUploadField(
                      context: dialogCtx,
                      controller: imageUrl,
                      label: 'Foto do Produto (Cloudinary)',
                      folder: 'etem/produtos/${_currentStore.ownerUid}',
                      assetType: 'produto',
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                final cleanPrice = price.text.trim().replaceAll('R\$', '').trim();
                final cleanOldPrice = oldPrice.text.trim().replaceAll('R\$', '').trim();
                final cur = double.tryParse(cleanPrice.replaceAll(',', '.'));
                final old = double.tryParse(cleanOldPrice.replaceAll(',', '.'));
                final discount = (old != null && cur != null && old > cur)
                    ? ((old - cur) / old * 100).round()
                    : 0;

                Navigator.pop(
                  dialogCtx,
                  Product(
                    id: product?.id ?? '',
                    ownerUid: _currentStore.ownerUid,
                    name: name.text.trim(),
                    store: _currentStore.name,
                    category: category.text.trim(),
                    neighborhood: _currentStore.neighborhood,
                    distanceInKm: _currentStore.distanceInKm,
                    hasDistance: _currentStore.hasDistance,
                    oldPrice: cleanOldPrice.isEmpty ? '' : 'R\$ $cleanOldPrice',
                    price: 'R\$ $cleanPrice',
                    discount: discount,
                    city: _currentStore.city,
                    description: description.text.trim(),
                    imageUrl: imageUrl.text.trim(),
                    storePhone: _currentStore.phone,
                    storeAddress: _currentStore.address,
                    storeDescription: _currentStore.description,
                    storeStory: _currentStore.storeStory,
                    storeLogoUrl: _currentStore.logoUrl,
                    storeCoverPhotoUrl: _currentStore.coverPhotoUrl,
                    storeImageKind: _currentStore.imageKind,
                    storePrimaryColorValue: _currentStore.primaryColorValue,
                    storeSecondaryColorValue: _currentStore.secondaryColorValue,
                    storeBannerTitle: _currentStore.bannerTitle,
                    storeBannerDescription: _currentStore.bannerDescription,
                    storeCategoryOrder: _currentStore.categoryOrder,
                    storeFeaturedProductIds: _currentStore.featuredProductIds,
                    published: product?.published ?? true,
                    sortOrder: product?.sortOrder ?? 0,
                  ),
                );
              },
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    );

    if (updatedProduct == null || _repository == null) return;
    try {
      await _repository!.saveProduct(
        updatedProduct,
        productId: product?.id,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(product == null ? 'Produto publicado!' : 'Produto salvo!'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar produto: $e')),
        );
      }
    }
  }

  Widget _profileImageUploadField({
    required BuildContext context,
    required TextEditingController controller,
    required String label,
    required String folder,
    required String assetType,
  }) {
    return StatefulBuilder(
      builder: (context, setFieldState) {
        bool isUploading = false;

        return AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final hasImage = controller.text.trim().isNotEmpty;

            void pickFrom(ImageSource source) async {
              setFieldState(() => isUploading = true);
              final url = await _uploadImageToCloudinary(
                context: context,
                folder: folder,
                assetType: assetType,
                source: source,
              );
              if (url != null) {
                controller.text = url;
              }
              setFieldState(() => isUploading = false);
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: hasImage ? AppColors.primaryGreen : const Color(0xFFE2E8F0),
                      width: hasImage ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      if (hasImage) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Stack(
                            alignment: Alignment.topRight,
                            children: [
                              Image.network(
                                controller.text.trim(),
                                height: 120,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Container(
                                  height: 80,
                                  color: const Color(0xFFE2E8F0),
                                  alignment: Alignment.center,
                                  child: const Icon(Icons.broken_image_rounded, color: Color(0xFF94A3B8)),
                                ),
                              ),
                              Positioned(
                                bottom: 6,
                                left: 6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.cloud_done_rounded, size: 12, color: Color(0xFF4ADE80)),
                                      SizedBox(width: 4),
                                      Text('Cloudinary', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(6),
                                child: InkWell(
                                  onTap: () {
                                    controller.clear();
                                    setFieldState(() {});
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Colors.black54,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close_rounded, size: 16, color: Colors.white),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (isUploading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Enviando para o Cloudinary...',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: () => pickFrom(ImageSource.gallery),
                                icon: const Icon(Icons.photo_library_outlined, size: 16),
                                label: Text(hasImage ? 'Trocar Foto' : 'Galeria', style: const TextStyle(fontSize: 12)),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => pickFrom(ImageSource.camera),
                                icon: const Icon(Icons.photo_camera_outlined, size: 16),
                                label: const Text('Câmera', style: TextStyle(fontSize: 12)),
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton.outlined(
                              tooltip: 'Minhas Fotos no Cloudinary',
                              icon: const Icon(Icons.cloud_queue_rounded, size: 19),
                              onPressed: () async {
                                final selected = await MediaGalleryDialog.show(
                                  context,
                                  userId: _currentStore.ownerUid,
                                  initialType: assetType,
                                );
                                if (selected != null && selected.isNotEmpty) {
                                  controller.text = selected;
                                  setFieldState(() {});
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
          },
        );
      },
    );
  }

  Future<void> _openBannerEditor() async {
    final title = TextEditingController(text: _currentStore.bannerTitle);
    final desc = TextEditingController(text: _currentStore.bannerDescription);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Editar Destaque da Vitrine'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Título do Destaque', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: desc,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Descrição do Destaque', border: OutlineInputBorder()),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Salvar')),
        ],
      ),
    );
    if (saved == true && _repository != null && _currentStore.ownerUid.isNotEmpty) {
      final updated = _currentStore.copyWith(
        bannerTitle: title.text.trim(),
        bannerDescription: desc.text.trim(),
      );
      setState(() => _currentStore = updated);
      try {
        final profile = await _repository!.getProfile(_currentStore.ownerUid);
        if (profile != null) {
          await _repository!.saveProfile(
            ownerUid: _currentStore.ownerUid,
            profile: profile.copyWith(
              bannerTitle: title.text.trim(),
              bannerDescription: desc.text.trim(),
            ),
          );
        }
      } catch (_) {}
    }
  }

  Future<void> _openStoreStoryEditor() async {
    final story = TextEditingController(text: _currentStore.storeStory);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('História da Loja'),
        content: SizedBox(
          width: 400,
          child: TextField(
            controller: story,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Conte a história e diferenciais da sua loja',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Salvar')),
        ],
      ),
    );
    if (saved == true && _repository != null && _currentStore.ownerUid.isNotEmpty) {
      final updated = _currentStore.copyWith(storeStory: story.text.trim());
      setState(() => _currentStore = updated);
      try {
        final profile = await _repository!.getProfile(_currentStore.ownerUid);
        if (profile != null) {
          await _repository!.saveProfile(
            ownerUid: _currentStore.ownerUid,
            profile: profile.copyWith(storeStory: story.text.trim()),
          );
        }
      } catch (_) {}
    }
  }

  Future<void> _openPromoCardEditor(int cardIndex) async {
    final isCard1 = cardIndex == 1;
    final defaultTitle = isCard1 ? 'ÁUDIO & FONES' : 'ACESSÓRIOS';
    final defaultDesc = isCard1
        ? 'Ofertas com até 35% de desconto para retirar hoje.'
        : 'Cabos, powerbanks e carregadores pelo menor preço do bairro.';
    final defaultBadge = isCard1 ? 'Oferta Local' : 'Menor Preço';

    final currentTitle = isCard1
        ? _currentStore.promoCardTitle1
        : _currentStore.promoCardTitle2;
    final currentDesc = isCard1
        ? _currentStore.promoCardDescription1
        : _currentStore.promoCardDescription2;
    final currentBadge = isCard1
        ? _currentStore.promoCardBadge1
        : _currentStore.promoCardBadge2;
    final currentPhoto = isCard1
        ? _currentStore.promoCardPhotoUrl1
        : _currentStore.promoCardPhotoUrl2;

    final title = TextEditingController(
      text: currentTitle.trim().isEmpty ? defaultTitle : currentTitle,
    );
    final desc = TextEditingController(
      text: currentDesc.trim().isEmpty ? defaultDesc : currentDesc,
    );
    final badge = TextEditingController(
      text: currentBadge.trim().isEmpty ? defaultBadge : currentBadge,
    );
    final photoUrl = TextEditingController(text: currentPhoto);

    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Editar Destaque $cardIndex'),
        content: Form(
          key: formKey,
          child: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: title,
                    decoration: const InputDecoration(
                      labelText: 'Título do Destaque',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Campo obrigatório' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: desc,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Descrição / Subtítulo',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: badge,
                    decoration: const InputDecoration(
                      labelText: 'Etiqueta (ex: Oferta Local)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _profileImageUploadField(
                    context: ctx,
                    controller: photoUrl,
                    label: 'Foto do Card de Destaque (Cloudinary)',
                    folder: 'etem/destaques/${_currentStore.ownerUid}',
                    assetType: 'perfil',
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );

    if (saved == true && _repository != null && _currentStore.ownerUid.isNotEmpty) {
      final updated = isCard1
          ? _currentStore.copyWith(
              promoCardTitle1: title.text.trim(),
              promoCardDescription1: desc.text.trim(),
              promoCardBadge1: badge.text.trim(),
              promoCardPhotoUrl1: photoUrl.text.trim(),
            )
          : _currentStore.copyWith(
              promoCardTitle2: title.text.trim(),
              promoCardDescription2: desc.text.trim(),
              promoCardBadge2: badge.text.trim(),
              promoCardPhotoUrl2: photoUrl.text.trim(),
            );
      setState(() => _currentStore = updated);

      try {
        final profile = await _repository!.getProfile(_currentStore.ownerUid);
        if (profile != null) {
          await _repository!.saveProfile(
            ownerUid: _currentStore.ownerUid,
            profile: isCard1
                ? profile.copyWith(
                    promoCardTitle1: title.text.trim(),
                    promoCardDescription1: desc.text.trim(),
                    promoCardBadge1: badge.text.trim(),
                    promoCardPhotoUrl1: photoUrl.text.trim(),
                  )
                : profile.copyWith(
                    promoCardTitle2: title.text.trim(),
                    promoCardDescription2: desc.text.trim(),
                    promoCardBadge2: badge.text.trim(),
                    promoCardPhotoUrl2: photoUrl.text.trim(),
                  ),
          );
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Destaque atualizado com sucesso!'),
              behavior: SnackBarBehavior.floating,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erro ao salvar destaque: $e'),
              backgroundColor: Colors.red.shade700,
            ),
          );
        }
      }
    }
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
              ? 'Você agora segue ${_currentStore.name} e receberá notificações de promoções!'
              : 'Você deixou de seguir ${_currentStore.name}.',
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
                          '${_currentStore.name} (Esta loja)',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.darkTeal,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _currentStore.hasDistance
                              ? '${_currentStore.distanceInKm.toStringAsFixed(1)} km • Melhor preço perto de você'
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
    final store = _currentStore;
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
                                onPressed: _openStoreManagement,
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
                              // Avatar estilizado (com clique para upload no Cloudinary em modo lojista)
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  InkWell(
                                    onTap: widget.isOwnerMode ? _changeStoreLogo : null,
                                    borderRadius: BorderRadius.circular(18),
                                    child: Container(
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
                                  ),
                                  if (widget.isOwnerMode)
                                    Positioned(
                                      bottom: -2,
                                      right: -2,
                                      child: GestureDetector(
                                        onTap: _changeStoreLogo,
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(
                                            color: AppColors.primaryGreen,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 1.5,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.camera_alt_rounded,
                                            size: 11,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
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
                                        Expanded(
                                          child: ValueListenableBuilder<
                                              Map<String, StoreRatingSummary>>(
                                            valueListenable:
                                                StoreReviewsStore.ratingsNotifier,
                                            builder: (context, _, _) {
                                              final summary =
                                                  StoreReviewsStore.summaryFor(
                                                    store,
                                                  );
                                              final distanceLabel = store.hasDistance
                                                  ? '${store.distanceInKm.toStringAsFixed(1)} km'
                                                  : '${store.neighborhood} · ${store.city}';
                                              return Row(
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      distanceLabel,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color:
                                                            AppColors.textMuted,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  InkWell(
                                                    onTap: widget.isOwnerMode
                                                        ? null
                                                        : () =>
                                                              _openRateStoreSheet(),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          8,
                                                        ),
                                                    child: Padding(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 4,
                                                            vertical: 1,
                                                          ),
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          const Icon(
                                                            Icons.star_rounded,
                                                            size: 13.5,
                                                            color: Color(
                                                              0xFFF59E0B,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            width: 2,
                                                          ),
                                                          Text(
                                                            summary.reviewCount >
                                                                    0
                                                                ? '${summary.rating.toStringAsFixed(1)} (${summary.reviewCount})'
                                                                : 'Avaliar',
                                                            style: const TextStyle(
                                                              fontSize: 11.5,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              color: AppColors
                                                                  .darkTeal,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              );
                                            },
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
                                onTap: _openStoreManagement,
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
      return _storeTabs(_currentStore.products);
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
                            _currentStore.ownerUid,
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
            height: 252,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
              physics: const BouncingScrollPhysics(),
              children: [
                _buildJumpPromoCard(
                  title: _currentStore.promoCardTitle1.trim().isNotEmpty
                      ? _currentStore.promoCardTitle1
                      : 'ÁUDIO & FONES',
                  description: _currentStore.promoCardDescription1.trim().isNotEmpty
                      ? _currentStore.promoCardDescription1
                      : 'Ofertas com até 35% de desconto para retirar hoje.',
                  badgeLabel: _currentStore.promoCardBadge1.trim().isNotEmpty
                      ? _currentStore.promoCardBadge1
                      : 'Oferta Local',
                  photoUrl: _currentStore.promoCardPhotoUrl1,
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
                  onEdit: () => _openPromoCardEditor(1),
                ),
                const SizedBox(width: 14),
                _buildJumpPromoCard(
                  title: _currentStore.promoCardTitle2.trim().isNotEmpty
                      ? _currentStore.promoCardTitle2
                      : 'ACESSÓRIOS',
                  description: _currentStore.promoCardDescription2.trim().isNotEmpty
                      ? _currentStore.promoCardDescription2
                      : 'Cabos, powerbanks e carregadores pelo menor preço do bairro.',
                  badgeLabel: _currentStore.promoCardBadge2.trim().isNotEmpty
                      ? _currentStore.promoCardBadge2
                      : 'Menor Preço',
                  photoUrl: _currentStore.promoCardPhotoUrl2,
                  headerGradient: const LinearGradient(
                    colors: [AppColors.darkTeal, AppColors.primaryGreen],
                  ),
                  badgeColor: AppColors.primaryGreen,
                  icon: Icons.bolt_rounded,
                  iconBoxBg: Colors.white,
                  iconColor: AppColors.primaryGreen,
                  rotationAngle: 6 * math.pi / 180,
                  onEdit: () => _openPromoCardEditor(2),
                ),
              ],
            ),
          ),

          // Título da Seção + Botão Adicionar Produto (Lojista)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Produtos de ${_currentStore.name}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                if (widget.isOwnerMode)
                  FilledButton.icon(
                    onPressed: () => _openProductEditor(null),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text(
                      'Novo Produto',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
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
    String photoUrl = '',
    VoidCallback? onEdit,
  }) {
    final hasPhoto = photoUrl.trim().isNotEmpty;

    return Container(
      width: 228,
      margin: const EdgeInsets.only(top: 8),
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
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: widget.isOwnerMode ? onEdit : null,
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Cabeçalho (Foto ou Gradiente)
                  Container(
                    height: 76,
                    decoration: BoxDecoration(
                      gradient: !hasPhoto ? headerGradient : null,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(22),
                      ),
                    ),
                    child: hasPhoto
                        ? ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(22),
                            ),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.network(
                                  photoUrl.trim(),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    decoration: BoxDecoration(
                                      gradient: headerGradient,
                                    ),
                                  ),
                                ),
                                Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        Colors.black.withValues(alpha: 0.35),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : null,
                  ),

                  // Conteúdo Inferior
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textDark,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3.5,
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
                              fontSize: 9.5,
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
                      width: 64,
                      height: 64,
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
                      child: Icon(icon, color: iconColor, size: 32),
                    ),
                  ),
                ),
              ),

              // Botão Editar se for Lojista
              if (widget.isOwnerMode)
                Positioned(
                  top: 6,
                  right: 8,
                  child: InkWell(
                    onTap: onEdit,
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.edit_rounded,
                            size: 11,
                            color: Colors.white,
                          ),
                          SizedBox(width: 3),
                          Text(
                            'Editar',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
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
          onTap: () => widget.isOwnerMode
              ? _openProductActions(product)
              : _openCompareModal(product),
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
                              child: widget.isOwnerMode
                                  ? InkWell(
                                      onTap: () =>
                                          _quickUploadProductImage(product),
                                      child: const Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.add_a_photo_outlined,
                                            color: AppColors.primaryGreen,
                                            size: 26,
                                          ),
                                          SizedBox(height: 3),
                                          Text(
                                            '+ Foto',
                                            style: TextStyle(
                                              color: AppColors.primaryGreen,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : Icon(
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
                    if (product.discount > 0)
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
                            '-${product.discount}%',
                            style: TextStyle(
                              color: _primaryTextColor,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    if (widget.isOwnerMode)
                      Positioned(
                        top: 5,
                        right: 5,
                        child: InkWell(
                          onTap: () => _openProductActions(product),
                          child: Container(
                            padding: const EdgeInsets.all(4.5),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0x33000000),
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.edit_rounded,
                              size: 13,
                              color: AppColors.primaryGreen,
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

                // Exibe apenas localização/categoria reais, sem avaliações fictícias.
                Row(
                  children: [
                    Icon(
                      product.hasDistance
                          ? Icons.location_on_outlined
                          : Icons.category_outlined,
                      size: 13,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        product.hasDistance
                            ? '${product.neighborhood} · ${product.distanceInKm.toStringAsFixed(1)} km'
                            : product.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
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
  Widget _buildVitrineMetric(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _bannerTextColor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: _bannerTextColor.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: _bannerTextColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: _bannerTextColor,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVitrineView(List<Product> products) {
    final categorySet = products.map((product) => product.category).toSet();
    final categories = _currentStore.categoryOrder
        .where(categorySet.remove)
        .toList();
    final remainingCategories = categorySet.toList()..sort();
    categories.addAll(remainingCategories);
    final bannerTitle = _currentStore.bannerTitle.trim().isEmpty
        ? 'Conheça os destaques da loja'
        : _currentStore.bannerTitle.trim();
    final bannerDescription = _currentStore.bannerDescription.trim().isEmpty
        ? 'Produtos publicados por ${_currentStore.name} em ${_currentStore.neighborhood}, ${_currentStore.city}.'
        : _currentStore.bannerDescription.trim();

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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                    if (widget.isOwnerMode)
                      InkWell(
                        onTap: _openBannerEditor,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.edit_outlined,
                                size: 12,
                                color: Colors.white,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Editar',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  bannerTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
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
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: _bannerTextColor.withValues(alpha: 0.82),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildVitrineMetric(
                      Icons.inventory_2_outlined,
                      '${products.length} produtos',
                    ),
                    _buildVitrineMetric(
                      Icons.category_outlined,
                      '${categories.length} categorias',
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Destaques da Vitrine selecionados pelo Lojista
          if (_currentStore.featuredProductIds.isNotEmpty) ...[
            Builder(
              builder: (context) {
                final featuredProducts = products
                    .where((p) => _currentStore.featuredProductIds.contains(p.id))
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
          if (categories.isNotEmpty)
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
                  'Produtos de ${_currentStore.name}',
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
    final store = _currentStore;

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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Color.lerp(
                                _primaryColor,
                                Colors.white,
                                0.88,
                              )!,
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
                      if (widget.isOwnerMode)
                        InkWell(
                          onTap: _openStoreStoryEditor,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.edit_outlined,
                                  size: 12,
                                  color: AppColors.darkTeal,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Editar',
                                  style: TextStyle(
                                    color: AppColors.darkTeal,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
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
                            directorIndex: 1,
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
                            directorIndex: 2,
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
                    onPressed: _openStoreManagement,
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
                ValueListenableBuilder<Map<String, StoreRatingSummary>>(
                  valueListenable: StoreReviewsStore.ratingsNotifier,
                  builder: (context, _, _) {
                    final summary = StoreReviewsStore.summaryFor(store);
                    return _infoRow(
                      label: 'Avaliação dos clientes',
                      value: summary.reviewCount > 0
                          ? '★ ${summary.rating.toStringAsFixed(1)} (${summary.reviewCount} avaliações)'
                          : 'Ainda sem avaliações',
                      valueColor: AppColors.darkTeal,
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Avaliações dos clientes e botão para avaliar a loja
          ValueListenableBuilder<Map<String, StoreRatingSummary>>(
            valueListenable: StoreReviewsStore.ratingsNotifier,
            builder: (context, _, _) {
              final summary = StoreReviewsStore.summaryFor(store);
              return Container(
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.star_rounded,
                            color: Color(0xFFF59E0B),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Avaliações de clientes',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.darkTeal,
                                ),
                              ),
                              Text(
                                summary.reviewCount > 0
                                    ? 'Nota ${summary.rating.toStringAsFixed(1)} de 5 (${summary.reviewCount} opiniões)'
                                    : 'Seja o primeiro a avaliar esta loja',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!widget.isOwnerMode)
                          FilledButton.icon(
                            onPressed: _openRateStoreSheet,
                            icon: const Icon(Icons.star_rounded, size: 15),
                            label: const Text(
                              'Avaliar',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFF59E0B),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                      ],
                    ),
                    if (summary.reviews.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      ...summary.reviews.take(3).map(
                        (review) => Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      review.authorName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.darkTeal,
                                      ),
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: List.generate(
                                      5,
                                      (i) => Icon(
                                        i < review.stars
                                            ? Icons.star_rounded
                                            : Icons.star_border_rounded,
                                        size: 14,
                                        color: const Color(0xFFF59E0B),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (review.comment.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  review.comment,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _openRateStoreSheet() async {
    var selectedStars = 5;
    final commentController = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? const Color(0xFFF1F8F7) : AppColors.darkTeal;
    final mutedColor = isDark
        ? const Color(0xFF9BB8B8)
        : AppColors.textMuted;

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF092427) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Avaliar ${_currentStore.name}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: titleColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Toque nas estrelas para registrar sua experiência.',
                style: TextStyle(fontSize: 12.5, color: mutedColor),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final starValue = index + 1;
                  final filled = starValue <= selectedStars;
                  return IconButton(
                    onPressed: () =>
                        setSheetState(() => selectedStars = starValue),
                    icon: Icon(
                      filled
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      size: 36,
                      color: const Color(0xFFF59E0B),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: commentController,
                maxLines: 3,
                style: TextStyle(color: titleColor),
                decoration: InputDecoration(
                  hintText: 'Conte como foi seu atendimento ou compra (opcional)',
                  hintStyle: TextStyle(color: mutedColor, fontSize: 13),
                  filled: true,
                  fillColor: isDark
                      ? const Color(0xFF0E3437)
                      : const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Enviar avaliação',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final comment = commentController.text;
    commentController.dispose();
    if (submitted != true) return;

    final updated = await StoreReviewsStore.submitReview(
      store: _currentStore,
      stars: selectedStars,
      comment: comment,
    );
    if (!mounted) return;
    setState(() {
      _currentStore = _currentStore.copyWith(
        rating: updated.rating,
        reviewCount: updated.reviewCount,
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Obrigado! Nota ${updated.rating.toStringAsFixed(1)} ★ salva para ${_currentStore.name}.',
        ),
        backgroundColor: AppColors.darkTeal,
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
    int directorIndex = 1,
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
          Stack(
            clipBehavior: Clip.none,
            children: [
              InkWell(
                onTap: widget.isOwnerMode
                    ? () => _changeDirectorPhoto(directorIndex)
                    : null,
                borderRadius: BorderRadius.circular(999),
                child: CircleAvatar(
                  radius: 28,
                  backgroundColor:
                      Color.lerp(_primaryColor, Colors.white, 0.85),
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
              ),
              if (widget.isOwnerMode)
                Positioned(
                  bottom: -2,
                  right: -2,
                  child: GestureDetector(
                    onTap: () => _changeDirectorPhoto(directorIndex),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: const Icon(
                        Icons.camera_alt_rounded,
                        size: 10,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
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
