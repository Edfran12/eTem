import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../chat/data/repositories/chat_repository.dart';
import '../../../chat/presentation/pages/chat_room_page.dart';
import '../../../chat/presentation/pages/conversations_list_page.dart';
import '../../../media/data/repositories/media_asset_repository.dart';
import '../../../media/domain/entities/media_asset.dart';
import '../../../media/presentation/widgets/media_gallery_dialog.dart';
import '../../../profile/data/repositories/store_repository.dart';
import '../../../profile/data/repositories/store_reviews_store.dart';
import '../../../profile/domain/entities/store_account_profile.dart';
import '../../../profile/presentation/pages/store_management_page.dart';
import '../../data/datasources/cloudinary_image_uploader.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/store_profile.dart';
import '../widgets/store_card_visual.dart';
import '../widgets/store_profile_sections.dart';

class StoreProfilePage extends StatefulWidget {
  const StoreProfilePage({
    required this.store,
    super.key,
    this.repository,
    this.isOwnerMode = false,
    this.onEditProfile,
    this.urlLauncher,
  });

  final StoreProfile store;
  final StoreManagementRepository? repository;

  /// Quando verdadeiro, exibe controles de edição (modo lojista).
  final bool isOwnerMode;

  /// Callback chamado ao tocar "Editar vitrine" no modo lojista.
  final VoidCallback? onEditProfile;

  /// Injeção opcional para abrir URLs externas (Google Maps / Waze) em testes.
  final Future<bool> Function(Uri uri)? urlLauncher;

  @override
  State<StoreProfilePage> createState() => _StoreProfilePageState();
}

class _StoreProfilePageState extends State<StoreProfilePage> {
  int _selectedTabIndex = 0;
  bool _isFollowing = false;
  String _selectedCategory = 'Todas';
  String _searchQuery = '';
  int _sortIndex = 0;

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  StoreManagementRepository? _repository;
  Stream<List<Product>>? _storeProductsStream;
  late StoreProfile _currentStore;
  StreamSubscription<StoreAccountProfile?>? _profileSubscription;

  static const _sortOptions = ['Popularidade', 'Menor preço', 'Mais recentes'];

  String get _currentSortLabel => _sortOptions[_sortIndex];

  Future<void> _openStoreChat() async {
    final storeOwnerUid = _currentStore.ownerUid.trim();
    if (storeOwnerUid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Esta loja ainda não habilitou o chat privado.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (Firebase.apps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chat disponível com conexão ativa ao Firebase.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Entre na sua conta para conversar com esta loja.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (currentUser.uid == storeOwnerUid) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ConversationsListPage(
            currentUid: currentUser.uid,
            currentUserName: currentUser.displayName ?? _currentStore.name,
            currentUserRole: 'advertiser',
          ),
        ),
      );
      return;
    }

