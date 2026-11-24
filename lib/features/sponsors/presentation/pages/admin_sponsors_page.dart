import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/adaptive_logo_box.dart';
import '../../../../core/widgets/step_wizard_sheet.dart';
import '../../../campaigns/data/datasources/campaigns_store.dart';
import '../../../campaigns/domain/entities/campaign.dart';
import '../../../product_search/data/datasources/cloudinary_image_uploader.dart';
import '../../../product_search/domain/entities/product_categories.dart';
import '../../../profile/data/repositories/store_repository.dart';
import '../../../profile/domain/entities/store_account_profile.dart';
import '../../data/repositories/sponsor_repository.dart';
import '../../domain/entities/sponsor.dart';
import '../widgets/side_menu_sponsors_carousel.dart';

class AdminSponsorsPage extends StatefulWidget {
  const AdminSponsorsPage({
    this.repository,
    this.storeRepository,
    super.key,
  });

  final SponsorDataSource? repository;
  final StoreManagementRepository? storeRepository;

  @override
  State<AdminSponsorsPage> createState() => _AdminSponsorsPageState();
}

class _AdminSponsorsPageState extends State<AdminSponsorsPage> {
  late final SponsorDataSource _repo;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SponsorRepository();
  }

  Stream<Map<String, StoreAccountProfile>>? _watchStoresStream() {
    if (widget.storeRepository is StoreRepository) {
      return (widget.storeRepository! as StoreRepository).watchStoreProfiles();
    }
    if (Firebase.apps.isNotEmpty) {
      return StoreRepository().watchStoreProfiles();
    }
    return null;
  }

  Future<void> _openEditor([Sponsor? existing]) async {
    final saved = await showModalBottomSheet<Sponsor>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (ctx) => _SponsorEditorSheet(
        existing: existing,
        storesStream: _watchStoresStream(),
      ),
    );

    if (saved == null) return;
    try {
      await _repo.saveSponsor(saved);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Patrocinador salvo com sucesso.'),
            backgroundColor: AppColors.darkTeal,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao salvar patrocinador: $error'),
            backgroundColor: const Color(0xFFE11D48),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  String _formatShortDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    return Scaffold(
      backgroundColor: tokens.sheetBg,
      appBar: AppBar(
        title: Text(
          'Patrocinadores do Menu',
          style: TextStyle(
            color: tokens.title,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: tokens.headerBg,
        foregroundColor: tokens.title,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: tokens.border),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Novo patrocinador',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: StreamBuilder<List<Sponsor>>(
        stream: _repo.watchSponsors(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Erro ao carregar patrocinadores: ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final sponsors = snapshot.data ?? const [];
          if (sponsors.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: tokens.softGreenBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.workspace_premium_outlined,
                        size: 34,
                        color: tokens.brandGreen,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Nenhum patrocinador cadastrado',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: tokens.title,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Cadastre marcas ou lojas parceiras para exibição no carrossel do menu lateral.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: tokens.muted),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: sponsors.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final sponsor = sponsors[index];
              final periodLabel = switch ((sponsor.startDate, sponsor.endDate)) {
                (final start?, final end?) =>
                  '${_formatShortDate(start)} - ${_formatShortDate(end)}',
                (final start?, null) => 'A partir de ${_formatShortDate(start)}',
                (null, final end?) => 'Até ${_formatShortDate(end)}',
                _ => null,
              };

              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tokens.cardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: sponsor.isActive
                        ? tokens.brandGreen.withValues(alpha: 0.45)
                        : tokens.border,
                  ),
                ),
                child: Row(
                  children: [
                    AdaptiveLogoBox(
                      imageUrl: sponsor.logoUrl,
                      size: 52,
                      borderRadius: 14,
                      borderColor: tokens.border,
                      fallbackIcon: Icons.storefront_rounded,
                      fallbackIconColor: tokens.brandGreen,
                      fallbackBackgroundColor: tokens.softGreenBg,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sponsor.name,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: tokens.title,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              if (sponsor.segment.trim().isNotEmpty)
                                sponsor.segment.trim(),
                              sponsor.hasLinkedStore
                                  ? 'Loja eTem vinculada'
                                  : sponsor.targetType.label,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.muted,
                            ),
                          ),
                          if (periodLabel != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              periodLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: tokens.brandGreen,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: sponsor.isActive,
                      activeTrackColor: AppColors.primaryGreen,
                      onChanged: (v) =>
                          _repo.toggleSponsorActive(sponsor.id, v),
                    ),
                    IconButton(
                      tooltip: 'Editar patrocinador',
                      icon: Icon(Icons.edit_outlined, color: tokens.title),
                      onPressed: () => _openEditor(sponsor),
                    ),
                    IconButton(
                      tooltip: 'Excluir patrocinador',
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Color(0xFFE11D48),
                      ),
                      onPressed: () => _repo.deleteSponsor(sponsor.id),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _SponsorEditorSheet extends StatefulWidget {
  const _SponsorEditorSheet({this.existing, this.storesStream});

  final Sponsor? existing;
  final Stream<Map<String, StoreAccountProfile>>? storesStream;

  @override
  State<_SponsorEditorSheet> createState() => _SponsorEditorSheetState();
}

class _SponsorEditorSheetState extends State<_SponsorEditorSheet> {
  static const _badgePresets = [
    'PATROCINADOR',
    'PARCEIRO',
    'APOIO',
    'DESTAQUE',
    'PATROCINADO',
  ];

  static const _actionPresets = [
    'Conhecer',
    'Conhecer marca',
    'Ver perfil',
    'Conhecer loja',
    'Explorar',
  ];

  static const _categorySuggestions = [
    ...featuredProductCategories,
    'Moda',
    'Beleza & Cuidados',
    'Lazer',
    'Presentes',
  ];

  static const _steps = [
    WizardStepMeta(
      title: 'Identidade & Segmento',
      shortLabel: 'Identidade',
      subtitle: 'Nome, segmento de atuação, apresentação e descrição completa.',
      icon: Icons.badge_outlined,
    ),
    WizardStepMeta(
      title: 'Canais & Vínculo',
      shortLabel: 'Canais',
      subtitle: 'Instagram, WhatsApp, site e vínculo opcional com loja no eTem.',
      icon: Icons.share_outlined,
      isOptional: true,
    ),
    WizardStepMeta(
      title: 'Fotos & Galeria',
      shortLabel: 'Fotos',
      subtitle: 'Foto/logotipo, capa do banner e galeria de fotos e campanhas.',
      icon: Icons.perm_media_outlined,
      isOptional: true,
    ),
    WizardStepMeta(
      title: 'Ordem & Publicação',
      shortLabel: 'Publicação',
      subtitle: 'Posição no carrossel, período de exibição e ativação.',
      icon: Icons.tune_rounded,
    ),
  ];

  final _step0FormKey = GlobalKey<FormState>();
  final ScrollController _scrollController = ScrollController();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _segmentCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _offerCtrl;
  late final TextEditingController _descriptionCtrl;
  late final TextEditingController _badgeCtrl;
  late final TextEditingController _actionCtrl;
  late final TextEditingController _instagramCtrl;
  late final TextEditingController _whatsappCtrl;
  late final TextEditingController _websiteCtrl;
  late final TextEditingController _targetValueCtrl;
  late final TextEditingController _logoUrlCtrl;
  late final TextEditingController _bannerUrlCtrl;

  int _currentStep = 0;
  late SponsorTargetType _targetType;
  late String _storeOwnerUid;
  late int _displayOrder;
  late bool _isActive;
  late List<String> _galleryUrls;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _uploadingLogo = false;
  bool _uploadingBanner = false;
  bool _uploadingGallery = false;

  late final Listenable _previewListenable;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _segmentCtrl = TextEditingController(text: existing?.segment ?? '');
    _titleCtrl = TextEditingController(text: existing?.title ?? '');
    _offerCtrl = TextEditingController(text: existing?.offerText ?? '');
    _descriptionCtrl = TextEditingController(
      text: existing?.description ?? '',
    );
    _badgeCtrl = TextEditingController(
      text: existing?.badge ?? 'PATROCINADOR',
    );
    _actionCtrl = TextEditingController(
      text: existing?.actionLabel ?? 'Conhecer',
    );
    _instagramCtrl = TextEditingController(text: existing?.instagram ?? '');
    _whatsappCtrl = TextEditingController(text: existing?.whatsapp ?? '');
    _websiteCtrl = TextEditingController(text: existing?.websiteUrl ?? '');
    _targetValueCtrl = TextEditingController(text: existing?.targetValue ?? '');
    _logoUrlCtrl = TextEditingController(text: existing?.logoUrl ?? '');
    _bannerUrlCtrl = TextEditingController(text: existing?.bannerUrl ?? '');

    _targetType = existing?.targetType ?? SponsorTargetType.institutional;
    _storeOwnerUid = existing?.storeOwnerUid ?? '';
    _displayOrder = existing?.displayOrder ?? 0;
    _isActive = existing?.isActive ?? true;
    _galleryUrls = List<String>.from(existing?.galleryUrls ?? const []);
    _startDate = existing?.startDate;
    _endDate = existing?.endDate;

    _previewListenable = Listenable.merge([
      _nameCtrl,
      _segmentCtrl,
      _titleCtrl,
      _offerCtrl,
      _descriptionCtrl,
      _badgeCtrl,
      _actionCtrl,
      _targetValueCtrl,
      _logoUrlCtrl,
      _bannerUrlCtrl,
    ]);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _nameCtrl.dispose();
    _segmentCtrl.dispose();
    _titleCtrl.dispose();
    _offerCtrl.dispose();
    _descriptionCtrl.dispose();
    _badgeCtrl.dispose();
    _actionCtrl.dispose();
    _instagramCtrl.dispose();
    _whatsappCtrl.dispose();
    _websiteCtrl.dispose();
    _targetValueCtrl.dispose();
    _logoUrlCtrl.dispose();
    _bannerUrlCtrl.dispose();
    super.dispose();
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

  bool _validateCurrentStep() {
    if (_currentStep == 0) {
      final form = _step0FormKey.currentState;
      if (form != null) return form.validate();
      return _nameCtrl.text.trim().isNotEmpty;
    }
    return true;
  }

  void _goToStep(int target) {
    if (target == _currentStep || target < 0 || target >= _steps.length) {
      return;
    }
    if (target > _currentStep && !_validateCurrentStep()) return;
    setState(() => _currentStep = target);
    _scrollToTop();
  }

  void _handleNext() {
    if (!_validateCurrentStep()) return;
    if (_currentStep < _steps.length - 1) {
      setState(() => _currentStep++);
      _scrollToTop();
    }
  }

  void _handlePrevious() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _scrollToTop();
    }
  }

  Sponsor _buildSponsorModel() {
    final trimmedName = _nameCtrl.text.trim();
    final trimmedTarget = _targetValueCtrl.text.trim();
    return Sponsor(
      id: widget.existing?.id ?? '',
      name: trimmedName.isEmpty ? 'Nome do patrocinador' : trimmedName,
      segment: _segmentCtrl.text.trim(),
      title: _titleCtrl.text.trim(),
      offerText: _offerCtrl.text.trim(),
      description: _descriptionCtrl.text.trim(),
      badge: _badgeCtrl.text.trim(),
      actionLabel: _actionCtrl.text.trim().isEmpty
          ? 'Conhecer'
          : _actionCtrl.text.trim(),
      logoUrl: _logoUrlCtrl.text.trim(),
      bannerUrl: _bannerUrlCtrl.text.trim(),
      instagram: _instagramCtrl.text.trim(),
      whatsapp: _whatsappCtrl.text.trim(),
      websiteUrl: _websiteCtrl.text.trim(),
      galleryUrls: List<String>.unmodifiable(_galleryUrls),
      targetType: _targetType,
      targetValue: trimmedTarget,
      storeOwnerUid: _storeOwnerUid.trim().isNotEmpty
          ? _storeOwnerUid.trim()
          : (_targetType == SponsorTargetType.store ? trimmedTarget : ''),
      displayOrder: _displayOrder,
      isActive: _isActive,
      startDate: _startDate,
      endDate: _endDate,
    );
  }

  Future<void> _uploadImage({
    required TextEditingController controller,
    required String folder,
    required ValueChanged<bool> setLoading,
  }) async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 80,
    );
    if (picked == null) return;
    setState(() => setLoading(true));
    try {
      final bytes = await picked.readAsBytes();
      final res = await CloudinaryImageUploader.upload(
        bytes: bytes,
        fileName: picked.name,
        folder: folder,
        tags: const ['sponsor'],
      );
      controller.text = res.secureUrl;
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro no upload da imagem: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => setLoading(false));
    }
  }

  Future<void> _addGalleryImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1400,
      imageQuality: 82,
    );
    if (picked == null) return;
    setState(() => _uploadingGallery = true);
    try {
      final bytes = await picked.readAsBytes();
      final res = await CloudinaryImageUploader.upload(
        bytes: bytes,
        fileName: picked.name,
        folder: 'etem/sponsors/gallery',
        tags: const ['sponsor', 'gallery'],
      );
      if (mounted) {
        setState(() => _galleryUrls = [..._galleryUrls, res.secureUrl]);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao enviar foto da galeria: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingGallery = false);
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial =
        (isStart ? _startDate : _endDate) ??
        (isStart ? DateTime.now() : (_startDate ?? DateTime.now()));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2032),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(picked)) {
          _endDate = picked;
        }
      } else {
        _endDate = picked;
      }
    });
  }

  void _applyStorePreset(String uid, StoreAccountProfile profile) {
    setState(() {
      _storeOwnerUid = uid;
      _targetValueCtrl.text = profile.name;
      if (_nameCtrl.text.trim().isEmpty || widget.existing == null) {
        _nameCtrl.text = profile.name;
      }
      if (_descriptionCtrl.text.trim().isEmpty &&
          profile.description.trim().isNotEmpty) {
        _descriptionCtrl.text = profile.description.trim();
      }
      if (_offerCtrl.text.trim().isEmpty &&
          profile.description.trim().isNotEmpty) {
        _offerCtrl.text = profile.description.trim();
      }
      if (_whatsappCtrl.text.trim().isEmpty &&
          profile.phone.trim().isNotEmpty) {
        _whatsappCtrl.text = profile.phone.trim();
      }
      if (_logoUrlCtrl.text.trim().isEmpty &&
          profile.logoUrl.trim().isNotEmpty) {
        _logoUrlCtrl.text = profile.logoUrl.trim();
      }
      if (_bannerUrlCtrl.text.trim().isEmpty &&
          profile.coverPhotoUrl.trim().isNotEmpty) {
        _bannerUrlCtrl.text = profile.coverPhotoUrl.trim();
      }
    });
  }

  void _applyCampaignPreset(Campaign campaign) {
    setState(() {
      _targetValueCtrl.text = campaign.id;
      if (_nameCtrl.text.trim().isEmpty) {
        _nameCtrl.text = campaign.title;
      }
      if (_offerCtrl.text.trim().isEmpty &&
          campaign.subtitle.trim().isNotEmpty) {
        _offerCtrl.text = campaign.subtitle.trim();
      }
      if (_bannerUrlCtrl.text.trim().isEmpty &&
          campaign.bannerImageUrl.trim().isNotEmpty) {
        _bannerUrlCtrl.text = campaign.bannerImageUrl.trim();
      }
    });
  }

  void _submit() {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _currentStep = 0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _step0FormKey.currentState?.validate();
      });
      return;
    }
    Navigator.pop(context, _buildSponsorModel());
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Sem restrição';
    return '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  IconData _iconForTarget(SponsorTargetType type) => switch (type) {
    SponsorTargetType.institutional => Icons.workspace_premium_outlined,
    SponsorTargetType.store => Icons.storefront_rounded,
    SponsorTargetType.product => Icons.shopping_bag_outlined,
    SponsorTargetType.promotion => Icons.local_offer_outlined,
    SponsorTargetType.campaign => Icons.auto_awesome_rounded,
    SponsorTargetType.collection => Icons.collections_bookmark_outlined,
    SponsorTargetType.category => Icons.grid_view_rounded,
    SponsorTargetType.url => Icons.open_in_new_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final isNarrow = MediaQuery.sizeOf(context).width < 430;

    return StepWizardSheet(
      title: widget.existing == null
          ? 'Novo Patrocinador'
          : 'Editar ${widget.existing!.name}',
      headerIcon: Icons.workspace_premium_rounded,
      steps: _steps,
      currentStep: _currentStep,
      onSelectStep: _goToStep,
      onCancel: () => Navigator.pop(context),
      onPrevious: _handlePrevious,
      onNext: _handleNext,
      onSubmit: _submit,
      saveLabel: 'Salvar patrocinador',
      scrollController: _scrollController,
      topBanner: _currentStep >= 1 ? _buildLivePreviewCard(tokens) : null,
      stepBody: switch (_currentStep) {
        0 => _buildIdentityStep(context, tokens),
        1 => _buildChannelsStep(context, tokens),
        2 => _buildMediaStep(context, tokens, isNarrow),
        _ => _buildSchedulingStep(context, tokens),
      },
    );
  }

  Widget _buildLivePreviewCard(WizardThemeTokens tokens) {
    return WizardSectionCard(
      title: 'PRÉVIA NO MENU LATERAL',
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: _isActive ? tokens.softGreenBg : tokens.subtleBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: _isActive
                ? tokens.brandGreen.withValues(alpha: 0.45)
                : tokens.border,
          ),
        ),
        child: Text(
          _isActive ? 'Ativo no menu' : 'Oculto',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: _isActive ? tokens.brandGreen : tokens.muted,
          ),
        ),
      ),
      child: ListenableBuilder(
        listenable: _previewListenable,
        builder: (context, _) => SizedBox(
          height: 132,
          child: SponsorBannerCard(sponsor: _buildSponsorModel()),
        ),
      ),
    );
  }

  Widget _buildIdentityStep(BuildContext context, WizardThemeTokens tokens) {
    return Form(
      key: _step0FormKey,
      child: Column(
        children: [
          WizardSectionCard(
            title: 'QUEM É O PATROCINADOR',
            subtitle:
                'Pode ser uma pessoa, profissional autônomo, academia, clínica, restaurante ou empresa.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _nameCtrl,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Nome da marca, empresa ou profissional *',
                    hint: 'Ex: Studio Fit, Dra. Ana Clínica, João Silva',
                    prefixIcon: const Icon(Icons.business_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Informe o nome do patrocinador'
                      : null,
                ),
                const SizedBox(height: 14),
                Text(
                  'Segmento de atuação',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: tokens.muted,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: Sponsor.segmentPresets.map((seg) {
                    final selected = _segmentCtrl.text.trim() == seg;
                    return ChoiceChip(
                      showCheckmark: false,
                      label: Text(seg),
                      selected: selected,
                      selectedColor: tokens.softGreenBg,
                      backgroundColor: tokens.subtleBg,
                      side: BorderSide(
                        color: selected ? tokens.brandGreen : tokens.border,
                      ),
                      labelStyle: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: selected ? tokens.brandGreen : tokens.title,
                      ),
                      onSelected: (_) =>
                          setState(() => _segmentCtrl.text = seg),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _segmentCtrl,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Segmento personalizado',
                    hint: 'Ex: Academia, Clínica, Influenciador, Restaurante',
                    prefixIcon: const Icon(Icons.category_outlined),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          WizardSectionCard(
            title: 'APRESENTAÇÃO & DESCRIÇÃO',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _offerCtrl,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Frase curta no banner do menu',
                    hint: 'Ex: Treinamento funcional e bem-estar no centro',
                    prefixIcon: const Icon(Icons.short_text_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionCtrl,
                  maxLines: 3,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Sobre a marca ou profissional (perfil completo)',
                    hint: 'Conte a trajetória, serviços, diferenciais e atuação...',
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Identificação no banner',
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
                  children: _badgePresets.map((preset) {
                    final selected =
                        _badgeCtrl.text.trim().toUpperCase() == preset;
                    return ChoiceChip(
                      showCheckmark: false,
                      label: Text(preset),
                      selected: selected,
                      selectedColor: tokens.softGreenBg,
                      backgroundColor: tokens.subtleBg,
                      side: BorderSide(
                        color: selected ? tokens.brandGreen : tokens.border,
                      ),
                      labelStyle: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: selected ? tokens.brandGreen : tokens.muted,
                      ),
                      onSelected: (_) =>
                          setState(() => _badgeCtrl.text = preset),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _badgeCtrl,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'Etiqueta',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _actionCtrl,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'Botão do card',
                          hint: 'Ex: Conhecer',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _actionPresets.map((label) {
                    return ActionChip(
                      label: Text(
                        label,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: tokens.title,
                        ),
                      ),
                      backgroundColor: tokens.subtleBg,
                      side: BorderSide(color: tokens.border),
                      onPressed: () => setState(() => _actionCtrl.text = label),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChannelsStep(BuildContext context, WizardThemeTokens tokens) {
    return Column(
      children: [
        WizardSectionCard(
          title: 'CANAIS DIRETOS NO PERFIL',
          subtitle:
              'Aparecem como botões clicáveis na página de perfil do patrocinador.',
          child: Column(
            children: [
              TextFormField(
                controller: _instagramCtrl,
                decoration: wizardInputDecoration(
                  context,
                  label: 'Instagram (opcional)',
                  hint: 'Ex: @suamarca ou https://instagram.com/suamarca',
                  prefixIcon: const Icon(Icons.camera_alt_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _whatsappCtrl,
                keyboardType: TextInputType.phone,
                decoration: wizardInputDecoration(
                  context,
                  label: 'WhatsApp (opcional)',
                  hint: 'Ex: (75) 99999-0000',
                  prefixIcon: const Icon(Icons.chat_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _websiteCtrl,
                keyboardType: TextInputType.url,
                decoration: wizardInputDecoration(
                  context,
                  label: 'Site oficial (opcional)',
                  hint: 'Ex: https://suamarca.com.br',
                  prefixIcon: const Icon(Icons.language_rounded),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        WizardSectionCard(
          title: 'LOJA NO ETEM OU VÍNCULO EXTRA (OPCIONAL)',
          subtitle:
              'Se o patrocinador também vender no eTem, vincule sua loja para exibir o botão "Conhecer produtos".',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: SponsorTargetType.values.map((type) {
                  final selected = _targetType == type;
                  return ChoiceChip(
                    showCheckmark: false,
                    avatar: Icon(
                      _iconForTarget(type),
                      size: 16,
                      color: selected ? Colors.white : tokens.title,
                    ),
                    label: Text(type.label),
                    selected: selected,
                    selectedColor: AppColors.primaryGreen,
                    backgroundColor: tokens.subtleBg,
                    side: BorderSide(
                      color: selected ? AppColors.primaryGreen : tokens.border,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : tokens.title,
                    ),
                    onSelected: (_) => setState(() {
                      _targetType = type;
                      if (type == SponsorTargetType.institutional) {
                        _storeOwnerUid = '';
                      }
                    }),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              if (_targetType == SponsorTargetType.store)
                _buildStoreTargetPicker(context)
              else if (_targetType == SponsorTargetType.category)
                _buildCategoryTargetPicker(context, tokens)
              else if (_targetType == SponsorTargetType.campaign)
                _buildCampaignTargetPicker(context)
              else if (_targetType == SponsorTargetType.product ||
                  _targetType == SponsorTargetType.promotion ||
                  _targetType == SponsorTargetType.collection)
                _buildShowcaseTargetInput(context, tokens)
              else if (_targetType == SponsorTargetType.url)
                TextFormField(
                  controller: _targetValueCtrl,
                  keyboardType: TextInputType.url,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Link externo adicional',
                    hint: 'https://sualoja.com.br',
                    prefixIcon: const Icon(Icons.link_rounded),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildShowcaseTargetInput(
    BuildContext context,
    WizardThemeTokens tokens,
  ) {
    final (label, hint, chips) = switch (_targetType) {
      SponsorTargetType.product => (
        'Nome ou termo do produto em destaque',
        'Ex: Tênis casual, Fone Bluetooth',
        const ['Tênis', 'Cafeteira', 'Smartphone', 'Mochila'],
      ),
      SponsorTargetType.promotion => (
        'Título ou filtro da promoção',
        'Ex: 30% OFF, Queima de estoque, Frete grátis',
        const ['Oferta do dia', 'Até 30% OFF', 'Menor preço'],
      ),
      _ => (
        'Nome da coleção de produtos',
        'Ex: Linha Verão, Kit Volta às Aulas, Esporte',
        const ['Linha Verão', 'Moda Urbana', 'Casa & Mesa', 'Esporte'],
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: chips.map((suggestion) {
            final selected = _targetValueCtrl.text.trim() == suggestion;
            return ChoiceChip(
              showCheckmark: false,
              label: Text(suggestion),
              selected: selected,
              selectedColor: tokens.softGreenBg,
              backgroundColor: tokens.subtleBg,
              side: BorderSide(
                color: selected ? tokens.brandGreen : tokens.border,
              ),
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? tokens.brandGreen : tokens.title,
              ),
              onSelected: (_) => setState(() {
                _targetValueCtrl.text = suggestion;
                if (_nameCtrl.text.trim().isEmpty) {
                  _nameCtrl.text = suggestion;
                }
              }),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _targetValueCtrl,
          decoration: wizardInputDecoration(
            context,
            label: label,
            hint: hint,
            prefixIcon: Icon(_iconForTarget(_targetType)),
          ),
        ),
      ],
    );
  }

  Widget _buildMediaStep(
    BuildContext context,
    WizardThemeTokens tokens,
    bool isNarrow,
  ) {
    return Column(
      children: [
        WizardSectionCard(
          title: 'FOTO, LOGOTIPO E CAPA (CLOUDINARY)',
          subtitle:
              'Envie a foto/logotipo principal e uma imagem de capa para o banner e perfil.',
          child: isNarrow
              ? Column(
                  children: [
                    _MediaUploadTile(
                      label: 'Foto ou Logotipo',
                      hint: 'Marca, retrato ou logo quadrada',
                      imageUrl: _logoUrlCtrl.text.trim(),
                      isBanner: false,
                      uploading: _uploadingLogo,
                      onUpload: () => _uploadImage(
                        controller: _logoUrlCtrl,
                        folder: 'etem/sponsors/logo',
                        setLoading: (v) => _uploadingLogo = v,
                      ),
                      onClear: _logoUrlCtrl.text.trim().isEmpty
                          ? null
                          : () => setState(() => _logoUrlCtrl.clear()),
                    ),
                    const SizedBox(height: 12),
                    _MediaUploadTile(
                      label: 'Banner de capa (opcional)',
                      hint: 'Fundo horizontal do card e cabeçalho',
                      imageUrl: _bannerUrlCtrl.text.trim(),
                      isBanner: true,
                      uploading: _uploadingBanner,
                      onUpload: () => _uploadImage(
                        controller: _bannerUrlCtrl,
                        folder: 'etem/sponsors/banner',
                        setLoading: (v) => _uploadingBanner = v,
                      ),
                      onClear: _bannerUrlCtrl.text.trim().isEmpty
                          ? null
                          : () => setState(() => _bannerUrlCtrl.clear()),
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      child: _MediaUploadTile(
                        label: 'Foto / Logotipo',
                        hint: 'Formato quadrado ou retrato',
                        imageUrl: _logoUrlCtrl.text.trim(),
                        isBanner: false,
                        uploading: _uploadingLogo,
                        onUpload: () => _uploadImage(
                          controller: _logoUrlCtrl,
                          folder: 'etem/sponsors/logo',
                          setLoading: (v) => _uploadingLogo = v,
                        ),
                        onClear: _logoUrlCtrl.text.trim().isEmpty
                            ? null
                            : () => setState(() => _logoUrlCtrl.clear()),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MediaUploadTile(
                        label: 'Banner (opcional)',
                        hint: 'Fundo horizontal',
                        imageUrl: _bannerUrlCtrl.text.trim(),
                        isBanner: true,
                        uploading: _uploadingBanner,
                        onUpload: () => _uploadImage(
                          controller: _bannerUrlCtrl,
                          folder: 'etem/sponsors/banner',
                          setLoading: (v) => _uploadingBanner = v,
                        ),
                        onClear: _bannerUrlCtrl.text.trim().isEmpty
                            ? null
                            : () => setState(() => _bannerUrlCtrl.clear()),
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 14),
        WizardSectionCard(
          title: 'GALERIA DE FOTOS E CAMPANHAS',
          subtitle:
              'Adicione fotos do espaço, eventos ou campanhas para exibir no perfil do patrocinador.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_galleryUrls.isNotEmpty) ...[
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var i = 0; i < _galleryUrls.length; i++)
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 84,
                              height: 70,
                              color: tokens.subtleBg,
                              child: Image.network(
                                _galleryUrls[i],
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.broken_image_outlined,
                                  color: tokens.muted,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: InkWell(
                              onTap: () => setState(() {
                                _galleryUrls = [..._galleryUrls]..removeAt(i);
                              }),
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _uploadingGallery ? null : _addGalleryImage,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.brandGreen,
                    side: BorderSide(
                      color: tokens.brandGreen.withValues(alpha: 0.5),
                    ),
                    minimumSize: const Size.fromHeight(42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: _uploadingGallery
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(
                    _uploadingGallery
                        ? 'Enviando foto...'
                        : 'Adicionar foto à galeria (${_galleryUrls.length})',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSchedulingStep(BuildContext context, WizardThemeTokens tokens) {
    return WizardSectionCard(
      title: 'EXIBIÇÃO E AGENDAMENTO',
      subtitle: 'Defina prioridade no carrossel, período de exibição e visibilidade.',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Posição no carrossel',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: tokens.title,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Menor número aparece primeiro',
                      style: TextStyle(fontSize: 11.5, color: tokens.muted),
                    ),
                  ],
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: tokens.subtleBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: tokens.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: _displayOrder > 0
                          ? () => setState(() => _displayOrder--)
                          : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        '$_displayOrder',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: tokens.title,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() => _displayOrder++),
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _DatePickerBox(
                  label: 'Início (opcional)',
                  value: _formatDate(_startDate),
                  hasDate: _startDate != null,
                  onTap: () => _pickDate(isStart: true),
                  onClear: _startDate == null
                      ? null
                      : () => setState(() => _startDate = null),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DatePickerBox(
                  label: 'Término (opcional)',
                  value: _formatDate(_endDate),
                  hasDate: _endDate != null,
                  onTap: () => _pickDate(isStart: false),
                  onClear: _endDate == null
                      ? null
                      : () => setState(() => _endDate = null),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Exibir patrocinador no menu lateral',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: tokens.title,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Quando desligado, fica salvo apenas em rascunho.',
                      style: TextStyle(fontSize: 12, color: tokens.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Switch.adaptive(
                value: _isActive,
                activeTrackColor: AppColors.primaryGreen,
                onChanged: (v) => setState(() => _isActive = v),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStoreTargetPicker(BuildContext context) {
    final stream = widget.storesStream;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (stream != null)
          StreamBuilder<Map<String, StoreAccountProfile>>(
            stream: stream,
            builder: (context, snap) {
              final entries =
                  (snap.data ?? const <String, StoreAccountProfile>{}).entries
                      .where((e) => e.value.name.trim().isNotEmpty)
                      .toList()
                    ..sort(
                      (a, b) => a.value.name.compareTo(b.value.name),
                    );
              if (entries.isEmpty) {
                return const SizedBox.shrink();
              }
              final selectedUid =
                  entries.any((e) => e.key == _storeOwnerUid)
                  ? _storeOwnerUid
                  : null;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: selectedUid,
                  decoration: wizardInputDecoration(
                    context,
                    label:
                        'Selecionar loja cadastrada (preenchimento automático)',
                    prefixIcon: const Icon(Icons.storefront_rounded),
                  ),
                  items: entries
                      .map(
                        (entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(
                            entry.value.city.trim().isNotEmpty
                                ? '${entry.value.name} · ${entry.value.city}'
                                : entry.value.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (uid) {
                    if (uid == null) return;
                    final match = entries.firstWhere((e) => e.key == uid);
                    _applyStorePreset(uid, match.value);
                  },
                ),
              );
            },
          ),
        TextFormField(
          controller: _targetValueCtrl,
          onChanged: (val) {
            if (_storeOwnerUid.isEmpty) {
              _storeOwnerUid = val.trim();
            }
          },
          decoration: wizardInputDecoration(
            context,
            label: 'Nome ou UID da loja vinculada',
            hint: 'Preenchido automaticamente ao selecionar acima',
            prefixIcon: const Icon(Icons.badge_outlined),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryTargetPicker(
    BuildContext context,
    WizardThemeTokens tokens,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _categorySuggestions.map((category) {
            final selected = _targetValueCtrl.text.trim() == category;
            return ChoiceChip(
              showCheckmark: false,
              label: Text(category),
              selected: selected,
              selectedColor: tokens.softGreenBg,
              backgroundColor: tokens.subtleBg,
              side: BorderSide(
                color: selected ? tokens.brandGreen : tokens.border,
              ),
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? tokens.brandGreen : tokens.title,
              ),
              onSelected: (_) => setState(() {
                _targetValueCtrl.text = category;
                if (_nameCtrl.text.trim().isEmpty) {
                  _nameCtrl.text = category;
                }
              }),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _targetValueCtrl,
          decoration: wizardInputDecoration(
            context,
            label: 'Categoria de busca ao clicar',
            hint: 'Ex: Eletrônicos, Mercado, Farmácia',
            prefixIcon: const Icon(Icons.category_outlined),
          ),
        ),
      ],
    );
  }

  Widget _buildCampaignTargetPicker(BuildContext context) {
    final seasons = CampaignsStore.campaignsNotifier.value;
    final matchingSeason = seasons.cast<Campaign?>().firstWhere(
      (c) => c != null && c.id == _targetValueCtrl.text.trim(),
      orElse: () => null,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (seasons.isNotEmpty) ...[
          DropdownButtonFormField<Campaign>(
            isExpanded: true,
            initialValue: matchingSeason,
            decoration: wizardInputDecoration(
              context,
              label: 'Escolher temporada / campanha',
              prefixIcon: const Icon(Icons.auto_awesome_outlined),
            ),
            items: seasons
                .map(
                  (c) => DropdownMenuItem(
                    value: c,
                    child: Text(
                      '${c.iconEmoji} ${c.title}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (campaign) {
              if (campaign != null) {
                _applyCampaignPreset(campaign);
              }
            },
          ),
          const SizedBox(height: 12),
        ],
        TextFormField(
          controller: _targetValueCtrl,
          decoration: wizardInputDecoration(
            context,
            label: 'ID ou nome da temporada',
            hint: 'Ex: campaign-verao',
            prefixIcon: const Icon(Icons.event_note_outlined),
          ),
        ),
      ],
    );
  }
}

class _MediaUploadTile extends StatelessWidget {
  const _MediaUploadTile({
    required this.label,
    required this.hint,
    required this.imageUrl,
    required this.isBanner,
    required this.uploading,
    required this.onUpload,
    this.onClear,
  });

  final String label;
  final String hint;
  final String imageUrl;
  final bool isBanner;
  final bool uploading;
  final VoidCallback onUpload;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final hasImage = imageUrl.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.subtleBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasImage
              ? tokens.brandGreen.withValues(alpha: 0.5)
              : tokens.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: isBanner ? 68 : 48,
                height: 48,
                decoration: BoxDecoration(
                  color: tokens.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: tokens.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: hasImage
                    ? Image.network(
                        imageUrl,
                        fit: isBanner ? BoxFit.cover : BoxFit.contain,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.broken_image_outlined,
                          color: tokens.muted,
                        ),
                      )
                    : Icon(
                        isBanner
                            ? Icons.panorama_outlined
                            : Icons.image_outlined,
                        color: tokens.brandGreen,
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: tokens.title,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hint,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: tokens.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: uploading ? null : onUpload,
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.softGreenBg,
                    foregroundColor: tokens.title,
                    minimumSize: const Size.fromHeight(38),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: uploading
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          hasImage
                              ? Icons.swap_horiz_rounded
                              : Icons.cloud_upload_outlined,
                          size: 17,
                        ),
                  label: Text(
                    uploading
                        ? 'Enviando...'
                        : (hasImage ? 'Trocar imagem' : 'Enviar imagem'),
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (onClear != null) ...[
                const SizedBox(width: 6),
                IconButton(
                  tooltip: 'Remover imagem',
                  onPressed: onClear,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: Color(0xFFE11D48),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _DatePickerBox extends StatelessWidget {
  const _DatePickerBox({
    required this.label,
    required this.value,
    required this.hasDate,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final String value;
  final bool hasDate;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: tokens.subtleBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasDate
                ? tokens.brandGreen.withValues(alpha: 0.5)
                : tokens.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: hasDate ? tokens.brandGreen : tokens.muted,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: tokens.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: hasDate ? tokens.title : tokens.muted,
                    ),
                  ),
                ],
              ),
            ),
            if (onClear != null)
              InkWell(
                onTap: onClear,
                child: Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: tokens.muted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
