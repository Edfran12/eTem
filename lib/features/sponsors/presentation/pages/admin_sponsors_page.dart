import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/account_access_dialog.dart';
import '../../../../core/widgets/adaptive_logo_box.dart';
import '../../../../core/widgets/step_wizard_sheet.dart';
import '../../../authentication/data/auth_gateway.dart';
import '../../../campaigns/data/datasources/campaigns_store.dart';
import '../../../campaigns/domain/entities/campaign.dart';
import '../../../product_search/data/datasources/cloudinary_image_uploader.dart';
import '../../../product_search/domain/entities/product_categories.dart';
import '../../../profile/data/repositories/admin_store_provisioning_service.dart';
import '../../../profile/data/repositories/store_repository.dart';
import '../../../profile/domain/entities/store_account_profile.dart';
import '../../data/repositories/sponsor_repository.dart';
import '../../domain/entities/sponsor.dart';
import '../widgets/side_menu_sponsors_carousel.dart';

class AdminSponsorsPage extends StatefulWidget {
  const AdminSponsorsPage({
    this.repository,
    this.storeRepository,
    this.provisioningGateway,
    this.sponsorOwnerUid,
    super.key,
  });

  final SponsorDataSource? repository;
  final StoreManagementRepository? storeRepository;
  final AdminStoreProvisioningGateway? provisioningGateway;
  final String? sponsorOwnerUid;

  @override
  State<AdminSponsorsPage> createState() => _AdminSponsorsPageState();
}

class _AdminSponsorsPageState extends State<AdminSponsorsPage> {
  late final SponsorDataSource _repo;
  List<Sponsor> _latestSponsors = const [];

  bool get _isSponsorSelfService =>
      widget.sponsorOwnerUid != null && widget.sponsorOwnerUid!.trim().isNotEmpty;

