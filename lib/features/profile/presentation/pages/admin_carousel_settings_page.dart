import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../authentication/data/auth_gateway.dart';
import '../../../media/presentation/widgets/media_gallery_dialog.dart';
import '../../../product_search/data/datasources/demo_products.dart';
import '../../../product_search/data/datasources/promo_banner_settings_store.dart';
import '../../../product_search/presentation/widgets/promo_banner_data.dart';

class AdminCarouselSettingsPage extends StatefulWidget {
  const AdminCarouselSettingsPage({
    super.key,
    this.ownerUid,
    this.isAdmin = false,
    this.authGateway,
  });

  final String? ownerUid;
  final bool isAdmin;
  final AuthGateway? authGateway;

  @override
  State<AdminCarouselSettingsPage> createState() =>
      _AdminCarouselSettingsPageState();
}

class _AdminCarouselSettingsPageState extends State<AdminCarouselSettingsPage> {
  static const _colorPalette = [
    Color(0xFF173738),
    Color(0xFF0F5A47),
    Color(0xFF1A8C6E),
    Color(0xFF203A43),
    Color(0xFF2855A6),
    Color(0xFF7B3F91),
    Color(0xFFB34C39),
    Color(0xFFC17A16),
    Color(0xFF1F2937),
    Color(0xFF000000),
  ];

  PromoBannerSettings _settings = PromoBannerSettings.defaults();
  PromoBannerSettings _savedSettings = PromoBannerSettings.defaults();
  Object? _loadError;
  Object? _saveError;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _ownerUid;
  String _searchQuery = '';

  bool get _hasChanges => !_sameSettings(_settings, _savedSettings);

  List<String> get _productCategories => [
    'Todos',
    ...demoProducts.map((product) => product.category).toSet().toList()..sort(),
  ];

  List<String> get _storeNames =>
      demoProducts.map((product) => product.store).toSet().toList()..sort();

