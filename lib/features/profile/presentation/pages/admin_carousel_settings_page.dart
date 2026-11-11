import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../product_search/data/datasources/demo_products.dart';
import '../../../product_search/data/datasources/promo_banner_settings_store.dart';
import '../../../product_search/presentation/widgets/promo_banner_data.dart';

class AdminCarouselSettingsPage extends StatefulWidget {
  const AdminCarouselSettingsPage({super.key});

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
  String _searchQuery = '';
  String _selectedClient = '';

  bool get _hasChanges => !_sameSettings(_settings, _savedSettings);

  List<String> get _productCategories => [
    'Todos',
    ...demoProducts.map((product) => product.category).toSet().toList()..sort(),
  ];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      await PromoBannerSettingsStore.load();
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

  List<PromoBannerItem> get _allBannerItems {
    final items = [...promoBannerItems, ..._customBannerItems];
    final originalOrder = {
      for (var index = 0; index < items.length; index++) items[index].id: index,
    };
    items.sort((first, second) {
      final slotComparison = _settings
          .prioritySlotFor(first.id)
          .compareTo(_settings.prioritySlotFor(second.id));
      return slotComparison != 0
          ? slotComparison
          : originalOrder[first.id]!.compareTo(originalOrder[second.id]!);
    });
    return items;
  }

  List<String> get _clientOptions =>
      _allBannerItems
          .map((banner) => _settings.clientStoreNameFor(banner.id).trim())
          .where((name) => name.isNotEmpty)
          .toSet()
          .toList()
        ..sort(
          (first, second) =>
              first.toLowerCase().compareTo(second.toLowerCase()),
        );

