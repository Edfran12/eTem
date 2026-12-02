import 'package:flutter/material.dart';

import '../../../product_search/domain/entities/store_profile.dart';
import '../../../product_search/presentation/pages/store_profile_page.dart';
import '../../data/repositories/store_repository.dart';
import '../../domain/entities/store_account_profile.dart';
import 'store_management_page.dart';

class StorefrontPreviewPage extends StatefulWidget {
  const StorefrontPreviewPage({
    required this.ownerUid,
    required this.accountName,
    super.key,
    this.repository,
    this.embeddedInTab = false,
    this.onOpenMenu,
  });

  final String ownerUid;
  final String accountName;
  final StoreManagementRepository? repository;
  final bool embeddedInTab;
  final VoidCallback? onOpenMenu;

  @override
  State<StorefrontPreviewPage> createState() => _StorefrontPreviewPageState();
}

class _StorefrontPreviewPageState extends State<StorefrontPreviewPage> {
  StoreManagementRepository? _repository;
  late Stream<StoreAccountProfile?> _profileStream;

  @override
  void initState() {
    super.initState();
    try {
      _repository = widget.repository ?? StoreRepository();
      _profileStream = _repository!.watchProfile(widget.ownerUid);
    } catch (_) {
      _repository = null;
      _profileStream = Stream<StoreAccountProfile?>.value(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<StoreAccountProfile?>(
      stream: _profileStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Vitrine da loja')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Não foi possível carregar o perfil da loja.'),
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => setState(
                        () => _profileStream =
                            _repository?.watchProfile(widget.ownerUid) ??
                            Stream<StoreAccountProfile?>.value(null),
                      ),
                      child: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        if (!snapshot.hasData &&
            snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final profile =
            snapshot.data ??
            StoreAccountProfile(
              name: widget.accountName.trim().isEmpty
                  ? 'Minha loja'
                  : widget.accountName.trim(),
            );
        return StoreProfilePage(
          repository: _repository,
          isOwnerMode: true,
          showBackButton: !widget.embeddedInTab,
          onOpenMenu: widget.onOpenMenu,
          onEditProfile: () async {
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => StoreManagementPage(
                  ownerUid: widget.ownerUid,
                  accountName: widget.accountName,
                  repository: _repository,
                ),
              ),
            );
          },
          onPublishProduct: () async {
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => StoreManagementPage(
                  ownerUid: widget.ownerUid,
                  accountName: widget.accountName,
                  repository: _repository,
                  openPublishOnStart: true,
                ),
              ),
            );
          },
          store: StoreProfile(
            name: profile.name,
            products: const [],
            neighborhood: profile.neighborhood,
            city: profile.city,
            distanceInKm: 0,
            hasDistance: false,
            description: profile.description,
            storeStory: profile.storeStory,
            phone: profile.phone,
            address: profile.address,
            postalCode: profile.postalCode,
            latitude: profile.latitude,
            longitude: profile.longitude,
            rating: profile.rating,
            reviewCount: profile.reviewCount,
            logoUrl: profile.logoUrl,
            coverPhotoUrl: profile.coverPhotoUrl,
            imageKind: profile.imageKind,
            ownerUid: widget.ownerUid,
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
          ),
        );
      },
    );
  }
}