  AdminStoreProvisioningGateway? get _provisioning {
    if (widget.provisioningGateway != null) return widget.provisioningGateway;
    if (Firebase.apps.isNotEmpty) {
      return FirebaseAdminStoreProvisioningService();
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SponsorRepository();
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? const Color(0xFFE11D48) : AppColors.darkTeal,
        behavior: SnackBarBehavior.floating,
      ),
    );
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
    final allowLoginProvision =
        !_isSponsorSelfService && existing == null && _provisioning != null;
    final saved = await showModalBottomSheet<_SponsorEditorResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (ctx) => _SponsorEditorSheet(
        existing: existing,
        storesStream: _watchStoresStream(),
        allowLoginProvision: allowLoginProvision,
        isSelfService: _isSponsorSelfService,
      ),
    );

    if (saved == null) return;
    try {
      final email = saved.loginEmail?.trim() ?? '';
      final password = saved.loginPassword ?? '';
      if (existing == null &&
          email.isNotEmpty &&
          password.isNotEmpty &&
          _provisioning != null) {
        final created = await _provisioning!.createSponsorAccount(
          accountName: saved.sponsor.name,
          email: email,
          password: password,
          sponsor: saved.sponsor,
          sponsorRepository: _repo,
        );
        _showSnack(
          'Patrocinador "${created.sponsor.name}" salvo com login ${created.account.email}!',
        );
      } else {
        await _repo.saveSponsor(saved.sponsor);
        _showSnack('Patrocinador salvo com sucesso.');
      }
    } catch (error) {
      _showSnack('Erro ao salvar patrocinador: $error', isError: true);
    }
  }

  Future<void> _openBatchSponsorsDialog() async {
    final gateway = _provisioning;
    if (gateway == null) {
      _showSnack(
        'Serviço de logins indisponível sem Firebase inicializado.',
        isError: true,
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (_) => _BatchSponsorsDialog(
        existingSponsors: _latestSponsors,
        gateway: gateway,
        sponsorRepo: _repo,
        onFinished: (message, {bool isError = false}) =>
            _showSnack(message, isError: isError),
      ),
    );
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
          _isSponsorSelfService
              ? 'Meu Perfil de Patrocinador'
              : 'Patrocinadores do Menu',
          style: TextStyle(
            color: tokens.title,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: tokens.headerBg,
        foregroundColor: tokens.title,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (!_isSponsorSelfService && _provisioning != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                onPressed: _openBatchSponsorsDialog,
                icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                label: const Text('Gerar 5 padrão'),
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: tokens.border),
        ),
      ),
      floatingActionButton: _isSponsorSelfService
          ? null
          : FloatingActionButton.extended(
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
          final allSponsors = snapshot.data ?? const [];
          _latestSponsors = allSponsors;
          final sponsors = _isSponsorSelfService
              ? allSponsors
                    .where((s) => s.ownerUid == widget.sponsorOwnerUid!.trim())
                    .toList()
              : allSponsors;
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
                      _isSponsorSelfService
                          ? 'Nenhum perfil vinculado a esta conta'
                          : 'Nenhum patrocinador cadastrado',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: tokens.title,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isSponsorSelfService
                          ? 'Peça ao administrador para vincular seu e-mail de patrocinador.'
                          : 'Cadastre marcas ou gere 5 patrocinadores completos com logins em 1 toque.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: tokens.muted),
                    ),
                    if (!_isSponsorSelfService && _provisioning != null) ...[
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _openBatchSponsorsDialog,
                        icon: const Icon(Icons.auto_awesome_rounded),
                        label: const Text('Gerar 5 patrocinadores com login'),
                      ),
                    ],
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
                          if (sponsor.ownerEmail.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Login: ${sponsor.ownerEmail}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: tokens.brandGreen,
                              ),
                            ),
                          ],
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
                    if (!_isSponsorSelfService &&
                        _provisioning != null &&
                        (sponsor.ownerEmail.trim().isNotEmpty ||
                            sponsor.ownerUid.trim().isNotEmpty))
                      IconButton(
                        tooltip: 'Configurar acesso (E-mail/Senha)',
                        icon: Icon(
                          Icons.vpn_key_outlined,
                          color: tokens.brandGreen,
                        ),
                        onPressed: () => showAccountAccessDialog(
                          context,
                          ownerUid: sponsor.ownerUid,
                          entityLabel: sponsor.name,
                          account: sponsor.ownerEmail.trim().isEmpty
                              ? null
                              : ManagedAccount(
                                  uid: sponsor.ownerUid,
                                  email: sponsor.ownerEmail,
                                  displayName: sponsor.name,
                                  role: 'sponsor',
                                ),
                          fallbackEmail: sponsor.ownerEmail,
                          gateway: _provisioning!,
                          onMessage: _showSnack,
                        ),
                      ),
                    if (!_isSponsorSelfService)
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
                    if (!_isSponsorSelfService)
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

class _SponsorEditorResult {
  const _SponsorEditorResult({
    required this.sponsor,
    this.loginEmail,
    this.loginPassword,
  });

  final Sponsor sponsor;
  final String? loginEmail;
  final String? loginPassword;
}

class _SponsorEditorSheet extends StatefulWidget {
  const _SponsorEditorSheet({
    this.existing,
    this.storesStream,
    this.allowLoginProvision = false,
    this.isSelfService = false,
  });

  final Sponsor? existing;
  final Stream<Map<String, StoreAccountProfile>>? storesStream;
  final bool allowLoginProvision;
  final bool isSelfService;

  @override
  State<_SponsorEditorSheet> createState() => _SponsorEditorSheetState();
}

class _SponsorEditorSheetState extends State<_SponsorEditorSheet> {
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
  late final TextEditingController _activityTypeCtrl;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _hoursCtrl;
  late final TextEditingController _instagramCtrl;
  late final TextEditingController _whatsappCtrl;
  late final TextEditingController _websiteCtrl;
  late final TextEditingController _targetValueCtrl;
  late final TextEditingController _logoUrlCtrl;
  late final TextEditingController _bannerUrlCtrl;
  late final TextEditingController _loginEmailCtrl;
  late final TextEditingController _loginPasswordCtrl;

