import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/step_wizard_sheet.dart';
import '../../data/datasources/campaigns_store.dart';
import '../../domain/entities/campaign.dart';
import '../widgets/campaign_hero_banner.dart';
import '../widgets/seasonal_campaigns_section.dart';

class _SeasonQuickTemplate {
  const _SeasonQuickTemplate({
    required this.label,
    required this.title,
    required this.subtitle,
    required this.tag,
    required this.emoji,
    required this.color,
    required this.shape,
    required this.categories,
  });

  final String label;
  final String title;
  final String subtitle;
  final String tag;
  final String emoji;
  final Color color;
  final CampaignVisualShape shape;
  final List<String> categories;
}

class SeasonalCampaignEditorPage extends StatefulWidget {
  const SeasonalCampaignEditorPage({super.key, this.initialCampaign});

  final Campaign? initialCampaign;

  @override
  State<SeasonalCampaignEditorPage> createState() =>
      _SeasonalCampaignEditorPageState();
}

class _SeasonalCampaignEditorPageState
    extends State<SeasonalCampaignEditorPage> {
  final _step0FormKey = GlobalKey<FormState>();
  final ScrollController _scrollController = ScrollController();

  late final TextEditingController _titleController;
  late final TextEditingController _subtitleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _tagController;
  late final TextEditingController _headlineController;
  late final TextEditingController _actionLabelController;
  late final TextEditingController _newCategoryController;
  late final TextEditingController _rulesController;

  late String _selectedEmoji;
  late Color _selectedColor;
  Color? _customBannerColor;
  Color? _customTextColor;
  late bool _useBannerImage;
  late bool _isActive;
  late bool _showInHeroCarousel;
  late bool _allowStoreParticipation;
  late CollectionType _collectionType;
  late SeasonLifecycleStatus _lifecycleStatus;
  late List<String> _selectedCategories;
  late CampaignImageLayout _bannerImageLayout;
  late CampaignImageLayout _cardImageLayout;
  late CampaignVisualShape _selectedShape;
  DateTime? _registrationStartDate;
  DateTime? _registrationEndDate;
  DateTime? _startDate;
  DateTime? _endDate;

  Uint8List? _bannerImageBytes;
  Uint8List? _cardImageBytes;
  String? _bannerImageData;
  String? _cardImageData;
  String? _bannerImageUrl;
  String? _cardImageUrl;

  int _currentStep = 0;
  bool _previewAsCard = false;
  bool _showAdvancedTexts = false;
  bool _showCardImagePicker = false;
  bool _showScheduleOptions = false;
  bool _saving = false;

  static const int _maxImageBytes = 700 * 1024;

  static const List<({String shortLabel, String title, IconData icon})> _steps =
      [
        (
          shortLabel: 'Identidade',
          title: 'Modelo & Identidade',
          icon: Icons.auto_awesome_rounded,
        ),
        (
          shortLabel: 'Visual',
          title: 'Visual, Cores & Foto',
          icon: Icons.palette_outlined,
        ),
        (
          shortLabel: 'Publicar',
          title: 'Categorias & Publicação',
          icon: Icons.rocket_launch_outlined,
        ),
      ];

  static const List<_SeasonQuickTemplate> _quickTemplates = [
    _SeasonQuickTemplate(
      label: '✨ N. Sra. Aparecida',
      title: 'Nossa Senhora Aparecida',
      subtitle: 'Fé, devoção e presentes especiais no comércio local',
      tag: 'Temporada Especial',
      emoji: '✨',
      color: Color(0xFF1E2B7A),
      shape: CampaignVisualShape.sacredOrnament,
      categories: [
        'Artigos Religiosos',
        'Presentes',
        'Decoração',
        'Moda & Estilo',
      ],
    ),
    _SeasonQuickTemplate(
      label: '⚡ Black Friday',
      title: 'Black Friday',
      subtitle: 'Maiores descontos do ano no comércio local',
      tag: 'Super Ofertas',
      emoji: '⚡',
      color: Color(0xFF111111),
      shape: CampaignVisualShape.facetedRays,
      categories: ['Eletrônicos', 'Calçados', 'Tecnologia', 'Casa & Conforto'],
    ),
    _SeasonQuickTemplate(
      label: '❤️ Dia das Mães',
      title: 'Dia das Mães',
      subtitle: 'Presentes especiais com entrega rápida',
      tag: 'Especial Mães',
      emoji: '❤️',
      color: Color(0xFFEC4899),
      shape: CampaignVisualShape.softWaves,
      categories: ['Presentes', 'Beleza & Cuidados', 'Calçados', 'Decoração'],
    ),
    _SeasonQuickTemplate(
      label: '🔥 São João',
      title: 'São João',
      subtitle: 'Moda junina, comidas típicas e festa na cidade',
      tag: 'Temporada Junina',
      emoji: '🔥',
      color: Color(0xFFF97316),
      shape: CampaignVisualShape.diagonalBands,
      categories: ['Moda Inverno', 'Calçados', 'Bebidas & Lazer', 'Decoração'],
    ),
    _SeasonQuickTemplate(
      label: '🛍️ Liquida Feira',
      title: 'Liquida Feira',
      subtitle: 'Ofertas relâmpago nas lojas participantes',
      tag: 'Liquidação',
      emoji: '🛍️',
      color: Color(0xFF00A86B),
      shape: CampaignVisualShape.organicCircles,
      categories: ['Calçados', 'Eletrônicos', 'Casa & Conforto', 'Presentes'],
    ),
    _SeasonQuickTemplate(
      label: '🎒 Volta às Aulas',
      title: 'Volta às Aulas',
      subtitle: 'Mochilas, cadernos e uniformes com desconto',
      tag: 'Escolar',
      emoji: '🎒',
      color: Color(0xFF0284C7),
      shape: CampaignVisualShape.diagonalBands,
      categories: ['Material Escolar', 'Tecnologia', 'Calçados'],
    ),
    _SeasonQuickTemplate(
      label: '☀️ Verão',
      title: 'Verão',
      subtitle: 'Sol, lazer, moda praia e ventilação',
      tag: 'Temporada de Verão',
      emoji: '☀️',
      color: Color(0xFFF59E0B),
      shape: CampaignVisualShape.softWaves,
      categories: ['Moda Praia', 'Ventilação', 'Lazer & Praia', 'Bebidas & Lazer'],
    ),
  ];

  static const List<String> _availableEmojis = [
    '☀️',
    '❄️',
    '🎁',
    '🔥',
    '⚡',
    '🛍️',
    '❤️',
    '🎒',
    '🌸',
    '✨',
    '🌴',
    '🎨',
  ];

  static const List<Color> _availableColors = [
    Color(0xFF00A86B),
    Color(0xFF1E2B7A),
    Color(0xFF5B21B6),
    Color(0xFFF59E0B),
    Color(0xFF0284C7),
    Color(0xFFE11D48),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF0D9488),
    Color(0xFFF97316),
    Color(0xFF111111),
  ];

  static const List<String> _suggestedCategories = [
    'Moda Praia',
    'Ventilação',
    'Lazer & Praia',
    'Beleza & Cuidados',
    'Moda Inverno',
    'Aquecimento',
    'Casa & Conforto',
    'Presentes',
    'Decoração',
    'Brinquedos',
    'Tecnologia',
    'Calçados',
    'Eletrônicos',
    'Bebidas & Lazer',
    'Material Escolar',
  ];

  @override
  void initState() {
    super.initState();
    final c = widget.initialCampaign;
    _titleController = TextEditingController(text: c?.title ?? '');
    _subtitleController = TextEditingController(text: c?.subtitle ?? '');
    _descriptionController = TextEditingController(text: c?.description ?? '');
    _tagController = TextEditingController(text: c?.tag ?? '');
    _headlineController = TextEditingController(text: c?.headline ?? '');
    _actionLabelController = TextEditingController(
      text: c?.actionLabel ?? 'Explorar campanha',
    );
    _newCategoryController = TextEditingController();
    _rulesController = TextEditingController(text: c?.rules ?? '');

    _titleController.addListener(_onFormChanged);
    _subtitleController.addListener(_onFormChanged);
    _descriptionController.addListener(_onFormChanged);
    _tagController.addListener(_onFormChanged);
    _headlineController.addListener(_onFormChanged);
    _actionLabelController.addListener(_onFormChanged);

    _selectedEmoji = c?.iconEmoji ?? '✨';
    _selectedColor =
        c?.customBannerColor ?? c?.accentColor ?? const Color(0xFF00A86B);
    _customBannerColor = c?.customBannerColor;
    _customTextColor = c?.customTextColor;
    _useBannerImage = c?.useBannerImage ?? true;
    _isActive = c?.isActive ?? true;
    _showInHeroCarousel = c?.showInHeroCarousel ?? true;
    _allowStoreParticipation = c?.allowStoreParticipation ?? true;
    _collectionType = c?.effectiveCollectionType ?? CollectionType.thematic;
    // Ao criar nova coleção, começa como Publicada para já ficar visível e aberta a inscrições
    _lifecycleStatus =
        c?.effectiveLifecycleStatus() ?? SeasonLifecycleStatus.published;
    _selectedCategories = List<String>.from(
      c?.relatedCategories ?? ['Presentes', 'Calçados', 'Eletrônicos'],
    );
    _bannerImageLayout = c?.bannerImageLayout ?? CampaignImageLayout.full;
    _cardImageLayout = c?.cardImageLayout ?? CampaignImageLayout.full;
    _selectedShape =
        c?.effectiveVisualShape ?? CampaignVisualShape.organicCircles;
    _registrationStartDate = c?.registrationStartDate;
    _registrationEndDate = c?.registrationEndDate;
    _startDate = c?.effectiveLaunchDate;
    _endDate = c?.endDate;
    _showScheduleOptions =
        _registrationStartDate != null ||
        _registrationEndDate != null ||
        _startDate != null ||
        _endDate != null ||
        (c?.rules.trim().isNotEmpty ?? false);

    if (c?.bannerImageData != null) {
      _bannerImageBytes = base64Decode(c!.bannerImageData!);
      _bannerImageData = c.bannerImageData;
    }
    if (c?.cardImageData != null) {
      _cardImageBytes = base64Decode(c!.cardImageData!);
      _cardImageData = c.cardImageData;
    }

    _bannerImageUrl = (c?.bannerImageUrl.isNotEmpty ?? false)
        ? c!.bannerImageUrl
        : null;
    _cardImageUrl = (c?.cardImageUrl.isNotEmpty ?? false)
        ? c!.cardImageUrl
        : null;
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _titleController.dispose();
    _subtitleController.dispose();
    _descriptionController.dispose();
    _tagController.dispose();
    _headlineController.dispose();
    _actionLabelController.dispose();
    _newCategoryController.dispose();
    _rulesController.dispose();
    super.dispose();
  }

  void _applyTemplate(_SeasonQuickTemplate template) {
    final lower = template.title.toLowerCase();
    final isPromo =
        lower.contains('black') ||
        lower.contains('liquida') ||
        lower.contains('consumidor');
    setState(() {
      _titleController.text = template.title;
      _subtitleController.text = template.subtitle;
      _tagController.text = template.tag;
      _headlineController.text = template.title;
      _selectedEmoji = template.emoji;
      _selectedColor = template.color;
      _selectedShape = template.shape;
      _collectionType = isPromo
          ? CollectionType.promotional
          : CollectionType.thematic;
      _selectedCategories = List<String>.from(template.categories);
    });
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _goToStep(int step) {
    if (step == _currentStep) return;
    if (step > 0 && _currentStep == 0) {
      if (!(_step0FormKey.currentState?.validate() ?? true)) return;
    }
    setState(() => _currentStep = step.clamp(0, _steps.length - 1));
    _scrollToTop();
  }

  void _handleNext() {
    if (_currentStep == 0 &&
        !(_step0FormKey.currentState?.validate() ?? true)) {
      return;
    }
    if (_currentStep < _steps.length - 1) {
      setState(() => _currentStep += 1);
      _scrollToTop();
    } else {
      _saveCampaign();
    }
  }

  Future<void> _pickAnyDate({
    required String helpText,
    required DateTime? current,
    DateTime? minDate,
    required ValueChanged<DateTime> onSelected,
  }) async {
    final firstDate = minDate ?? DateTime(2020);
    final lastDate = DateTime(2100);
    var initialDate = current ?? minDate ?? DateTime.now();
    if (initialDate.isBefore(firstDate)) initialDate = firstDate;
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: helpText,
      cancelText: 'Cancelar',
      confirmText: 'Selecionar',
    );
    if (picked == null || !mounted) return;
    setState(
      () => onSelected(DateTime(picked.year, picked.month, picked.day)),
    );
  }

  Future<void> _pickCampaignDate({required bool isStartDate}) async {
    await _pickAnyDate(
      helpText: isStartDate ? 'Lançamento público' : 'Encerramento da campanha',
      current: isStartDate ? _startDate : _endDate,
      minDate: isStartDate ? DateTime(2020) : _startDate,
      onSelected: (normalizedDate) {
        if (isStartDate) {
          _startDate = normalizedDate;
          if (_endDate != null && _endDate!.isBefore(normalizedDate)) {
            _endDate = null;
          }
        } else {
          _endDate = normalizedDate;
        }
      },
    );
  }

  String _formatEditorDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  Future<void> _pickBannerImage() async {
    await _pickImage(
      onPicked: (bytes) => setState(() {
        _bannerImageBytes = bytes;
        _bannerImageData = base64Encode(bytes);
        _bannerImageUrl = null;
      }),
    );
  }

  Future<void> _pickCardImage() async {
    await _pickImage(
      onPicked: (bytes) => setState(() {
        _cardImageBytes = bytes;
        _cardImageData = base64Encode(bytes);
        _cardImageUrl = null;
      }),
    );
  }

  Future<void> _pickImage({required ValueChanged<Uint8List> onPicked}) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
        maxHeight: 800,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > _maxImageBytes) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Imagem muito grande (${(bytes.length / 1024).toStringAsFixed(0)} KB). '
                'Limite: ${_maxImageBytes ~/ 1024} KB.',
              ),
              behavior: SnackBarBehavior.floating,
              backgroundColor: const Color(0xFFE11D48),
            ),
          );
        }
        return;
      }
      onPicked(bytes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao selecionar imagem: $e'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFFE11D48),
          ),
        );
      }
    }
  }

  Future<void> _saveCampaign() async {
    if (_saving) return;
    if (_titleController.text.trim().isEmpty) {
      setState(() => _currentStep = 0);
      _scrollToTop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _step0FormKey.currentState?.validate();
      });
      return;
    }
    if (_selectedCategories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Selecione ao menos 1 categoria ou tipo de produto para a temporada.',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFFE11D48),
        ),
      );
      return;
    }

    final id =
        widget.initialCampaign?.id ??
        'campaign-${DateTime.now().millisecondsSinceEpoch}';

    final title = _titleController.text.trim();
    final headline = _headlineController.text.trim();
    final actionLabel = _actionLabelController.text.trim();
    final fallbackBannerUrl = _bannerImageUrl ?? '';
    final fallbackCardUrl =
        _cardImageUrl ??
        (fallbackBannerUrl.isNotEmpty
            ? fallbackBannerUrl
            : 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=600&q=80');

    final subtitle = _subtitleController.text.trim();
    final description = _descriptionController.text.trim();
    final campaign = Campaign(
      id: id,
      title: title,
      subtitle: subtitle,
      description: description.isEmpty ? subtitle : description,
      tag: _tagController.text.trim().isEmpty
          ? 'Temporada de $title'
          : _tagController.text.trim(),
      headline: headline.isEmpty ? title : headline,
      actionLabel: actionLabel.isEmpty ? 'Explorar campanha' : actionLabel,
      sectionTitle: 'Ofertas de $title',
      calloutMessage: 'Temporada $title: confira os destaques!',
      iconEmoji: _selectedEmoji,
      iconData: _resolveIconData(_selectedEmoji),
      accentColor: _selectedColor,
      backgroundColor: _selectedColor.withValues(alpha: 0.12),
      customBannerColor: _customBannerColor,
      customTextColor: _customTextColor,
      useBannerImage: _useBannerImage,
      bannerImageUrl: fallbackBannerUrl,
      cardImageUrl: fallbackCardUrl,
      bannerImageData: _bannerImageData,
      cardImageData: _cardImageData ?? _bannerImageData,
      bannerImageLayout: _bannerImageLayout,
      cardImageLayout: _cardImageLayout,
      visualShape: _selectedShape,
      relatedCategories: _selectedCategories,
      participantProductIds:
          widget.initialCampaign?.participantProductIds ?? const [],
      featuredProductIds:
          widget.initialCampaign?.featuredProductIds ?? const [],
      approvedProductIds:
          widget.initialCampaign?.approvedProductIds ?? const [],
      approvedStoreUids: widget.initialCampaign?.approvedStoreUids ?? const [],
      participantStoreNames:
          widget.initialCampaign?.participantStoreNames ?? const [],
      rules: _rulesController.text.trim(),
      registrationStartDate: _registrationStartDate,
      registrationEndDate: _registrationEndDate,
      launchDate: _startDate,
      startDate: _startDate,
      endDate: _endDate,
      lifecycleStatus: _lifecycleStatus,
      collectionType: _collectionType,
      showInHeroCarousel: _showInHeroCarousel,
      allowStoreParticipation: _allowStoreParticipation,
      isActive: _lifecycleStatus == SeasonLifecycleStatus.published ||
          _lifecycleStatus == SeasonLifecycleStatus.scheduled ||
          _isActive,
      displayOrder: widget.initialCampaign?.displayOrder ?? 0,
    );

    setState(() => _saving = true);
    try {
      if (widget.initialCampaign != null) {
        await CampaignsStore.updateCampaign(campaign);
      } else {
        await CampaignsStore.addCampaign(campaign);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Não foi possível salvar a temporada: $e'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFFE11D48),
          ),
        );
      }
      return;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Temporada "${campaign.title}" salva com sucesso!'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.darkTeal,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  IconData _resolveIconData(String emoji) {
    switch (emoji) {
      case '☀️':
        return Icons.wb_sunny_rounded;
      case '❄️':
        return Icons.ac_unit_rounded;
      case '🎁':
        return Icons.card_giftcard_rounded;
      case '🎒':
        return Icons.school_rounded;
      case '🌸':
        return Icons.local_florist_rounded;
      case '⚡':
        return Icons.bolt_rounded;
      case '🛍️':
        return Icons.shopping_bag_rounded;
      case '❤️':
        return Icons.favorite_rounded;
      case '🔥':
        return Icons.local_fire_department_rounded;
      default:
        return Icons.star_rounded;
    }
  }

  Campaign _previewCampaign() {
    final title = _titleController.text.trim();
    final headline = _headlineController.text.trim();
    final actionLabel = _actionLabelController.text.trim();
    final displayTitle = title.isEmpty ? 'Sua Temporada' : title;

    final subtitle = _subtitleController.text.trim();
    final description = _descriptionController.text.trim();

    return Campaign(
      id: widget.initialCampaign?.id ?? 'preview',
      title: displayTitle,
      subtitle: subtitle,
      description: description.isEmpty ? subtitle : description,
      tag: _tagController.text.trim().isEmpty
          ? 'Temporada'
          : _tagController.text.trim(),
      headline: headline.isEmpty ? displayTitle : headline,
      actionLabel: actionLabel.isEmpty ? 'Explorar campanha' : actionLabel,
      iconEmoji: _selectedEmoji,
      iconData: _resolveIconData(_selectedEmoji),
      accentColor: _selectedColor,
      backgroundColor: _selectedColor.withValues(alpha: 0.12),
      customBannerColor: _customBannerColor,
      customTextColor: _customTextColor,
      useBannerImage: _useBannerImage,
      bannerImageUrl: _bannerImageUrl ?? '',
      cardImageUrl: _cardImageUrl ?? (_bannerImageUrl ?? ''),
      bannerImageData: _bannerImageData,
      cardImageData: _cardImageData ?? _bannerImageData,
      bannerImageLayout: _bannerImageLayout,
      cardImageLayout: _cardImageLayout,
      visualShape: _selectedShape,
      relatedCategories: _selectedCategories,
      participantProductIds:
          widget.initialCampaign?.participantProductIds ?? const [],
      featuredProductIds:
          widget.initialCampaign?.featuredProductIds ?? const [],
      approvedProductIds:
          widget.initialCampaign?.approvedProductIds ?? const [],
      approvedStoreUids: widget.initialCampaign?.approvedStoreUids ?? const [],
      participantStoreNames:
          widget.initialCampaign?.participantStoreNames ?? const [],
      rules: _rulesController.text.trim(),
      registrationStartDate: _registrationStartDate,
      registrationEndDate: _registrationEndDate,
      launchDate: _startDate,
      startDate: _startDate,
      endDate: _endDate,
      lifecycleStatus: _lifecycleStatus,
      collectionType: _collectionType,
      showInHeroCarousel: _showInHeroCarousel,
      allowStoreParticipation: _allowStoreParticipation,
      isActive: _lifecycleStatus == SeasonLifecycleStatus.published ||
          _lifecycleStatus == SeasonLifecycleStatus.scheduled ||
          _isActive,
      displayOrder: widget.initialCampaign?.displayOrder ?? 0,
    );
  }

  void _addCustomCategory() {
    final cat = _newCategoryController.text.trim();
    if (cat.isNotEmpty && !_selectedCategories.contains(cat)) {
      setState(() => _selectedCategories.add(cat));
      _newCategoryController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final isEditing = widget.initialCampaign != null;
    final preview = _previewCampaign();
    final isFirst = _currentStep == 0;
    final isLast = _currentStep == _steps.length - 1;
    final progress = (_currentStep + 1) / _steps.length;

    return Scaffold(
      backgroundColor: tokens.sheetBg,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isEditing ? 'Editar Coleção' : 'Nova Coleção',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 17,
                color: tokens.title,
              ),
            ),
            Text(
              'Etapa ${_currentStep + 1} de ${_steps.length} · ${_steps[_currentStep].title}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: tokens.muted,
              ),
            ),
          ],
        ),
        backgroundColor: tokens.headerBg,
        foregroundColor: tokens.title,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: tokens.isDark ? 'Ativar tema claro' : 'Ativar tema escuro',
            onPressed: AppTheme.toggleThemeMode,
            icon: Icon(
              tokens.isDark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
              color: tokens.brandGreen,
            ),
          ),
          const SizedBox(width: 4),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Column(
            children: [
              LinearProgressIndicator(
                value: progress,
                minHeight: 3,
                backgroundColor: tokens.border,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.primaryGreen,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Row(
                  children: [
                    for (var i = 0; i < _steps.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(
                        child: _StepTabPill(
                          index: i,
                          label: _steps[i].shortLabel,
                          icon: _steps[i].icon,
                          selected: i == _currentStep,
                          completed: i < _currentStep,
                          onTap: () => _goToStep(i),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(height: 1, color: tokens.border),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Prévia ao vivo sempre acessível no topo
                  _buildLivePreviewCard(context, tokens, preview),
                  const SizedBox(height: 14),
                  switch (_currentStep) {
                    0 => _buildStep0Identity(context, tokens),
                    1 => _buildStep1Visual(context, tokens),
                    _ => _buildStep2Publish(context, tokens),
                  },
                ],
              ),
            ),
          ),

          // Rodapé fixo de navegação rápida
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              10,
              16,
              10 + MediaQuery.paddingOf(context).bottom,
            ),
            decoration: BoxDecoration(
              color: tokens.headerBg,
              border: Border(top: BorderSide(color: tokens.border)),
            ),
            child: Row(
              children: [
                if (!isFirst) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _saving
                          ? null
                          : () => _goToStep(_currentStep - 1),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tokens.title,
                        side: BorderSide(color: tokens.border),
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text(
                        'Voltar',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _handleNext,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            isLast
                                ? Icons.check_rounded
                                : Icons.arrow_forward_rounded,
                            size: 19,
                          ),
                    label: Text(
                      _saving
                          ? 'Salvando...'
                          : (isLast
                                ? (isEditing
                                      ? 'Salvar alterações'
                                      : 'Publicar coleção')
                                : 'Próxima etapa'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLivePreviewCard(
    BuildContext context,
    WizardThemeTokens tokens,
    Campaign preview,
  ) {
    final previewSeasonWidth = seasonCardWidth(context);
    final previewSeasonHeight = seasonCardHeight(context);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.visibility_outlined, size: 16, color: tokens.brandGreen),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'PRÉVIA AO VIVO',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: tokens.brandGreen,
                  ),
                ),
              ),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                segments: const [
                  ButtonSegment<bool>(value: false, label: Text('Banner')),
                  ButtonSegment<bool>(value: true, label: Text('Card')),
                ],
                selected: {_previewAsCard},
                onSelectionChanged: (sel) =>
                    setState(() => _previewAsCard = sel.first),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!_previewAsCard)
            SizedBox(
              height: 158,
              child: CampaignHeroBannerCard(
                campaign: preview,
                onTapExplore: () {},
              ),
            )
          else
            Center(
              child: SizedBox(
                width: previewSeasonWidth,
                height: previewSeasonHeight,
                child: SeasonCard(campaign: preview, onTap: () {}),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStep0Identity(BuildContext context, WizardThemeTokens tokens) {
    return Form(
      key: _step0FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.initialCampaign == null) ...[
            WizardSectionCard(
              title: 'MODELOS PRONTOS EM 1 TOQUE',
              subtitle:
                  'Escolha um modelo para preencher tudo automaticamente ou crie do zero.',
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final tpl in _quickTemplates)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          backgroundColor: tokens.subtleBg,
                          side: BorderSide(
                            color: _titleController.text.trim() == tpl.title
                                ? tokens.brandGreen
                                : tokens.border,
                          ),
                          label: Text(
                            tpl.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: tokens.title,
                            ),
                          ),
                          onPressed: () => _applyTemplate(tpl),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          WizardSectionCard(
            title: 'IDENTIDADE DA COLEÇÃO',
            subtitle: 'Apenas o nome é obrigatório — o restante você ajusta se quiser.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tipo da coleção',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: tokens.muted,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: CollectionType.values.map((type) {
                    final selected = _collectionType == type;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: type == CollectionType.promotional ? 8 : 0,
                        ),
                        child: ChoiceChip(
                          label: SizedBox(
                            width: double.infinity,
                            child: Text(
                              type.label,
                              textAlign: TextAlign.center,
                            ),
                          ),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: tokens.chipSelectedBg,
                          backgroundColor: tokens.subtleBg,
                          side: BorderSide(
                            color: selected ? tokens.brandGreen : tokens.border,
                          ),
                          labelStyle: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: selected ? tokens.brandGreen : tokens.body,
                          ),
                          onSelected: (_) =>
                              setState(() => _collectionType = type),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _titleController,
                  style: TextStyle(
                    color: tokens.title,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Nome da Coleção *',
                    hint: 'Ex.: Black Friday, Dia das Mães, Verão, Natal',
                    prefixIcon: const Icon(Icons.celebration_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Informe o nome da coleção.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _subtitleController,
                  style: TextStyle(color: tokens.title),
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Subtítulo curto',
                    hint: 'Ex.: Descontos imperdíveis no comércio local',
                    prefixIcon: const Icon(Icons.short_text_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Ícone / Emoji',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: tokens.muted,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _availableEmojis.map((emoji) {
                    final selected = _selectedEmoji == emoji;
                    return InkWell(
                      onTap: () => setState(() => _selectedEmoji = emoji),
                      borderRadius: BorderRadius.circular(12),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: selected
                              ? tokens.chipSelectedBg
                              : tokens.subtleBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected ? tokens.brandGreen : tokens.border,
                            width: selected ? 1.8 : 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(emoji, style: const TextStyle(fontSize: 19)),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(
                    () => _showAdvancedTexts = !_showAdvancedTexts,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                          _showAdvancedTexts
                              ? Icons.expand_less_rounded
                              : Icons.tune_rounded,
                          size: 17,
                          color: tokens.brandGreen,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _showAdvancedTexts
                                ? 'Ocultar textos opcionais'
                                : 'Personalizar tag, chamada, botão e descrição (opcional)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: tokens.brandGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_showAdvancedTexts) ...[
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _tagController,
                    style: TextStyle(color: tokens.title),
                    decoration: wizardInputDecoration(
                      context,
                      label: 'Etiqueta (Tag)',
                      hint: 'Ex.: Temporada Especial',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _headlineController,
                    style: TextStyle(color: tokens.title),
                    decoration: wizardInputDecoration(
                      context,
                      label: 'Frase de destaque',
                      hint: 'Ex.: Aproveite ofertas únicas na cidade!',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _actionLabelController,
                    style: TextStyle(color: tokens.title),
                    decoration: wizardInputDecoration(
                      context,
                      label: 'Texto do botão',
                      hint: 'Ex.: Explorar campanha',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 3,
                    style: TextStyle(color: tokens.title),
                    decoration: wizardInputDecoration(
                      context,
                      label: 'Descrição da temporada',
                      hint: 'Resumo do que os clientes vão encontrar...',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep1Visual(BuildContext context, WizardThemeTokens tokens) {
    final hasBannerImage =
        _bannerImageBytes != null || (_bannerImageUrl?.isNotEmpty ?? false);
    final hasCardImage =
        _cardImageBytes != null || (_cardImageUrl?.isNotEmpty ?? false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WizardSectionCard(
          title: 'COR E ESTILO VISUAL',
          subtitle:
              'Escolha a cor do banner/tema e a cor das letras. Adapta-se ao modo claro e escuro.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Cor do banner e tema',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: tokens.muted,
                      ),
                    ),
                  ),
                  if (_customBannerColor != null)
                    TextButton(
                      onPressed: () =>
                          setState(() => _customBannerColor = null),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: const Text(
                        'Usar padrão',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _availableColors.map((color) {
                  final activeColor = _customBannerColor ?? _selectedColor;
                  final selected =
                      activeColor.toARGB32() == color.toARGB32();
                  return GestureDetector(
                    onTap: () => setState(() {
                      _selectedColor = color;
                      _customBannerColor = color;
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? (tokens.isDark
                                    ? Colors.white
                                    : AppColors.darkTeal)
                              : tokens.border,
                          width: selected ? 3 : 1.5,
                        ),
                      ),
                      child: selected
                          ? Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: color.computeLuminance() > 0.65
                                  ? const Color(0xFF0F172A)
                                  : Colors.white,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Cor das letras do banner',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: tokens.muted,
                      ),
                    ),
                  ),
                  if (_customTextColor != null)
                    TextButton(
                      onPressed: () =>
                          setState(() => _customTextColor = null),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: const Text(
                        'Automático',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: const [
                  Color(0xFFFFFFFF), // Branco
                  Color(0xFFF6D365), // Dourado
                  Color(0xFFFDE047), // Amarelo
                  Color(0xFF7DD3FC), // Azul Celeste
                  Color(0xFF00F090), // Verde Neon
                  Color(0xFFF9A8D4), // Rosa Claro
                  Color(0xFFFDBA74), // Laranja Claro
                  Color(0xFF0F172A), // Preto / Escuro
                ].map((color) {
                  final selected =
                      _customTextColor?.toARGB32() == color.toARGB32();
                  return GestureDetector(
                    onTap: () => setState(() => _customTextColor = color),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? AppColors.primaryGreen
                              : tokens.border,
                          width: selected ? 3 : 1.5,
                        ),
                      ),
                      child: selected
                          ? Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: color.computeLuminance() > 0.55
                                  ? const Color(0xFF0F172A)
                                  : Colors.white,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text(
                'Formas decorativas do banner',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: tokens.muted,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: CampaignVisualShape.values.map((shape) {
                  final selected = _selectedShape == shape;
                  return ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(shape.label),
                    selected: selected,
                    selectedColor: tokens.chipSelectedBg,
                    backgroundColor: tokens.subtleBg,
                    checkmarkColor: tokens.brandGreen,
                    side: BorderSide(
                      color: selected ? tokens.brandGreen : tokens.border,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected ? tokens.brandGreen : tokens.body,
                    ),
                    onSelected: (_) => setState(() => _selectedShape = shape),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        WizardSectionCard(
          title: 'IMAGEM DO BANNER PRINCIPAL',
          subtitle:
              'Por padrão, a mesma foto também é usada no card da vitrine.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _useBannerImage,
                activeTrackColor: AppColors.primaryGreen,
                title: Text(
                  'Usar imagem no banner',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: tokens.title,
                  ),
                ),
                subtitle: Text(
                  _useBannerImage
                      ? 'Exibe a foto selecionada com acabamento temático.'
                      : 'Usa apenas degradê e formas geométricas da cor escolhida.',
                  style: TextStyle(fontSize: 11.5, color: tokens.muted),
                ),
                onChanged: (v) => setState(() => _useBannerImage = v),
              ),
              if (_useBannerImage) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: _pickBannerImage,
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.softGreenBg,
                          foregroundColor: tokens.brandGreen,
                        ),
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: Text(
                          hasBannerImage ? 'Trocar foto' : 'Escolher foto',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    if (hasBannerImage) ...[
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => setState(() {
                          _bannerImageBytes = null;
                          _bannerImageData = null;
                          _bannerImageUrl = null;
                        }),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFE11D48),
                          side: const BorderSide(color: Color(0x55E11D48)),
                        ),
                        icon: const Icon(Icons.delete_outline_rounded, size: 17),
                        label: const Text('Remover'),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Foto tela cheia'),
                      selected: _bannerImageLayout == CampaignImageLayout.full,
                      selectedColor: tokens.chipSelectedBg,
                      backgroundColor: tokens.subtleBg,
                      onSelected: (_) => setState(
                        () => _bannerImageLayout = CampaignImageLayout.full,
                      ),
                    ),
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Foto dividida'),
                      selected: _bannerImageLayout == CampaignImageLayout.split,
                      selectedColor: tokens.chipSelectedBg,
                      backgroundColor: tokens.subtleBg,
                      onSelected: (_) => setState(
                        () => _bannerImageLayout = CampaignImageLayout.split,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => setState(
                  () => _showCardImagePicker = !_showCardImagePicker,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Icon(
                        _showCardImagePicker
                            ? Icons.expand_less_rounded
                            : Icons.image_outlined,
                        size: 16,
                        color: tokens.brandGreen,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _showCardImagePicker
                              ? 'Ocultar foto separada do card'
                              : 'Usar foto diferente para o card da vitrine (opcional)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: tokens.brandGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_showCardImagePicker) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickCardImage,
                        icon: const Icon(Icons.photo_outlined, size: 17),
                        label: Text(
                          hasCardImage
                              ? 'Trocar foto do card'
                              : 'Escolher foto do card',
                        ),
                      ),
                    ),
                    if (hasCardImage) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Remover foto do card',
                        onPressed: () => setState(() {
                          _cardImageBytes = null;
                          _cardImageData = null;
                          _cardImageUrl = null;
                        }),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Color(0xFFE11D48),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStep2Publish(BuildContext context, WizardThemeTokens tokens) {
    final allCategories = <String>{
      ..._suggestedCategories,
      ..._selectedCategories,
    }.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WizardSectionCard(
          title: 'CATEGORIAS PARTICIPANTES',
          subtitle:
              '${_selectedCategories.length} selecionada(s) para filtrar produtos da campanha.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: allCategories.map((cat) {
                  final selected = _selectedCategories.contains(cat);
                  return FilterChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(cat),
                    selected: selected,
                    selectedColor: tokens.chipSelectedBg,
                    backgroundColor: tokens.subtleBg,
                    checkmarkColor: tokens.brandGreen,
                    side: BorderSide(
                      color: selected ? tokens.brandGreen : tokens.border,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected ? tokens.brandGreen : tokens.body,
                    ),
                    onSelected: (val) {
                      setState(() {
                        if (val) {
                          _selectedCategories.add(cat);
                        } else {
                          _selectedCategories.remove(cat);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newCategoryController,
                      style: TextStyle(color: tokens.title, fontSize: 13),
                      onSubmitted: (_) => _addCustomCategory(),
                      decoration: wizardInputDecoration(
                        context,
                        label: 'Adicionar outra categoria',
                        hint: 'Ex.: Perfumaria',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _addCustomCategory,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(48, 46),
                    ),
                    child: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        WizardSectionCard(
          title: 'PUBLICAÇÃO E CRONOGRAMA',
          subtitle:
              'Deixe sem data limite para manter inscrições abertas continuamente.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  SeasonLifecycleStatus.published,
                  SeasonLifecycleStatus.registrationsOpen,
                  SeasonLifecycleStatus.planned,
                  SeasonLifecycleStatus.ended,
                ].map((status) {
                  final selected = _lifecycleStatus == status;
                  final label = status == SeasonLifecycleStatus.planned
                      ? 'Rascunho'
                      : status.label;
                  return ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(label),
                    selected: selected,
                    selectedColor: tokens.chipSelectedBg,
                    backgroundColor: tokens.subtleBg,
                    checkmarkColor: tokens.brandGreen,
                    side: BorderSide(
                      color: selected ? tokens.brandGreen : tokens.border,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected ? tokens.brandGreen : tokens.body,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _lifecycleStatus = status;
                        _isActive =
                            status == SeasonLifecycleStatus.published ||
                            status == SeasonLifecycleStatus.scheduled;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _showInHeroCarousel,
                activeTrackColor: AppColors.primaryGreen,
                title: Text(
                  'Exibir no carrossel principal da Home',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: tokens.title,
                  ),
                ),
                subtitle: Text(
                  'Quando desligado, aparece apenas em Explore coleções.',
                  style: TextStyle(fontSize: 11.5, color: tokens.muted),
                ),
                onChanged: (v) => setState(() => _showInHeroCarousel = v),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _allowStoreParticipation,
                activeTrackColor: AppColors.primaryGreen,
                title: Text(
                  'Permitir participação das lojas',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: tokens.title,
                  ),
                ),
                subtitle: Text(
                  'Lojistas podem enviar produtos para aprovação administrativa.',
                  style: TextStyle(fontSize: 11.5, color: tokens.muted),
                ),
                onChanged: (v) =>
                    setState(() => _allowStoreParticipation = v),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _isActive,
                activeTrackColor: AppColors.primaryGreen,
                title: Text(
                  'Exibir coleção na vitrine pública',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: tokens.title,
                  ),
                ),
                onChanged: (v) => setState(() => _isActive = v),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => setState(
                  () => _showScheduleOptions = !_showScheduleOptions,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Icon(
                        _showScheduleOptions
                            ? Icons.expand_less_rounded
                            : Icons.calendar_month_outlined,
                        size: 16,
                        color: tokens.brandGreen,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _showScheduleOptions
                              ? 'Ocultar datas e regras'
                              : 'Definir datas e regras para lojistas (opcional)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: tokens.brandGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_showScheduleOptions) ...[
                const SizedBox(height: 8),
                _buildDateRow(
                  tokens: tokens,
                  label: 'Abertura das inscrições',
                  date: _registrationStartDate,
                  onTap: () => _pickAnyDate(
                    helpText: 'Abertura das inscrições',
                    current: _registrationStartDate,
                    onSelected: (d) => _registrationStartDate = d,
                  ),
                  onClear: () => setState(() => _registrationStartDate = null),
                ),
                const SizedBox(height: 8),
                _buildDateRow(
                  tokens: tokens,
                  label: 'Encerramento das inscrições',
                  date: _registrationEndDate,
                  onTap: () => _pickAnyDate(
                    helpText: 'Fim das inscrições',
                    current: _registrationEndDate,
                    minDate: _registrationStartDate,
                    onSelected: (d) => _registrationEndDate = d,
                  ),
                  onClear: () => setState(() => _registrationEndDate = null),
                ),
                const SizedBox(height: 8),
                _buildDateRow(
                  tokens: tokens,
                  label: 'Lançamento público',
                  date: _startDate,
                  onTap: () => _pickCampaignDate(isStartDate: true),
                  onClear: () => setState(() => _startDate = null),
                ),
                const SizedBox(height: 8),
                _buildDateRow(
                  tokens: tokens,
                  label: 'Encerramento da temporada',
                  date: _endDate,
                  onTap: () => _pickCampaignDate(isStartDate: false),
                  onClear: () => setState(() => _endDate = null),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _rulesController,
                  maxLines: 3,
                  style: TextStyle(color: tokens.title),
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Regras para lojistas (opcional)',
                    hint: 'Ex.: Mínimo de 10% de desconto e foto nítida.',
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDateRow({
    required WizardThemeTokens tokens,
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
    required VoidCallback onClear,
  }) {
    return Material(
      color: tokens.subtleBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            children: [
              Icon(
                Icons.calendar_month_rounded,
                color: tokens.brandGreen,
                size: 19,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: tokens.muted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      date == null
                          ? 'Sem data limite'
                          : _formatEditorDate(date),
                      style: TextStyle(
                        color: date == null ? tokens.muted : tokens.title,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              if (date != null)
                IconButton(
                  onPressed: onClear,
                  tooltip: 'Remover data',
                  icon: Icon(
                    Icons.close_rounded,
                    size: 17,
                    color: tokens.muted,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepTabPill extends StatelessWidget {
  const _StepTabPill({
    required this.index,
    required this.label,
    required this.icon,
    required this.selected,
    required this.completed,
    required this.onTap,
  });

  final int index;
  final String label;
  final IconData icon;
  final bool selected;
  final bool completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final bg = selected
        ? tokens.chipSelectedBg
        : (completed ? tokens.softGreenBg.withValues(alpha: 0.5) : tokens.subtleBg);
    final border = selected || completed ? tokens.brandGreen : tokens.border;
    final fg = selected || completed ? tokens.brandGreen : tokens.muted;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border.withValues(alpha: selected ? 1 : 0.4)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                completed ? Icons.check_circle_rounded : icon,
                size: 14,
                color: fg,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