    try {
      final repo = ChatRepository();
      final conversation = await repo.getOrCreateConversation(
        customerUid: currentUser.uid,
        customerName: currentUser.displayName ?? 'Cliente eTem',
        storeOwnerUid: storeOwnerUid,
        storeName: _currentStore.name,
        storeLogoUrl: _currentStore.logoUrl,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChatRoomPage(
            conversation: conversation,
            currentUid: currentUser.uid,
            currentUserName: currentUser.displayName ?? 'Cliente eTem',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível abrir o chat: $e')),
      );
    }
  }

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
        // Firebase não inicializado em testes ou ambiente offline.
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
                setState(() => _applyAccountProfile(profile));
              }
            });
      } catch (_) {}
    }
  }

  void _applyAccountProfile(StoreAccountProfile profile) {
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
  }

  @override
  void dispose() {
    _profileSubscription?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _reloadStoreProfile() async {
    if (_repository == null || _currentStore.ownerUid.isEmpty) return;
    try {
      final updated = await _repository!.getProfile(_currentStore.ownerUid);
      if (updated != null && mounted) {
        setState(() => _applyAccountProfile(updated));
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

  void _openNavigationOptions() {
    showStoreNavigationSheet(
      context,
      store: _currentStore,
      urlLauncher: widget.urlLauncher,
    );
  }

  void _jumpToCategoriesAndSearch() {
    setState(() => _selectedTabIndex = 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocusNode.requestFocus();
    });
  }

  Future<void> _shareStore() async {
    final address = StoreExternalNavigation.formattedAddress(_currentStore);
    await Clipboard.setData(
      ClipboardData(text: '${_currentStore.name} no eTem — $address'),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Link e endereço da loja copiados!'),
        behavior: SnackBarBehavior.floating,
      ),
    );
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
              ? 'Você agora segue ${_currentStore.name} e receberá novidades!'
              : 'Você deixou de seguir ${_currentStore.name}.',
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: AppColors.darkTeal,
      ),
    );
  }

  StoreAccountProfile _toAccountProfile({
    String? logoUrl,
    String? coverPhotoUrl,
    String? imageKind,
  }) => StoreAccountProfile(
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
    logoUrl: logoUrl ?? _currentStore.logoUrl,
    coverPhotoUrl: coverPhotoUrl ?? _currentStore.coverPhotoUrl,
    imageKind: imageKind ?? _currentStore.imageKind,
    primaryColorValue: _currentStore.primaryColorValue,
    secondaryColorValue: _currentStore.secondaryColorValue,
    bannerTitle: _currentStore.bannerTitle,
    bannerDescription: _currentStore.bannerDescription,
    categoryOrder: _currentStore.categoryOrder,
    featuredProductIds: _currentStore.featuredProductIds,
    rating: _currentStore.rating,
    reviewCount: _currentStore.reviewCount,
  );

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
    final tokens = StoreThemeTokens.of(context);
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: tokens.surfaceBg,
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
                    color: tokens.borderColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: tokens.titleColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Upload direto para o Cloudinary:',
                style: TextStyle(fontSize: 12, color: tokens.mutedColor),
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
                title: Text(
                  'Escolher da Galeria',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: tokens.titleColor,
                  ),
                ),
                subtitle: Text(
                  'Fotos salvas no seu aparelho',
                  style: TextStyle(color: tokens.mutedColor),
                ),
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
                title: Text(
                  'Tirar Foto com a Câmera',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: tokens.titleColor,
                  ),
                ),
                subtitle: Text(
                  'Tirar foto na hora',
                  style: TextStyle(color: tokens.mutedColor),
                ),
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
                title: Text(
                  'Minhas Fotos no Cloudinary',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: tokens.titleColor,
                  ),
                ),
                subtitle: Text(
                  'Escolher foto enviada anteriormente',
                  style: TextStyle(color: tokens.mutedColor),
                ),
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
            _toAccountProfile(logoUrl: newUrl, imageKind: 'logo');
        await _repository!.saveProfile(
          ownerUid: _currentStore.ownerUid,
          profile: profileToSave,
        );
      } catch (_) {}
    }
  }

  Future<void> _changeStoreCover() async {
    final newUrl = await _pickImageSource(
      title: 'Capa ou Fachada da Loja',
      folder: 'etem/capas/${_currentStore.ownerUid}',
      assetType: 'perfil',
    );
    if (newUrl == null || newUrl.isEmpty) return;

    setState(() {
      _currentStore = _currentStore.copyWith(coverPhotoUrl: newUrl);
    });

    if (_repository != null && _currentStore.ownerUid.isNotEmpty) {
      try {
        final existing = await _repository!.getProfile(_currentStore.ownerUid);
        final profileToSave =
            existing?.copyWith(coverPhotoUrl: newUrl) ??
            _toAccountProfile(coverPhotoUrl: newUrl);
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
    if (newUrl == null || newUrl.isEmpty || _repository == null) return;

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
    if (list.contains(productId)) {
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
    final tokens = StoreThemeTokens.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: tokens.surfaceBg,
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
                    color: tokens.borderColor,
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
                      color: tokens.surfaceMuted,
                      child: product.imageUrl.isNotEmpty
                          ? Image.network(product.imageUrl, fit: BoxFit.cover)
                          : Icon(
                              Icons.shopping_bag_outlined,
                              color: tokens.mutedColor,
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: tokens.titleColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          product.price,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: tokens.brandGreenText,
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
                    color: tokens.softGreenBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.add_a_photo_outlined,
                    color: tokens.brandGreenText,
                  ),
                ),
                title: Text(
                  'Trocar Foto no Cloudinary',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: tokens.titleColor,
                  ),
                ),
                subtitle: Text(
                  'Envie foto direto da galeria ou câmera',
                  style: TextStyle(color: tokens.mutedColor),
                ),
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
                    color: const Color(0xFF0284C7).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.edit_outlined,
                    color: Color(0xFF0284C7),
                  ),
                ),
                title: Text(
                  'Editar Dados do Produto',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: tokens.titleColor,
                  ),
                ),
                subtitle: Text(
                  'Nome, categoria, preço e detalhes',
                  style: TextStyle(color: tokens.mutedColor),
                ),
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
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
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
                      : 'Colocar em Destaque',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: tokens.titleColor,
                  ),
                ),
                subtitle: Text(
                  'Exibir na aba Produtos em destaque',
                  style: TextStyle(color: tokens.mutedColor),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _toggleProductFeatured(product.id);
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
    final price = TextEditingController(
      text: product?.price.replaceAll('R\$', '').trim() ?? '',
    );
    final oldPrice = TextEditingController(
      text: product?.oldPrice.replaceAll('R\$', '').trim() ?? '',
    );
    final imageUrl = TextEditingController(text: product?.imageUrl ?? '');
    final formKey = GlobalKey<FormState>();

    final updatedProduct = await showDialog<Product>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          product == null ? 'Publicar Novo Produto' : 'Editar Produto',
        ),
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
                    decoration: const InputDecoration(
                      labelText: 'Nome do produto',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Campo obrigatório' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: category,
                    decoration: const InputDecoration(
                      labelText: 'Categoria (ex: Calçados, Roupas)',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Campo obrigatório' : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: price,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Preço (ex: 49,90)',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Obrigatório'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: oldPrice,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Preço Antigo',
                            border: OutlineInputBorder(),
                          ),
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
              final cleanOldPrice = oldPrice.text
                  .trim()
                  .replaceAll('R\$', '')
                  .trim();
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
      ),
    );

    if (updatedProduct == null || _repository == null) return;
    try {
      await _repository!.saveProduct(updatedProduct, productId: product?.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              product == null ? 'Produto publicado!' : 'Produto salvo!',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao salvar produto: $e')));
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
    final tokens = StoreThemeTokens.of(context);
    return StatefulBuilder(
      builder: (context, setFieldState) {
        var isUploading = false;

        return AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final hasImage = controller.text.trim().isNotEmpty;

            Future<void> pickFrom(ImageSource source) async {
              setFieldState(() => isUploading = true);
              final url = await _uploadImageToCloudinary(
                context: context,
                folder: folder,
                assetType: assetType,
                source: source,
              );
              if (url != null) controller.text = url;
              setFieldState(() => isUploading = false);
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: tokens.titleColor,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tokens.surfaceMuted,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: hasImage ? tokens.brandGreen : tokens.borderColor,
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
                                  color: tokens.borderColor,
                                  alignment: Alignment.center,
                                  child: Icon(
                                    Icons.broken_image_rounded,
                                    color: tokens.mutedColor,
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
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (isUploading)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Enviando para o Cloudinary...',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.brandGreenText,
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
                                icon: const Icon(
                                  Icons.photo_library_outlined,
                                  size: 16,
                                ),
                                label: Text(
                                  hasImage ? 'Trocar Foto' : 'Galeria',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => pickFrom(ImageSource.camera),
                                icon: const Icon(
                                  Icons.photo_camera_outlined,
                                  size: 16,
                                ),
                                label: const Text(
                                  'Câmera',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton.outlined(
                              tooltip: 'Minhas Fotos no Cloudinary',
                              icon: const Icon(
                                Icons.cloud_queue_rounded,
                                size: 19,
                              ),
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
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (saved == true &&
        _repository != null &&
        _currentStore.ownerUid.isNotEmpty) {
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

  Future<void> _openRateStoreSheet() async {
    var selectedStars = 5;
    final commentController = TextEditingController();
    final tokens = StoreThemeTokens.of(context);

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.surfaceBg,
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
                    color: tokens.borderColor,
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
                  color: tokens.titleColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Toque nas estrelas para registrar sua experiência.',
                style: TextStyle(fontSize: 12.5, color: tokens.mutedColor),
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
                      filled ? Icons.star_rounded : Icons.star_border_rounded,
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
                style: TextStyle(color: tokens.titleColor),
                decoration: InputDecoration(
                  hintText:
                      'Conte como foi seu atendimento ou compra (opcional)',
                  hintStyle: TextStyle(color: tokens.mutedColor, fontSize: 13),
                  filled: true,
                  fillColor: tokens.surfaceMuted,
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
                  backgroundColor: tokens.brandGreen,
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
          'Obrigado! Avaliação enviada para ${_currentStore.name}.',
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.darkTeal,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = _currentStore;
    final tokens = StoreThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            if (widget.isOwnerMode)
              Material(
                color: tokens.isDark
                    ? const Color(0xFF0A3A38)
                    : AppColors.darkTeal,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.storefront_rounded,
                        color: AppColors.primaryGreen,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Visualização do Perfil (Modo Lojista)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Barra de navegação superior fixa e compacta (Voltar, Título, Pesquisar, Compartilhar)
            Container(
              decoration: BoxDecoration(
                color: tokens.surfaceBg,
                border: Border(bottom: BorderSide(color: tokens.dividerColor)),
              ),
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Voltar',
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 20,
                    ),
                    color: tokens.titleColor,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Text(
                      'Perfil da loja',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: tokens.titleColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.search_rounded, size: 22),
                    color: tokens.titleColor,
                    tooltip: 'Pesquisar produtos e categorias',
                    onPressed: _jumpToCategoriesAndSearch,
                  ),
                  IconButton(
                    icon: const Icon(Icons.share_outlined, size: 20),
                    color: tokens.titleColor,
                    tooltip: 'Compartilhar loja',
                    onPressed: _shareStore,
                  ),
                  if (widget.isOwnerMode)
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      color: tokens.brandGreenText,
                      tooltip: 'Editar loja',
                      onPressed: _openStoreManagement,
                    ),
                ],
              ),
            ),

            // Conteúdo rolável único: Cabeçalho da loja + Abas + Grade
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: tokens.surfaceBg,
                        border: Border(
                          bottom: BorderSide(color: tokens.dividerColor),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: tokens.shadowColor,
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [

                  // Banner / imagem principal retangular no topo
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                    child: InkWell(
                      onTap: widget.isOwnerMode ? _changeStoreCover : null,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: double.infinity,
                        height: 108,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: tokens.surfaceMuted,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: tokens.borderColor),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            StoreCardVisual(store: store),
                            if (store.coverPhotoUrl.trim().isNotEmpty)
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      Colors.black.withValues(alpha: 0.22),
                                    ],
                                  ),
                                ),
                              ),
                            if (widget.isOwnerMode)
                              Positioned(
                                bottom: 8,
                                right: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tokens.brandGreen,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.camera_alt_rounded,
                                        size: 12,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Alterar capa',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Identificação da loja: Logo quadrada (sem recorte redondo) + Nome + Avaliação + Localização clicável
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Logo em moldura quadrada/retangular discreta (sem círculo)
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                InkWell(
                                  onTap: widget.isOwnerMode
                                      ? _changeStoreLogo
                                      : null,
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    width: 56,
                                    height: 56,
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: tokens.isDark
                                          ? const Color(0xFFF4F7F6)
                                          : tokens.surfaceMuted,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: tokens.borderColor,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: store.logoUrl.trim().isNotEmpty
                                        ? Image.network(
                                            store.logoUrl.trim(),
                                            fit: BoxFit.contain,
                                            errorBuilder: (_, _, _) => Icon(
                                              Icons.storefront_rounded,
                                              color: tokens.brandGreen,
                                              size: 26,
                                            ),
                                          )
                                        : Icon(
                                            Icons.storefront_rounded,
                                            color: tokens.brandGreen,
                                            size: 26,
                                          ),
                                  ),
                                ),
                                if (widget.isOwnerMode)
                                  Positioned(
                                    bottom: -3,
                                    right: -3,
                                    child: GestureDetector(
                                      onTap: _changeStoreLogo,
                                      child: Container(
                                        padding: const EdgeInsets.all(3.5),
                                        decoration: BoxDecoration(
                                          color: tokens.brandGreen,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 1.2,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.edit_rounded,
                                          size: 10,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(width: 12),

                            // Nome comercial + localização clicável + avaliação
                            Expanded(
                              child: ValueListenableBuilder<Map<String, StoreRatingSummary>>(
                                valueListenable:
                                    StoreReviewsStore.ratingsNotifier,
                                builder: (context, _, _) {
                                  final summary = StoreReviewsStore.summaryFor(
                                    store,
                                  );
                                  final locationSummary = [
                                    if (store.address.trim().isNotEmpty)
                                      store.address.trim()
                                    else if (store.neighborhood
                                        .trim()
                                        .isNotEmpty)
                                      store.neighborhood.trim(),
                                    if (store.city.trim().isNotEmpty)
                                      store.city.trim(),
                                  ].join(', ');
                                  final locationWithDist = store.hasDistance
                                      ? '${locationSummary.isEmpty ? "Localização" : locationSummary} · ${store.distanceInKm.toStringAsFixed(1)} km'
                                      : locationSummary;

                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              store.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w800,
                                                color: tokens.titleColor,
                                                letterSpacing: -0.3,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          InkWell(
                                            onTap: widget.isOwnerMode
                                                ? () => setState(
                                                    () => _selectedTabIndex = 2,
                                                  )
                                                : _openRateStoreSheet,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3.5,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: const Color(
                                                  0xFFF59E0B,
                                                ).withValues(alpha: 0.14),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                border: Border.all(
                                                  color: const Color(
                                                    0xFFF59E0B,
                                                  ).withValues(alpha: 0.40),
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(
                                                    Icons.star_rounded,
                                                    size: 13.5,
                                                    color: Color(0xFFF59E0B),
                                                  ),
                                                  const SizedBox(width: 3),
                                                  Text(
                                                    summary.reviewCount > 0
                                                        ? '${summary.rating.toStringAsFixed(1)} (${summary.reviewCount})'
                                                        : 'Nova',
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: tokens.titleColor,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      InkWell(
                                        onTap: _openNavigationOptions,
                                        borderRadius: BorderRadius.circular(8),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 2,
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.location_on_rounded,
                                                size: 14,
                                                color: tokens.brandGreenText,
                                              ),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  locationWithDist.isEmpty
                                                      ? 'Ver localização e rota'
                                                      : locationWithDist,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: tokens.mutedColor,
                                                    decoration: TextDecoration
                                                        .underline,
                                                    decorationColor: tokens
                                                        .mutedColor
                                                        .withValues(alpha: 0.4),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Icon(
                                                Icons.open_in_new_rounded,
                                                size: 12,
                                                color: tokens.brandGreenText,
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

                        if (store.description.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            store.description.trim(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.mutedColor,
                              height: 1.35,
                            ),
                          ),
                        ],

                        const SizedBox(height: 10),

                        // Botões de ação compactos (Avaliar, Conversar, Seguir / Mensagens, Editar)
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (!widget.isOwnerMode) ...[
                              _ActionPillButton(
                                tokens: tokens,
                                icon: Icons.star_outline_rounded,
                                label: 'Avaliar',
                                iconColor: const Color(0xFFF59E0B),
                                onTap: _openRateStoreSheet,
                              ),
                              _ActionPillButton(
                                tokens: tokens,
                                icon: Icons.chat_bubble_outline_rounded,
                                label: 'Conversar',
                                onTap: _openStoreChat,
                              ),
                              _ActionPillButton(
                                tokens: tokens,
                                icon: _isFollowing
                                    ? Icons.check_rounded
                                    : Icons.add_rounded,
                                label: _isFollowing ? 'Seguindo' : 'Seguir',
                                highlighted: true,
                                active: _isFollowing,
                                onTap: _toggleFollow,
                              ),
                            ] else ...[
                              _ActionPillButton(
                                tokens: tokens,
                                icon: Icons.chat_bubble_outline_rounded,
                                label: 'Mensagens',
                                onTap: _openStoreChat,
                              ),
                              _ActionPillButton(
                                tokens: tokens,
                                icon: Icons.edit_outlined,
                                label: 'Editar vitrine',
                                highlighted: true,
                                active: true,
                                onTap: _openStoreManagement,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  // 3 Abas Principais
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: _tabButton(
                            tokens: tokens,
                            label: 'Destaques',
                            tabIndex: 0,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 16,
                          color: tokens.dividerColor,
                          margin: const EdgeInsets.only(bottom: 10),
                        ),
                        Expanded(
                          child: _tabButton(
                            tokens: tokens,
                            label: 'Categorias',
                            tabIndex: 1,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 16,
                          color: tokens.dividerColor,
                          margin: const EdgeInsets.only(bottom: 10),
                        ),
                        Expanded(
                          child: _tabButton(
                            tokens: tokens,
                            label: 'Sobre a Loja',
                            tabIndex: 2,
                          ),
                        ),
                      ],
                    ),
                  ),
                        ],
                      ),
                    ),

                    // Conteúdo da aba selecionada
                    _buildStoreTabs(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabButton({
    required StoreThemeTokens tokens,
    required String label,
    required int tabIndex,
  }) {
    final isSelected = _selectedTabIndex == tabIndex;
    return InkWell(
      onTap: () => setState(() => _selectedTabIndex = tabIndex),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8, top: 4),
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected
                        ? tokens.brandGreenText
                        : tokens.mutedColor,
                  ),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 3,
                width: isSelected ? 52 : 0,
                decoration: BoxDecoration(
                  color: tokens.brandGreen,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ],
          ),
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

  Widget _storeTabs(List<Product> products) {
    final tokens = StoreThemeTokens.of(context);
    return switch (_selectedTabIndex) {
      0 => StoreFeaturedProductsTab(
        store: _currentStore,
        allProducts: products,
        tokens: tokens,
        isOwnerMode: widget.isOwnerMode,
        onViewAllProducts: () => setState(() {
          _selectedCategory = 'Todas';
          _selectedTabIndex = 1;
        }),
        onManageFeatured: widget.isOwnerMode ? _openStoreManagement : null,
        onOwnerProductTap: _openProductActions,
        onQuickUploadPhoto: _quickUploadProductImage,
      ),
      1 => StoreCategoriesTab(
        store: _currentStore,
        products: products,
        tokens: tokens,
        selectedCategory: _selectedCategory,
        searchQuery: _searchQuery,
        sortIndex: _sortIndex,
        sortLabel: _currentSortLabel,
        searchController: _searchController,
        searchFocusNode: _searchFocusNode,
        isOwnerMode: widget.isOwnerMode,
        onSelectCategory: (cat) => setState(() => _selectedCategory = cat),
        onSearchChanged: (value) => setState(() => _searchQuery = value),
        onClearFilters: () => setState(() {
          _searchQuery = '';
          _selectedCategory = 'Todas';
        }),
        onCycleSort: _cycleSort,
        onAddProduct: widget.isOwnerMode ? () => _openProductEditor(null) : null,
        onOwnerProductTap: _openProductActions,
        onQuickUploadPhoto: _quickUploadProductImage,
      ),
      _ => StoreAboutReviewsTab(
        store: _currentStore,
        tokens: tokens,
        isOwnerMode: widget.isOwnerMode,
        onTapNavigate: _openNavigationOptions,
        onOpenRateSheet: _openRateStoreSheet,
        onEditStory: widget.isOwnerMode ? _openStoreStoryEditor : null,
        onManageDirectors: widget.isOwnerMode ? _openStoreManagement : null,
        onChangeDirectorPhoto: widget.isOwnerMode ? _changeDirectorPhoto : null,
      ),
    };
  }
}

class _ActionPillButton extends StatelessWidget {
  const _ActionPillButton({
    required this.tokens,
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
    this.highlighted = false,
    this.active = false,
  });

  final StoreThemeTokens tokens;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;
  final bool highlighted;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final bgColor = highlighted && active
        ? tokens.brandGreen
        : (highlighted ? tokens.softGreenBg : tokens.surfaceMuted);
    final fgColor = highlighted && active
        ? Colors.white
        : (highlighted ? tokens.brandGreenText : tokens.titleColor);
    final borderColor = highlighted
        ? tokens.brandGreen.withValues(alpha: active ? 1 : 0.45)
        : tokens.borderColor;

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14.5, color: iconColor ?? fgColor),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: fgColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