  int _currentStep = 0;
  late SponsorTargetType _targetType;
  late String _storeOwnerUid;
  late int _displayOrder;
  late bool _isActive;
  late bool _isManualSegment;
  late bool _showSegmentOptions;
  late String _offeringsMode;
  late List<String> _offerings;
  late List<String> _galleryUrls;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _createLogin = false;
  bool _obscureLoginPassword = true;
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
    _activityTypeCtrl = TextEditingController(
      text: existing?.activityType ?? '',
    );
    _locationCtrl = TextEditingController(text: existing?.location ?? '');
    _hoursCtrl = TextEditingController(text: existing?.serviceHours ?? '');
    _titleCtrl = TextEditingController(text: existing?.title ?? '');
    _offerCtrl = TextEditingController(text: existing?.offerText ?? '');
    _descriptionCtrl = TextEditingController(
      text: existing?.description ?? '',
    );
    _instagramCtrl = TextEditingController(text: existing?.instagram ?? '');
    _whatsappCtrl = TextEditingController(text: existing?.whatsapp ?? '');
    _websiteCtrl = TextEditingController(text: existing?.websiteUrl ?? '');
    _targetValueCtrl = TextEditingController(text: existing?.targetValue ?? '');
    _logoUrlCtrl = TextEditingController(text: existing?.logoUrl ?? '');
    _bannerUrlCtrl = TextEditingController(text: existing?.bannerUrl ?? '');
    _loginEmailCtrl = TextEditingController(text: existing?.ownerEmail ?? '');
    _loginPasswordCtrl = TextEditingController(
      text: AdminStoreProvisioningGateway.defaultPassword,
    );

    _targetType = existing?.targetType ?? SponsorTargetType.institutional;
    _storeOwnerUid = existing?.storeOwnerUid ?? '';
    _displayOrder = existing?.displayOrder ?? 0;
    _isActive = existing?.isActive ?? true;
    final initialSegment = (existing?.segment ?? '').trim();
    _isManualSegment = false;
    _showSegmentOptions = initialSegment.isEmpty;
    _offeringsMode = existing?.offeringsMode ?? 'both';
    _offerings = List<String>.from(existing?.offerings ?? const []);
    _galleryUrls = List<String>.from(existing?.galleryUrls ?? const []);
    _startDate = existing?.startDate;
    _endDate = existing?.endDate;

    _previewListenable = Listenable.merge([
      _nameCtrl,
      _segmentCtrl,
      _activityTypeCtrl,
      _titleCtrl,
      _offerCtrl,
      _descriptionCtrl,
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
    _activityTypeCtrl.dispose();
    _locationCtrl.dispose();
    _hoursCtrl.dispose();
    _titleCtrl.dispose();
    _offerCtrl.dispose();
    _descriptionCtrl.dispose();
    _instagramCtrl.dispose();
    _whatsappCtrl.dispose();
    _websiteCtrl.dispose();
    _targetValueCtrl.dispose();
    _logoUrlCtrl.dispose();
    _bannerUrlCtrl.dispose();
    _loginEmailCtrl.dispose();
    _loginPasswordCtrl.dispose();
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
      activityType: _activityTypeCtrl.text.trim(),
      offeringsMode: _offeringsMode,
      offerings: List<String>.unmodifiable(_offerings),
      location: _locationCtrl.text.trim(),
      serviceHours: _hoursCtrl.text.trim(),
      title: _titleCtrl.text.trim(),
      offerText: _offerCtrl.text.trim(),
      description: _descriptionCtrl.text.trim(),
      badge: 'PATROCINADOR',
      actionLabel: 'Conhecer',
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
      ownerUid: widget.existing?.ownerUid ?? '',
      ownerEmail: _createLogin
          ? _loginEmailCtrl.text.trim()
          : (widget.existing?.ownerEmail ?? ''),
      displayOrder: _displayOrder,
      isActive: _isActive,
      startDate: _startDate,
      endDate: _endDate,
    );
  }