  List<PromoBannerItem> get _filteredBannerItems {
    final query = _searchQuery.trim().toLowerCase();
    return _allBannerItems.where((banner) {
      final client = _settings.clientStoreNameFor(banner.id).trim();
      if (_selectedClient.isNotEmpty && client != _selectedClient) return false;
      if (query.isEmpty) return true;
      return [
        client,
        _settings.titleFor(banner.id, banner.title),
        _settings.descriptionFor(banner.id, banner.description),
        _settings.badgeFor(banner.id, banner.badge),
      ].any((value) => value.toLowerCase().contains(query));
    }).toList();
  }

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
      setState(() {
        _settings = _settings.copyWith(
          imageData: {..._settings.imageData, bannerId: image},
        );
        _saveError = null;
      });
    } on FormatException catch (error) {
      _showMessage(error.message);
    }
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
          clientStoreNames: {..._settings.clientStoreNames, id: ''},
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
    } on FormatException catch (error) {
      _showMessage(error.message);
    }
  }

  void _removeImage(String bannerId) {
    final images = Map<String, String>.of(_settings.imageData)
      ..remove(bannerId);
    final imageOnly = Set<String>.of(_settings.imageOnlyBannerIds)
      ..remove(bannerId);
    setState(() {
      _settings = _settings.copyWith(
        imageData: images,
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

  void _setClientName(String bannerId, String name) {
    setState(() {
      _settings = _settings.copyWith(
        clientStoreNames: {..._settings.clientStoreNames, bannerId: name},
      );
      _saveError = null;
    });
  }

  void _moveBanner(String bannerId, int direction) {
    final orderedIds = _allBannerItems.map((banner) => banner.id).toList();
    final currentIndex = orderedIds.indexOf(bannerId);
    final nextIndex = currentIndex + direction;
    if (currentIndex < 0 || nextIndex < 0 || nextIndex >= orderedIds.length) {
      return;
    }

    final movedId = orderedIds.removeAt(currentIndex);
    orderedIds.insert(nextIndex, movedId);
    setState(() {
      _settings = _settings.copyWith(
        prioritySlots: {
          for (var index = 0; index < orderedIds.length; index++)
            orderedIds[index]: index + 1,
        },
      );
      _saveError = null;
    });
  }

  Future<void> _pickScheduleDateTime(
    String bannerId, {
    required bool isStart,
  }) async {
    final current = isStart
        ? _settings.startDateTimeFor(bannerId)
        : _settings.endDateTimeFor(bannerId);
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (!mounted || pickedDate == null) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: current == null
          ? TimeOfDay.fromDateTime(now)
          : TimeOfDay.fromDateTime(current),
    );
    if (!mounted || pickedTime == null) return;

    final selectedDateTime = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
    _updateScheduleDateTime(bannerId, isStart, selectedDateTime);
  }

  void _updateScheduleDateTime(String bannerId, bool isStart, DateTime? value) {
    final otherDateTime = isStart
        ? _settings.endDateTimeFor(bannerId)
        : _settings.startDateTimeFor(bannerId);
    if (value != null &&
        otherDateTime != null &&
        (isStart
            ? !otherDateTime.isAfter(value)
            : !value.isAfter(otherDateTime))) {
      _showMessage('O término precisa ser posterior ao início.');
      return;
    }

    final dates = Map<String, String>.of(
      isStart ? _settings.startDatesIso : _settings.endDatesIso,
    );
    if (value == null) {
      dates.remove(bannerId);
    } else {
      dates[bannerId] = value.toIso8601String();
    }
    setState(() {
      _settings = isStart
          ? _settings.copyWith(startDatesIso: dates)
          : _settings.copyWith(endDatesIso: dates);
      _saveError = null;
    });
  }

  String _formatDateTime(DateTime dateTime) {
    final day = dateTime.day.toString().padLeft(2, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$day/$month/${dateTime.year} às $hour:$minute';
  }

  String _campaignStatus(String bannerId) {
    if (!_settings.isEnabled(bannerId)) return 'Pausada';
    final now = DateTime.now();
    final start = _settings.startDateTimeFor(bannerId);
    final end = _settings.endDateTimeFor(bannerId);
    if (end != null && now.isAfter(end)) return 'Encerrada';
    if (start != null && now.isBefore(start)) return 'Programada';
    return 'No ar';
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
      final clientStoreNames = Map<String, String>.of(
        _settings.clientStoreNames,
      )..remove(bannerId);
      final prioritySlots = Map<String, int>.of(_settings.prioritySlots)
        ..remove(bannerId);
      final startDates = Map<String, String>.of(_settings.startDatesIso)
        ..remove(bannerId);
      final endDates = Map<String, String>.of(_settings.endDatesIso)
        ..remove(bannerId);
      final targetCities = Map<String, String>.of(_settings.targetCities)
        ..remove(bannerId);
      _settings = _settings.copyWith(
        customBanners: custom,
        enabledBannerIds: enabled,
        durationsSeconds: durations,
        backgroundColorsArgb: colors,
        imageData: images,
        imageOnlyBannerIds: imageOnly,
        titles: titles,
        descriptions: descriptions,
        badges: badges,
        actionLabels: actionLabels,
        productCategories: productCategories,
        imageFitModes: imageFitModes,
        clientStoreNames: clientStoreNames,
        prioritySlots: prioritySlots,
        startDatesIso: startDates,
        endDatesIso: endDates,
        targetCities: targetCities,
      );
      if (_selectedClient.isNotEmpty &&
          !_clientOptions.contains(_selectedClient)) {
        _selectedClient = '';
      }
    });
  }

  Future<void> _saveSettings() async {
    final unnamedCampaign = _settings.customBanners.where(
      (banner) => _settings.clientStoreNameFor(banner.id).trim().isEmpty,
    );
    if (unnamedCampaign.isNotEmpty) {
      _showMessage('Informe o nome do cliente em cada propaganda nova.');
      return;
    }
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      await PromoBannerSettingsStore.save(_settings);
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
        _sameMap(first.titles, second.titles) &&
        _sameMap(first.descriptions, second.descriptions) &&
        _sameMap(first.badges, second.badges) &&
        _sameMap(first.actionLabels, second.actionLabels) &&
        _sameMap(first.productCategories, second.productCategories) &&
        _sameMap(first.imageFitModes, second.imageFitModes) &&
        first.imageOnlyBannerIds.length == second.imageOnlyBannerIds.length &&
        first.imageOnlyBannerIds.containsAll(second.imageOnlyBannerIds) &&
        first.customBanners.length == second.customBanners.length &&
        first.customBanners.asMap().entries.every(
          (entry) =>
              entry.value.id == second.customBanners[entry.key].id &&
              entry.value.title == second.customBanners[entry.key].title &&
              entry.value.description ==
                  second.customBanners[entry.key].description &&
              entry.value.badge == second.customBanners[entry.key].badge,
        ) &&
        _sameMap(first.clientStoreNames, second.clientStoreNames) &&
        _sameMap(first.prioritySlots, second.prioritySlots) &&
        _sameMap(first.startDatesIso, second.startDatesIso) &&
        _sameMap(first.endDatesIso, second.endDatesIso) &&
        _sameMap(first.targetCities, second.targetCities);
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
              _buildCampaignManager(),
              const SizedBox(height: 12),
              for (final banner in _filteredBannerItems)
                _buildBannerCard(
                  banner,
                  isCustom: _settings.customBanners.any(
                    (custom) => custom.id == banner.id,
                  ),
                ),
              if (_filteredBannerItems.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Text(
                    'Nenhuma campanha encontrada para esta busca.',
                    textAlign: TextAlign.center,
                  ),
                ),
              OutlinedButton.icon(
                onPressed: _isSaving ? null : _addImageAdvertisement,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Adicionar propaganda com imagem'),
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

  Widget _buildCampaignManager() {
    final items = _allBannerItems;
    final onAirCount = items
        .where((banner) => _campaignStatus(banner.id) == 'No ar')
        .length;
    final scheduledCount = items
        .where((banner) => _campaignStatus(banner.id) == 'Programada')
        .length;

    return Card(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE9EFED)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Organização das campanhas',
              style: TextStyle(
                color: AppColors.darkPetrol,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${_clientOptions.length} clientes • ${items.length} cards • '
              '$onAirCount no ar • $scheduledCount programados',
              style: const TextStyle(color: Color(0xFF788685), fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              decoration: InputDecoration(
                labelText: 'Buscar cliente ou campanha',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              key: ValueKey('client-filter-${_clientOptions.join('|')}'),
              initialValue: _selectedClient,
              decoration: InputDecoration(
                labelText: 'Filtrar por cliente',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: [
                const DropdownMenuItem(
                  value: '',
                  child: Text('Todos os clientes'),
                ),
                for (final client in _clientOptions)
                  DropdownMenuItem(value: client, child: Text(client)),
              ],
              onChanged: _isSaving
                  ? null
                  : (client) => setState(() => _selectedClient = client ?? ''),
            ),
            if (_searchQuery.isNotEmpty || _selectedClient.isNotEmpty)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => setState(() {
                    _searchQuery = '';
                    _selectedClient = '';
                  }),
                  icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                  label: const Text('Limpar busca e filtro'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBannerCard(PromoBannerItem banner, {bool isCustom = false}) {
    final enabled = _settings.isEnabled(banner.id);
    final duration = _settings.durationFor(banner.id);
    final orderedIds = _allBannerItems.map((item) => item.id).toList();
    final position = orderedIds.indexOf(banner.id) + 1;
    final canReorder =
        _searchQuery.isEmpty && _selectedClient.isEmpty && !_isSaving;
    final startDate = _settings.startDateTimeFor(banner.id);
    final endDate = _settings.endDateTimeFor(banner.id);
    final status = _campaignStatus(banner.id);
    final image = _settings.imageFor(banner.id);
    final title = _settings.titleFor(banner.id, banner.title);
    final description = _settings.descriptionFor(banner.id, banner.description);
    final badge = _settings.badgeFor(banner.id, banner.badge);
    return Card(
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
                Column(
                  children: [
                    Text(
                      'Pos. $position',
                      style: const TextStyle(
                        color: Color(0xFF788685),
                        fontSize: 11,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: canReorder
                              ? 'Mover para cima'
                              : 'Limpe os filtros para reordenar',
                          visualDensity: VisualDensity.compact,
                          onPressed: canReorder && position > 1
                              ? () => _moveBanner(banner.id, -1)
                              : null,
                          icon: const Icon(Icons.keyboard_arrow_up),
                        ),
                        IconButton(
                          tooltip: canReorder
                              ? 'Mover para baixo'
                              : 'Limpe os filtros para reordenar',
                          visualDensity: VisualDensity.compact,
                          onPressed:
                              canReorder && position < _allBannerItems.length
                              ? () => _moveBanner(banner.id, 1)
                              : null,
                          icon: const Icon(Icons.keyboard_arrow_down),
                        ),
                      ],
                    ),
                  ],
                ),
                Switch(
                  value: enabled,
                  onChanged: _isSaving
                      ? null
                      : (value) => _setBannerEnabled(banner.id, value),
                ),
              ],
            ),
            if (image != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: ColoredBox(
                  color: Color(_settings.colorFor(banner.id)),
                  child: Image.memory(
                    base64Decode(image),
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
            Align(
              alignment: Alignment.centerLeft,
              child: Chip(
                avatar: Icon(switch (status) {
                  'No ar' => Icons.circle,
                  'Programada' => Icons.schedule,
                  'Encerrada' => Icons.event_busy,
                  _ => Icons.pause_circle_outline,
                }, size: 14),
                label: Text(status),
                visualDensity: VisualDensity.compact,
                backgroundColor: status == 'No ar'
                    ? const Color(0xFFE3F5ED)
                    : const Color(0xFFF0F3F2),
              ),
            ),
            TextFormField(
              key: ValueKey('client-${banner.id}'),
              initialValue: _settings.clientStoreNameFor(banner.id),
              decoration: const InputDecoration(
                labelText: 'Cliente / loja anunciante',
                helperText: 'Use o mesmo nome para reunir campanhas da loja.',
              ),
              onChanged: (value) => _setClientName(banner.id, value),
            ),
            const SizedBox(height: 8),
            _buildScheduleRow(
              banner.id,
              label: 'Início da campanha',
              dateTime: startDate,
              isStart: true,
            ),
            _buildScheduleRow(
              banner.id,
              label: 'Fim da campanha',
              dateTime: endDate,
              isStart: false,
            ),
            const SizedBox(height: 6),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton.icon(
                  onPressed: _isSaving
                      ? null
                      : () => _setBannerImage(banner.id),
                  icon: const Icon(Icons.image_outlined, size: 18),
                  label: Text(image == null ? 'Adicionar foto' : 'Trocar foto'),
                ),
                if (image != null)
                  TextButton(
                    onPressed: _isSaving ? null : () => _removeImage(banner.id),
                    child: const Text('Remover foto'),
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
              onChanged: image == null || _isSaving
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
                helperText: 'O botão abre a categoria escolhida abaixo.',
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

  Widget _buildScheduleRow(
    String bannerId, {
    required String label,
    required DateTime? dateTime,
    required bool isStart,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.darkPetrol,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  dateTime == null ? 'Sem limite' : _formatDateTime(dateTime),
                  style: const TextStyle(
                    color: Color(0xFF788685),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: _isSaving
                ? null
                : () => _pickScheduleDateTime(bannerId, isStart: isStart),
            icon: const Icon(Icons.edit_calendar_outlined, size: 18),
            label: Text(dateTime == null ? 'Definir' : 'Alterar'),
          ),
          if (dateTime != null)
            IconButton(
              tooltip: 'Remover data',
              onPressed: _isSaving
                  ? null
                  : () => _updateScheduleDateTime(bannerId, isStart, null),
              icon: const Icon(Icons.close, size: 18),
            ),
        ],
      ),
    );
  }
}