  @override
  void initState() {
    super.initState();
    _ownerUid = widget.ownerUid ?? widget.authGateway?.currentUid;
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      if (_ownerUid != null) {
        await PromoBannerSettingsStore.loadOwner(_ownerUid!);
      } else {
        await PromoBannerSettingsStore.load();
      }
      if (!mounted) return;
      final settings = PromoBannerSettingsStore.settings.value;
      setState(() {
        _settings = settings;
        _savedSettings = settings;
        _loadError = null;
        _isLoading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _isLoading = false;
      });
    }
  }

  List<PromoBannerItem> get _customBannerItems => _settings.customBanners
      .map(
        (banner) => PromoBannerItem(
          id: banner.id,
          title: banner.title,
          description: banner.description,
          badge: banner.badge,
          icon: Icons.campaign_outlined,
          gradientColors: [
            Color(_settings.colorFor(banner.id)),
            Color(_settings.colorFor(banner.id)),
          ],
          accentColor: Colors.white,
        ),
      )
      .toList();

  Future<String?> _pickImage() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 70,
      );
      if (file == null) return null;

      final bytes = await file.readAsBytes();
      if (bytes.length > PromoBannerSettings.maximumStoredImageBytes) {
        _showMessage(
          'A imagem ficou muito grande. Escolha uma imagem menor que 700 KB.',
        );
        return null;
      }
      return base64Encode(bytes);
    } on Object catch (error) {
      _showMessage('Não foi possível abrir a imagem: $error');
      return null;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _setBannerImage(String bannerId) async {
    final image = await _pickImage();
    if (!mounted || image == null) return;
    try {
      final imageUrls = Map<String, String>.of(_settings.imageUrls)
        ..remove(bannerId);
      setState(() {
        _settings = _settings.copyWith(
          imageData: {..._settings.imageData, bannerId: image},
          imageUrls: imageUrls,
        );
        _saveError = null;
      });
    } on FormatException catch (error) {
      _showMessage(error.message);
    }
  }

  Future<void> _setStoreLogoImage(String bannerId) async {
    final image = await _pickImage();
    if (!mounted || image == null) return;
    try {
      final logoUrls = Map<String, String>.of(_settings.storeLogoUrls)
        ..remove(bannerId);
      setState(() {
        _settings = _settings.copyWith(
          storeLogoData: {..._settings.storeLogoData, bannerId: image},
          storeLogoUrls: logoUrls,
        );
        _saveError = null;
      });
    } on FormatException catch (error) {
      _showMessage(error.message);
    }
  }

  Future<void> _pickStoreLogoFromGallery(String bannerId) async {
    final uid = _ownerUid ?? widget.authGateway?.currentUid;
    if (uid == null) {
      _showMessage('Faça login para acessar a galeria de mídia.');
      return;
    }

    final selectedUrl = await MediaGalleryDialog.show(
      context,
      userId: uid,
      isAdmin: widget.isAdmin,
      initialType: 'perfil',
    );
    if (!mounted || selectedUrl == null) return;

    final logoData = Map<String, String>.of(_settings.storeLogoData)
      ..remove(bannerId);
    setState(() {
      _settings = _settings.copyWith(
        storeLogoData: logoData,
        storeLogoUrls: {..._settings.storeLogoUrls, bannerId: selectedUrl},
      );
      _saveError = null;
    });
  }

  void _removeStoreLogo(String bannerId) {
    final logoData = Map<String, String>.of(_settings.storeLogoData)
      ..remove(bannerId);
    final logoUrls = Map<String, String>.of(_settings.storeLogoUrls)
      ..remove(bannerId);
    setState(() {
      _settings = _settings.copyWith(
        storeLogoData: logoData,
        storeLogoUrls: logoUrls,
      );
    });
  }

  Future<void> _pickFromGallery(String bannerId) async {
    final uid = _ownerUid ?? widget.authGateway?.currentUid;
    if (uid == null) {
      _showMessage('Faça login para acessar a galeria de mídia.');
      return;
    }

    final selectedUrl = await MediaGalleryDialog.show(
      context,
      userId: uid,
      isAdmin: widget.isAdmin,
      initialType: 'all',
    );

    if (!mounted || selectedUrl == null) return;

    final imageData = Map<String, String>.of(_settings.imageData)
      ..remove(bannerId);
    final imageUrls = Map<String, String>.of(_settings.imageUrls)
      ..[bannerId] = selectedUrl;

    setState(() {
      _settings = _settings.copyWith(
        imageData: imageData,
        imageUrls: imageUrls,
      );
      _saveError = null;
    });
  }

  Future<void> _addImageFromGallery() async {
    final uid = _ownerUid ?? widget.authGateway?.currentUid;
    if (uid == null) {
      _showMessage('Faça login para acessar a galeria de mídia.');
      return;
    }

    final selectedUrl = await MediaGalleryDialog.show(
      context,
      userId: uid,
      isAdmin: widget.isAdmin,
      initialType: 'all',
    );

    if (!mounted || selectedUrl == null) return;

    final id =
        'ad_${_ownerUid ?? 'local'}_${DateTime.now().microsecondsSinceEpoch}';
    final ad = CustomPromoBanner(
      id: id,
      title: 'Nova propaganda',
      description: '',
      badge: 'PROPAGANDA',
    );

    setState(() {
      _settings = _settings.copyWith(
        customBanners: [..._settings.customBanners, ad],
        enabledBannerIds: {..._settings.enabledBannerIds, id},
        durationsSeconds: {..._settings.durationsSeconds, id: 5},
        backgroundColorsArgb: {
          ..._settings.backgroundColorsArgb,
          id: _colorPalette.first.toARGB32(),
        },
        imageUrls: {..._settings.imageUrls, id: selectedUrl},
        imageOnlyBannerIds: {..._settings.imageOnlyBannerIds, id},
        actionLabels: {..._settings.actionLabels, id: 'Confira agora'},
        productCategories: {
          ..._settings.productCategories,
          id: demoProducts.first.category,
        },
        imageFitModes: {..._settings.imageFitModes, id: 'cover'},
        clientStoreNames: {
          ..._settings.clientStoreNames,
          id: demoProducts.first.store,
        },
        prioritySlots: {
          ..._settings.prioritySlots,
          id:
              _settings.prioritySlots.values.fold<int>(
                0,
                (highest, slot) => slot > highest ? slot : highest,
              ) +
              1,
        },
        targetCities: {..._settings.targetCities, id: 'Todas'},
      );
      _saveError = null;
    });
  }

  Future<void> _addImageAdvertisement() async {
    final image = await _pickImage();
    if (!mounted || image == null) return;
    final id = 'ad_${DateTime.now().microsecondsSinceEpoch}';
    final ad = CustomPromoBanner(
      id: id,
      title: 'Nova propaganda',
      description: '',
      badge: 'PROPAGANDA',
    );

    try {
      setState(() {
        _settings = _settings.copyWith(
          customBanners: [..._settings.customBanners, ad],
          enabledBannerIds: {..._settings.enabledBannerIds, id},
          durationsSeconds: {..._settings.durationsSeconds, id: 5},
          backgroundColorsArgb: {
            ..._settings.backgroundColorsArgb,
            id: _colorPalette.first.toARGB32(),
          },
          imageData: {..._settings.imageData, id: image},
          imageOnlyBannerIds: {..._settings.imageOnlyBannerIds, id},
          actionLabels: {..._settings.actionLabels, id: 'Confira agora'},
          productCategories: {
            ..._settings.productCategories,
            id: demoProducts.first.category,
          },
          imageFitModes: {..._settings.imageFitModes, id: 'cover'},
          clientStoreNames: {
            ..._settings.clientStoreNames,
            id: demoProducts.first.store,
          },
          prioritySlots: {
            ..._settings.prioritySlots,
            id: _settings.customBanners.length + 4,
          },
          targetCities: {..._settings.targetCities, id: 'Todas'},
        );
        _saveError = null;
      });
    } on FormatException catch (error) {
      _showMessage(error.message);
    }
  }

  void _removeImage(String bannerId) {
    final images = Map<String, String>.of(_settings.imageData)
      ..remove(bannerId);
    final imageUrls = Map<String, String>.of(_settings.imageUrls)
      ..remove(bannerId);
    final imageOnly = Set<String>.of(_settings.imageOnlyBannerIds)
      ..remove(bannerId);
    setState(() {
      _settings = _settings.copyWith(
        imageData: images,
        imageUrls: imageUrls,
        imageOnlyBannerIds: imageOnly,
      );
    });
  }

  void _setImageOnly(String bannerId, bool value) {
    final imageOnly = Set<String>.of(_settings.imageOnlyBannerIds);
    if (value) {
      imageOnly.add(bannerId);
    } else {
      imageOnly.remove(bannerId);
    }
    setState(() {
      _settings = _settings.copyWith(imageOnlyBannerIds: imageOnly);
    });
  }

  void _setBannerColor(String bannerId, Color color) {
    setState(() {
      _settings = _settings.copyWith(
        backgroundColorsArgb: {
          ..._settings.backgroundColorsArgb,
          bannerId: color.toARGB32(),
        },
      );
    });
  }

  void _setCustomColor(String bannerId, String value) {
    final hex = value.trim().replaceFirst('#', '');
    if (hex.length != 6 || int.tryParse(hex, radix: 16) == null) {
      _showMessage('Informe a cor no formato #RRGGBB.');
      return;
    }
    _setBannerColor(bannerId, Color(0xFF000000 | int.parse(hex, radix: 16)));
  }

  void _setActionLabel(String bannerId, String label) {
    final trimmedLabel = label.trim();
    if (trimmedLabel.isEmpty) return;
    setState(() {
      _settings = _settings.copyWith(
        actionLabels: {..._settings.actionLabels, bannerId: trimmedLabel},
      );
    });
  }

  void _setProductCategory(String bannerId, String category) {
    setState(() {
      _settings = _settings.copyWith(
        productCategories: {..._settings.productCategories, bannerId: category},
      );
    });
  }

  void _setClientStoreName(String bannerId, String storeName) {
    setState(() {
      _settings = _settings.copyWith(
        clientStoreNames: {..._settings.clientStoreNames, bannerId: storeName},
      );
    });
  }

  void _setImageFit(String bannerId, String fit) {
    setState(() {
      _settings = _settings.copyWith(
        imageFitModes: {..._settings.imageFitModes, bannerId: fit},
      );
    });
  }

  void _setText(String bannerId, String field, String value) {
    final target = switch (field) {
      'title' => Map<String, String>.of(_settings.titles),
      'description' => Map<String, String>.of(_settings.descriptions),
      'badge' => Map<String, String>.of(_settings.badges),
      _ => throw ArgumentError.value(field, 'field'),
    };
    target[bannerId] = value;
    setState(() {
      _settings = switch (field) {
        'title' => _settings.copyWith(titles: target),
        'description' => _settings.copyWith(descriptions: target),
        'badge' => _settings.copyWith(badges: target),
        _ => _settings,
      };
    });
  }

  void _setBannerEnabled(String bannerId, bool enabled) {
    final activeIds = Set<String>.of(_settings.enabledBannerIds);
    if (enabled) {
      activeIds.add(bannerId);
    } else {
      if (activeIds.length == 1) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Mantenha pelo menos um card ativo.')),
        );
        return;
      }
      activeIds.remove(bannerId);
    }
    setState(() {
      _settings = _settings.copyWith(enabledBannerIds: activeIds);
      _saveError = null;
    });
  }

  void _setDuration(String bannerId, double seconds) {
    setState(() {
      _settings = _settings.copyWith(
        durationsSeconds: {
          ..._settings.durationsSeconds,
          bannerId: seconds.round(),
        },
      );
      _saveError = null;
    });
  }

  void _removeCustomBanner(String bannerId) {
    setState(() {
      final custom = _settings.customBanners
          .where((banner) => banner.id != bannerId)
          .toList();
      final enabled = Set<String>.of(_settings.enabledBannerIds)
        ..remove(bannerId);
      if (enabled.isEmpty) enabled.add('local');
      final durations = Map<String, int>.of(_settings.durationsSeconds)
        ..remove(bannerId);
      final colors = Map<String, int>.of(_settings.backgroundColorsArgb)
        ..remove(bannerId);
      final images = Map<String, String>.of(_settings.imageData)
        ..remove(bannerId);
      final imageUrls = Map<String, String>.of(_settings.imageUrls)
        ..remove(bannerId);
      final storeLogoData = Map<String, String>.of(_settings.storeLogoData)
        ..remove(bannerId);
      final storeLogoUrls = Map<String, String>.of(_settings.storeLogoUrls)
        ..remove(bannerId);
      final imageOnly = Set<String>.of(_settings.imageOnlyBannerIds)
        ..remove(bannerId);
      final titles = Map<String, String>.of(_settings.titles)..remove(bannerId);
      final descriptions = Map<String, String>.of(_settings.descriptions)
        ..remove(bannerId);
      final badges = Map<String, String>.of(_settings.badges)..remove(bannerId);
      final actionLabels = Map<String, String>.of(_settings.actionLabels)
        ..remove(bannerId);
      final productCategories = Map<String, String>.of(
        _settings.productCategories,
      )..remove(bannerId);
      final imageFitModes = Map<String, String>.of(_settings.imageFitModes)
        ..remove(bannerId);
      _settings = _settings.copyWith(
        customBanners: custom,
        enabledBannerIds: enabled,
        durationsSeconds: durations,
        backgroundColorsArgb: colors,
        imageData: images,
        imageUrls: imageUrls,
        storeLogoData: storeLogoData,
        storeLogoUrls: storeLogoUrls,
        imageOnlyBannerIds: imageOnly,
        titles: titles,
        descriptions: descriptions,
        badges: badges,
        actionLabels: actionLabels,
        productCategories: productCategories,
        imageFitModes: imageFitModes,
      );
    });
  }

  Future<void> _saveSettings() async {
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      await PromoBannerSettingsStore.save(_settings, ownerUid: _ownerUid);
      if (!mounted) return;
      setState(() {
        _savedSettings = _settings;
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Configurações dos cards salvas.')),
      );
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _saveError = error;
        _isSaving = false;
      });
    }
  }

  bool _sameSettings(PromoBannerSettings first, PromoBannerSettings second) {
    if (first.enabledBannerIds.length != second.enabledBannerIds.length ||
        !first.enabledBannerIds.containsAll(second.enabledBannerIds)) {
      return false;
    }
    return _sameMap(first.durationsSeconds, second.durationsSeconds) &&
        _sameMap(first.backgroundColorsArgb, second.backgroundColorsArgb) &&
        _sameMap(first.imageData, second.imageData) &&
        _sameMap(first.imageUrls, second.imageUrls) &&
        _sameMap(first.storeLogoData, second.storeLogoData) &&
        _sameMap(first.storeLogoUrls, second.storeLogoUrls) &&
        _sameMap(first.titles, second.titles) &&
        _sameMap(first.descriptions, second.descriptions) &&
        _sameMap(first.badges, second.badges) &&
        _sameMap(first.actionLabels, second.actionLabels) &&
        _sameMap(first.productCategories, second.productCategories) &&
        _sameMap(first.imageFitModes, second.imageFitModes) &&
        first.imageOnlyBannerIds.length == second.imageOnlyBannerIds.length &&
        first.imageOnlyBannerIds.containsAll(second.imageOnlyBannerIds) &&
        _sameMap(first.clientStoreNames, second.clientStoreNames) &&
        first.customBanners.length == second.customBanners.length &&
        first.customBanners.asMap().entries.every(
          (entry) =>
              entry.value.id == second.customBanners[entry.key].id &&
              entry.value.title == second.customBanners[entry.key].title &&
              entry.value.description ==
                  second.customBanners[entry.key].description &&
              entry.value.badge == second.customBanners[entry.key].badge,
        );
  }

  bool _sameMap<K, V>(Map<K, V> first, Map<K, V> second) {
    if (first.length != second.length) return false;
    return first.entries.every((entry) => second[entry.key] == entry.value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F8),
      appBar: AppBar(
        title: const Text('Cards do carrossel'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? _buildLoadError()
          : _buildSettings(),
    );
  }

  Widget _buildLoadError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Não foi possível carregar as configurações.'),
            const SizedBox(height: 8),
            Text(
              'Detalhes: $_loadError',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF788685)),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _loadError = null;
                });
                _loadSettings();
              },
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettings() {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4D6),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'Modo de demonstração: estas configurações ficam salvas '
                  'somente neste navegador e não substituem autenticação de '
                  'administrador em produção. Fotos: até 700 KB cada e 900 KB '
                  'no total neste navegador.',
                  style: TextStyle(color: AppColors.darkPetrol, fontSize: 13),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Buscar campanhas por cliente ou título',
                  prefixIcon: Icon(Icons.search_rounded),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (value) => setState(() => _searchQuery = value.trim().toLowerCase()),
              ),
              const SizedBox(height: 16),
              for (final banner in _filteredBanners(promoBannerItems)) _buildBannerCard(banner),
              for (final banner in _filteredBanners(_customBannerItems))
                _buildBannerCard(banner, isCustom: true),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _isSaving ? null : _addImageAdvertisement,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('Nova propaganda (Upload)'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isSaving ? null : _addImageFromGallery,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Nova da Galeria'),
                  ),
                ],
              ),
              if (_saveError != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Não foi possível salvar: $_saveError',
                  style: const TextStyle(color: Color(0xFFB3261E)),
                ),
              ],
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isSaving || !_hasChanges ? null : _saveSettings,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Salvar alterações'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<PromoBannerItem> _filteredBanners(List<PromoBannerItem> items) {
    if (_searchQuery.isEmpty) return items;
    return items.where((banner) {
      final client = _settings.clientStoreNameFor(banner.id).trim().toLowerCase();
      final title = _settings.titleFor(banner.id, banner.title).toLowerCase();
      final description = _settings.descriptionFor(banner.id, banner.description).toLowerCase();
      return client.contains(_searchQuery) ||
          title.contains(_searchQuery) ||
          description.contains(_searchQuery);
    }).toList();
  }

  Widget _buildBannerCard(PromoBannerItem banner, {bool isCustom = false}) {
    final enabled = _settings.isEnabled(banner.id);
    final duration = _settings.durationFor(banner.id);
    final image = _settings.imageFor(banner.id);
    final imageUrl = _settings.imageUrlFor(banner.id);
    final hasImage = image != null || imageUrl != null;
    final storeLogo = _settings.storeLogoFor(banner.id);
    final storeLogoUrl = _settings.storeLogoUrlFor(banner.id);
    final title = _settings.titleFor(banner.id, banner.title);
    final description = _settings.descriptionFor(banner.id, banner.description);
    final badge = _settings.badgeFor(banner.id, banner.badge);
    return Card(
      key: ValueKey('client-${banner.id}'),
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE9EFED)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          children: [
            Row(
              children: [
                Icon(banner.icon, color: banner.accentColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.darkPetrol,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        badge,
                        style: const TextStyle(
                          color: Color(0xFF788685),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: enabled,
                  onChanged: _isSaving
                      ? null
                      : (value) => _setBannerEnabled(banner.id, value),
                ),
              ],
            ),
            if (hasImage) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: ColoredBox(
                  color: Color(_settings.colorFor(banner.id)),
                  child: imageUrl != null
                      ? Image.network(
                          imageUrl,
                          width: double.infinity,
                          height: 110,
                          fit: _settings.imageFitFor(banner.id) == 'cover'
                              ? BoxFit.cover
                              : BoxFit.contain,
                          errorBuilder: (_, _, _) => const SizedBox(
                            height: 110,
                            child: Icon(Icons.broken_image_outlined),
                          ),
                        )
                      : Image.memory(
                          base64Decode(image!),
                          width: double.infinity,
                          height: 110,
                          fit: _settings.imageFitFor(banner.id) == 'cover'
                              ? BoxFit.cover
                              : BoxFit.contain,
                        ),
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'cover',
                    label: Text('Preencher banner'),
                    icon: Icon(Icons.crop),
                  ),
                  ButtonSegment(
                    value: 'contain',
                    label: Text('Imagem inteira'),
                    icon: Icon(Icons.fit_screen),
                  ),
                ],
                selected: {_settings.imageFitFor(banner.id)},
                onSelectionChanged: _isSaving
                    ? null
                    : (selection) => _setImageFit(banner.id, selection.first),
              ),
              Text(
                _settings.imageFitFor(banner.id) == 'cover'
                    ? 'A foto ocupa todo o card; pode cortar um pouco as bordas.'
                    : 'A foto aparece inteira; pode deixar faixas livres.',
                style: const TextStyle(color: Color(0xFF788685), fontSize: 11),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: const Color(0xFFD6F5E8),
                  child: ClipOval(
                    child: storeLogoUrl != null
                        ? Image.network(
                            storeLogoUrl,
                            width: 38,
                            height: 38,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.storefront_rounded,
                              color: AppColors.primaryGreen,
                              size: 20,
                            ),
                          )
                        : storeLogo != null
                        ? Image.memory(
                            base64Decode(storeLogo),
                            width: 38,
                            height: 38,
                            fit: BoxFit.cover,
                          )
                        : const Icon(
                            Icons.storefront_rounded,
                            color: AppColors.primaryGreen,
                            size: 20,
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Logo exibido junto ao nome da loja no menu',
                    style: TextStyle(color: Color(0xFF788685), fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton.icon(
                  onPressed: _isSaving
                      ? null
                      : () => _setBannerImage(banner.id),
                  icon: const Icon(Icons.upload_file_outlined, size: 18),
                  label: Text(
                    !hasImage
                        ? 'Imagem do produto'
                        : 'Trocar imagem do produto',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _isSaving
                      ? null
                      : () => _pickFromGallery(banner.id),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Galeria salva'),
                ),
                OutlinedButton.icon(
                  onPressed: _isSaving
                      ? null
                      : () => _setStoreLogoImage(banner.id),
                  icon: const Icon(Icons.storefront_outlined, size: 18),
                  label: Text(
                    storeLogo == null && storeLogoUrl == null
                        ? 'Adicionar logo'
                        : 'Trocar logo',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _isSaving
                      ? null
                      : () => _pickStoreLogoFromGallery(banner.id),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Galeria de perfis'),
                ),
                if (hasImage)
                  TextButton(
                    onPressed: _isSaving ? null : () => _removeImage(banner.id),
                    child: const Text('Remover foto'),
                  ),
                if (storeLogo != null || storeLogoUrl != null)
                  TextButton(
                    onPressed: _isSaving
                        ? null
                        : () => _removeStoreLogo(banner.id),
                    child: const Text('Remover logo'),
                  ),
                if (isCustom)
                  TextButton.icon(
                    onPressed: _isSaving
                        ? null
                        : () => _removeCustomBanner(banner.id),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Excluir propaganda'),
                  ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mostrar somente a imagem'),
              subtitle: const Text('Oculta os textos sobre a foto'),
              value: _settings.isImageOnly(banner.id),
              onChanged: !hasImage || _isSaving
                  ? null
                  : (value) => _setImageOnly(banner.id, value),
            ),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Cor do card',
                style: TextStyle(
                  color: AppColors.darkPetrol,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Wrap(
              spacing: 10,
              children: [
                for (final color in _colorPalette)
                  InkWell(
                    onTap: _isSaving
                        ? null
                        : () => _setBannerColor(banner.id, color),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color:
                              _settings.colorFor(banner.id) == color.toARGB32()
                              ? AppColors.primaryGreen
                              : const Color(0xFFDCE6E3),
                          width:
                              _settings.colorFor(banner.id) == color.toARGB32()
                              ? 3
                              : 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            TextFormField(
              key: ValueKey(
                'color-${banner.id}-${_settings.colorFor(banner.id)}',
              ),
              initialValue:
                  '#${_settings.colorFor(banner.id).toRadixString(16).substring(2).toUpperCase()}',
              decoration: const InputDecoration(
                labelText: 'Cor personalizada (HEX)',
                helperText: 'Exemplo: #1A8C6E',
              ),
              textCapitalization: TextCapitalization.characters,
              onFieldSubmitted: (value) => _setCustomColor(banner.id, value),
            ),
            TextFormField(
              key: ValueKey('title-${banner.id}'),
              initialValue: title,
              decoration: const InputDecoration(labelText: 'Título'),
              onChanged: (value) => _setText(banner.id, 'title', value),
            ),
            TextFormField(
              key: ValueKey('badge-${banner.id}'),
              initialValue: badge,
              decoration: const InputDecoration(labelText: 'Selo'),
              onChanged: (value) => _setText(banner.id, 'badge', value),
            ),
            TextFormField(
              key: ValueKey('description-${banner.id}'),
              initialValue: description,
              decoration: const InputDecoration(labelText: 'Descrição'),
              minLines: 1,
              maxLines: 2,
              onChanged: (value) => _setText(banner.id, 'description', value),
            ),
            TextFormField(
              key: ValueKey('action-${banner.id}'),
              initialValue: _settings.actionLabelFor(banner.id),
              decoration: const InputDecoration(
                labelText: 'Texto do botão',
                helperText: 'No menu, o botão abre o perfil da loja.',
              ),
              onChanged: (value) => _setActionLabel(banner.id, value),
            ),
            DropdownButtonFormField<String>(
              initialValue:
                  _productCategories.contains(
                    _settings.productCategoryFor(banner.id),
                  )
                  ? _settings.productCategoryFor(banner.id)
                  : 'Todos',
              decoration: const InputDecoration(
                labelText: 'Categoria aberta pelo botão',
              ),
              items: [
                for (final category in _productCategories)
                  DropdownMenuItem(value: category, child: Text(category)),
              ],
              onChanged: _isSaving
                  ? null
                  : (category) {
                      if (category != null) {
                        _setProductCategory(banner.id, category);
                      }
                    },
            ),
            DropdownButtonFormField<String>(
              initialValue:
                  _storeNames.contains(_settings.clientStoreNameFor(banner.id))
                  ? _settings.clientStoreNameFor(banner.id)
                  : null,
              decoration: const InputDecoration(
                labelText: 'Loja aberta pelo botão “Conferir”',
              ),
              hint: const Text('Selecione uma loja'),
              items: [
                for (final storeName in _storeNames)
                  DropdownMenuItem(value: storeName, child: Text(storeName)),
              ],
              onChanged: _isSaving
                  ? null
                  : (storeName) {
                      if (storeName != null) {
                        _setClientStoreName(banner.id, storeName);
                      }
                    },
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Exibir por $duration ${duration == 1 ? 'segundo' : 'segundos'}',
                style: const TextStyle(
                  color: AppColors.darkPetrol,
                  fontSize: 13,
                ),
              ),
            ),
            Slider(
              value: duration.toDouble(),
              min: PromoBannerSettings.minimumDurationSeconds.toDouble(),
              max: PromoBannerSettings.maximumDurationSeconds.toDouble(),
              divisions:
                  PromoBannerSettings.maximumDurationSeconds -
                  PromoBannerSettings.minimumDurationSeconds,
              label: '${duration}s',
              onChanged: _isSaving
                  ? null
                  : (value) => _setDuration(banner.id, value),
            ),
          ],
        ),
      ),
    );
  }
}