  void _applySegmentPreset(String seg) {
    final prevSuggestion = Sponsor.suggestionsForSegment(_segmentCtrl.text);
    final nextSuggestion = Sponsor.suggestionsForSegment(seg);
    setState(() {
      _segmentCtrl.text = seg;
      final currentAct = _activityTypeCtrl.text.trim();
      if (currentAct.isEmpty || currentAct == prevSuggestion.activityType) {
        _activityTypeCtrl.text = nextSuggestion.activityType;
      }
      _offeringsMode = nextSuggestion.offeringsMode;
      _isManualSegment = false;
      _showSegmentOptions = false;
    });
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
    if (_createLogin && widget.allowLoginProvision) {
      final email = _loginEmailCtrl.text.trim();
      final password = _loginPasswordCtrl.text;
      if (!email.contains('@') || password.length < 6) {
        setState(() => _currentStep = 1);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Informe um e-mail válido e senha com no mínimo 6 caracteres para o acesso do patrocinador.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      Navigator.pop(
        context,
        _SponsorEditorResult(
          sponsor: _buildSponsorModel(),
          loginEmail: email,
          loginPassword: password,
        ),
      );
      return;
    }
    Navigator.pop(context, _SponsorEditorResult(sponsor: _buildSponsorModel()));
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

  Widget _buildSegmentSelector(BuildContext context, WizardThemeTokens tokens) {
    final selectedSegment = _segmentCtrl.text.trim();

    if (!_isManualSegment &&
        !_showSegmentOptions &&
        selectedSegment.isNotEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tokens.softGreenBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: tokens.brandGreen.withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: tokens.brandGreen,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Segmento de atuação selecionado',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: tokens.brandGreen,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        selectedSegment,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: tokens.title,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  onPressed: () => setState(() {
                    _showSegmentOptions = true;
                    _isManualSegment = false;
                  }),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.brandGreen,
                    side: BorderSide(
                      color: tokens.brandGreen.withValues(alpha: 0.45),
                    ),
                    backgroundColor: tokens.cardBg,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.swap_horiz_rounded, size: 15),
                  label: const Text(
                    'Mudar opção',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => setState(() {
                    _isManualSegment = true;
                    _showSegmentOptions = false;
                  }),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.title,
                    side: BorderSide(color: tokens.border),
                    backgroundColor: tokens.cardBg,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 15),
                  label: const Text(
                    'Escrever manual',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (_isManualSegment) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Segmento de atuação (manual)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: tokens.muted,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() {
                  _showSegmentOptions = true;
                  _isManualSegment = false;
                }),
                style: TextButton.styleFrom(
                  foregroundColor: tokens.brandGreen,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: const Icon(Icons.list_alt_rounded, size: 15),
                label: const Text(
                  'Escolher opção',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _segmentCtrl,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) {
              if (_segmentCtrl.text.trim().isNotEmpty) {
                setState(() {
                  _isManualSegment = false;
                  _showSegmentOptions = false;
                });
              }
            },
            decoration: wizardInputDecoration(
              context,
              label: 'Segmento personalizado',
              hint: 'Ex: Advocacia, Clínica Veterinária, Agência',
              prefixIcon: const Icon(Icons.category_outlined),
              suffixIcon: IconButton(
                tooltip: 'Confirmar segmento',
                onPressed: () {
                  if (_segmentCtrl.text.trim().isNotEmpty) {
                    setState(() {
                      _isManualSegment = false;
                      _showSegmentOptions = false;
                    });
                  }
                },
                icon: Icon(
                  Icons.check_circle_outline_rounded,
                  color: tokens.brandGreen,
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Segmento de atuação',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: tokens.muted,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => setState(() {
                _isManualSegment = true;
                _showSegmentOptions = false;
              }),
              style: TextButton.styleFrom(
                foregroundColor: tokens.brandGreen,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              icon: const Icon(Icons.edit_outlined, size: 15),
              label: const Text(
                'Escrever manual',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: Sponsor.segmentPresets.map((seg) {
            final selected = selectedSegment == seg;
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
              onSelected: (_) => _applySegmentPreset(seg),
            );
          }).toList(),
        ),
      ],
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
                _buildSegmentSelector(context, tokens),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _activityTypeCtrl,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Tipo de atividade / O que faz',
                    hint:
                        'Ex: Escritório de advocacia trabalhista e cível / Pet shop e vacinas',
                    prefixIcon: const Icon(Icons.work_outline_rounded),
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
              const SizedBox(height: 12),
              TextFormField(
                controller: _locationCtrl,
                decoration: wizardInputDecoration(
                  context,
                  label: 'Endereço ou bairro / cidade (opcional)',
                  hint: 'Ex: Av. Getúlio Vargas, Centro · Feira de Santana',
                  prefixIcon: const Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _hoursCtrl,
                decoration: wizardInputDecoration(
                  context,
                  label: 'Horário de atendimento (opcional)',
                  hint: 'Ex: Seg a Sex · 08h às 18h',
                  prefixIcon: const Icon(Icons.schedule_outlined),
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
        if (widget.allowLoginProvision) ...[
          const SizedBox(height: 14),
          WizardSectionCard(
            title: 'ACESSO DO PATROCINADOR (LOGIN E SENHA PADRÃO)',
            subtitle:
                'Crie um acesso próprio para o patrocinador gerenciar seu perfil institucional no app.',
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _createLogin,
                  activeTrackColor: AppColors.primaryGreen,
                  onChanged: (v) => setState(() => _createLogin = v),
                  title: Text(
                    'Criar login de acesso (e-mail e senha)',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: tokens.title,
                    ),
                  ),
                ),
                if (_createLogin) ...[
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _loginEmailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: wizardInputDecoration(
                      context,
                      label: 'E-mail de acesso do patrocinador *',
                      hint: 'Ex: parceiro@etem.app',
                      prefixIcon: const Icon(Icons.alternate_email_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _loginPasswordCtrl,
                    obscureText: _obscureLoginPassword,
                    decoration: wizardInputDecoration(
                      context,
                      label: 'Senha padrão (mín. 6 caracteres) *',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton(
                            onPressed: () => setState(() {
                              _loginPasswordCtrl.text =
                                  AdminStoreProvisioningGateway.defaultPassword;
                            }),
                            child: Text(
                              'Padrão',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: tokens.brandGreen,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => setState(
                              () => _obscureLoginPassword =
                                  !_obscureLoginPassword,
                            ),
                            icon: Icon(
                              _obscureLoginPassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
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

class _BatchSponsorsDialog extends StatefulWidget {
  const _BatchSponsorsDialog({
    required this.existingSponsors,
    required this.gateway,
    required this.sponsorRepo,
    required this.onFinished,
  });

  final List<Sponsor> existingSponsors;
  final AdminStoreProvisioningGateway gateway;
  final SponsorDataSource sponsorRepo;
  final void Function(String message, {bool isError}) onFinished;

  @override
  State<_BatchSponsorsDialog> createState() => _BatchSponsorsDialogState();
}

class _BatchSponsorsDialogState extends State<_BatchSponsorsDialog> {
  final _passwordCtrl = TextEditingController(
    text: AdminStoreProvisioningGateway.defaultPassword,
  );
  bool _obscure = false;
  bool _busy = false;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    super.dispose();
  }

  Sponsor? _findExisting(AdminSponsorSeedTemplate preset) {
    final targetName = preset.sponsor.name.trim().toLowerCase();
    final targetEmail = preset.email.trim().toLowerCase();
    for (final s in widget.existingSponsors) {
      if (s.name.trim().toLowerCase() == targetName ||
          s.ownerEmail.trim().toLowerCase() == targetEmail) {
        return s;
      }
    }
    return null;
  }

  bool _alreadyExists(AdminSponsorSeedTemplate preset) =>
      _findExisting(preset) != null;

  bool _needsEnrichment(Sponsor existing) =>
      existing.activityType.trim().isEmpty ||
      existing.offerings.isEmpty ||
      existing.location.trim().isEmpty;

  Future<void> _generate() async {
    final password = _passwordCtrl.text.trim();
    final pending = AdminSponsorTemplates.presets
        .where((p) => !_alreadyExists(p))
        .toList();
    final toEnrich = <({Sponsor existing, AdminSponsorSeedTemplate preset})>[
      for (final preset in AdminSponsorTemplates.presets)
        if (_findExisting(preset) case final found? when _needsEnrichment(found))
          (existing: found, preset: preset),
    ];

    if (pending.isNotEmpty && password.length < 6) {
      widget.onFinished(
        'A senha padrão precisa ter pelo menos 6 caracteres.',
        isError: true,
      );
      return;
    }

    if (pending.isEmpty && toEnrich.isEmpty) {
      Navigator.pop(context);
      widget.onFinished('Todos os 5 patrocinadores padrão já estão completos!');
      return;
    }

    setState(() => _busy = true);
    final createdLines = <String>[];
    var updatedCount = 0;
    try {
      for (final preset in pending) {
        final result = await widget.gateway.createSponsorAccount(
          accountName: preset.sponsor.name,
          email: preset.email,
          password: password,
          sponsor: preset.sponsor,
          sponsorRepository: widget.sponsorRepo,
        );
        createdLines.add('${result.sponsor.name}: ${result.account.email}');
      }
      for (final entry in toEnrich) {
        final current = entry.existing;
        final presetSponsor = entry.preset.sponsor;
        await widget.sponsorRepo.saveSponsor(
          current.copyWith(
            activityType: current.activityType.trim().isNotEmpty
                ? current.activityType
                : presetSponsor.activityType,
            offeringsMode: presetSponsor.offeringsMode,
            offerings: current.offerings.isNotEmpty
                ? current.offerings
                : presetSponsor.offerings,
            location: current.location.trim().isNotEmpty
                ? current.location
                : presetSponsor.location,
            serviceHours: current.serviceHours.trim().isNotEmpty
                ? current.serviceHours
                : presetSponsor.serviceHours,
          ),
        );
        updatedCount++;
      }
      if (mounted) Navigator.pop(context);
      if (createdLines.isNotEmpty) {
        Clipboard.setData(
          ClipboardData(
            text:
                'Patrocinadores eTem (Senha padrão: $password)\n'
                '${createdLines.join('\n')}',
          ),
        ).ignore();
      }
      if (createdLines.isNotEmpty && updatedCount > 0) {
        widget.onFinished(
          '${createdLines.length} criados com a senha "$password" e $updatedCount atualizado(s)!',
        );
      } else if (createdLines.isNotEmpty) {
        widget.onFinished(
          '${createdLines.length} patrocinador(es) criados com a senha "$password" (lista copiada)!',
        );
      } else {
        widget.onFinished(
          '$updatedCount patrocinador(es) atualizado(s) com atividade, serviços e endereço!',
        );
      }
    } on Object catch (error) {
      widget.onFinished(
        authenticationErrorMessage(error),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final pendingCount = AdminSponsorTemplates.presets
        .where((p) => !_alreadyExists(p))
        .length;
    final enrichCount = AdminSponsorTemplates.presets
        .where((p) {
          final existing = _findExisting(p);
          return existing != null && _needsEnrichment(existing);
        })
        .length;

    return AlertDialog(
      backgroundColor: tokens.cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Row(
        children: [
          Icon(Icons.auto_awesome_rounded, color: tokens.brandGreen),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Gerar 5 Patrocinadores com Login',
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: tokens.title,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Cria os patrocinadores institucionais em Feira de Santana já com contas Firebase Auth e a mesma senha padrão para todos:',
                style: TextStyle(fontSize: 12.5, color: tokens.muted),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: _obscure,
                decoration: wizardInputDecoration(
                  context,
                  label: 'Senha padrão para todos *',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ...AdminSponsorTemplates.presets.map((preset) {
                final existing = _findExisting(preset);
                final exists = existing != null;
                final needsUpdate = existing != null && _needsEnrichment(existing);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Icon(
                        exists
                            ? (needsUpdate
                                  ? Icons.sync_rounded
                                  : Icons.check_circle_rounded)
                            : Icons.add_circle_outline_rounded,
                        size: 18,
                        color: exists
                            ? (needsUpdate ? tokens.brandGreen : tokens.muted)
                            : tokens.brandGreen,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${preset.sponsor.name} (${preset.sponsor.segment})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: exists && !needsUpdate
                                    ? tokens.muted
                                    : tokens.title,
                              ),
                            ),
                            Text(
                              exists
                                  ? (needsUpdate
                                        ? 'Atualizar com atividade e serviços · ${preset.email}'
                                        : 'Já cadastrado · ${preset.email}')
                                  : preset.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: tokens.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _busy || (pendingCount == 0 && enrichCount == 0)
              ? null
              : _generate,
          style: FilledButton.styleFrom(backgroundColor: AppColors.primaryGreen),
          icon: _busy
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.publish_rounded, size: 18),
          label: Text(
            pendingCount > 0
                ? 'Gerar $pendingCount patrocinador(es)'
                : (enrichCount > 0
                      ? 'Atualizar $enrichCount perfil(is)'
                      : 'Todos já criados'),
          ),
        ),
      ],
    );
  }
}
