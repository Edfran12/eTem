import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/step_wizard_sheet.dart';
import '../../../product_search/data/datasources/cloudinary_image_uploader.dart';
import '../../../product_search/data/services/cep_location_service.dart';
import '../../../profile/presentation/widgets/store_profile_wizard_sheet.dart';
import '../../domain/entities/supplier.dart';

class _VideoDraft {
  _VideoDraft({
    required this.id,
    String title = '',
    String description = '',
    String videoUrl = '',
    String thumbnailUrl = '',
    String durationLabel = '',
  }) : titleCtrl = TextEditingController(text: title),
       descCtrl = TextEditingController(text: description),
       urlCtrl = TextEditingController(text: videoUrl),
       thumbCtrl = TextEditingController(text: thumbnailUrl),
       durationCtrl = TextEditingController(text: durationLabel);

  final String id;
  final TextEditingController titleCtrl;
  final TextEditingController descCtrl;
  final TextEditingController urlCtrl;
  final TextEditingController thumbCtrl;
  final TextEditingController durationCtrl;
  bool uploadingVideo = false;

  bool get isBlank =>
      titleCtrl.text.trim().isEmpty && urlCtrl.text.trim().isEmpty;

  SupplierVideo toModel(int index) {
    final rawUrl = urlCtrl.text.trim();
    return SupplierVideo(
      id: id.isEmpty ? 'video-${index + 1}' : id,
      title: titleCtrl.text.trim().isEmpty
          ? 'Apresentação ${index + 1}'
          : titleCtrl.text.trim(),
      description: descCtrl.text.trim(),
      videoUrl: rawUrl,
      thumbnailUrl: thumbCtrl.text.trim(),
      durationLabel: durationCtrl.text.trim(),
      sourceType: SupplierVideoSource.detectFromUrl(rawUrl),
    );
  }

  void dispose() {
    titleCtrl.dispose();
    descCtrl.dispose();
    urlCtrl.dispose();
    thumbCtrl.dispose();
    durationCtrl.dispose();
  }
}

class _MilestoneDraft {
  _MilestoneDraft({
    String year = '',
    String title = '',
    String description = '',
    String imageUrl = '',
  }) : yearCtrl = TextEditingController(text: year),
       titleCtrl = TextEditingController(text: title),
       descCtrl = TextEditingController(text: description),
       imageCtrl = TextEditingController(text: imageUrl);

  final TextEditingController yearCtrl;
  final TextEditingController titleCtrl;
  final TextEditingController descCtrl;
  final TextEditingController imageCtrl;

  bool get isBlank =>
      yearCtrl.text.trim().isEmpty &&
      titleCtrl.text.trim().isEmpty &&
      descCtrl.text.trim().isEmpty;

  SupplierMilestone toModel() => SupplierMilestone(
    year: yearCtrl.text.trim(),
    title: titleCtrl.text.trim(),
    description: descCtrl.text.trim(),
    imageUrl: imageCtrl.text.trim(),
  );

  void dispose() {
    yearCtrl.dispose();
    titleCtrl.dispose();
    descCtrl.dispose();
    imageCtrl.dispose();
  }
}

class _LeaderDraft {
  _LeaderDraft({
    String name = '',
    String role = '',
    String department = '',
    String bio = '',
    String photoUrl = '',
    String phone = '',
    String email = '',
  }) : nameCtrl = TextEditingController(text: name),
       roleCtrl = TextEditingController(text: role),
       departmentCtrl = TextEditingController(text: department),
       bioCtrl = TextEditingController(text: bio),
       photoCtrl = TextEditingController(text: photoUrl),
       phoneCtrl = TextEditingController(text: phone),
       emailCtrl = TextEditingController(text: email);

  final TextEditingController nameCtrl;
  final TextEditingController roleCtrl;
  final TextEditingController departmentCtrl;
  final TextEditingController bioCtrl;
  final TextEditingController photoCtrl;
  final TextEditingController phoneCtrl;
  final TextEditingController emailCtrl;

  bool get isBlank => nameCtrl.text.trim().isEmpty && roleCtrl.text.trim().isEmpty;

  SupplierLeader toModel() => SupplierLeader(
    name: nameCtrl.text.trim(),
    role: roleCtrl.text.trim(),
    department: departmentCtrl.text.trim(),
    bio: bioCtrl.text.trim(),
    photoUrl: photoCtrl.text.trim(),
    phone: phoneCtrl.text.trim(),
    email: emailCtrl.text.trim(),
  );

  void dispose() {
    nameCtrl.dispose();
    roleCtrl.dispose();
    departmentCtrl.dispose();
    bioCtrl.dispose();
    photoCtrl.dispose();
    phoneCtrl.dispose();
    emailCtrl.dispose();
  }
}

/// Cadastro e edição de **Fornecedores** em 5 etapas usando [StepWizardSheet]:
/// 1. Empresa & Contato · 2. Vídeos · 3. Histórias & Marcos · 4. Responsáveis · 5. Visual & Publicar.
class SupplierWizardSheet extends StatefulWidget {
  const SupplierWizardSheet({this.existing, super.key});

  final Supplier? existing;

  static Future<Supplier?> show(
    BuildContext context, {
    Supplier? existing,
  }) {
    return showModalBottomSheet<Supplier>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => SupplierWizardSheet(existing: existing),
    );
  }

  @override
  State<SupplierWizardSheet> createState() => _SupplierWizardSheetState();
}

class _SupplierWizardSheetState extends State<SupplierWizardSheet> {
  static const _segmentSuggestions = [
    'Moda & Calçados',
    'Alimentos & Bebidas',
    'Eletrônicos & Acessórios',
    'Casa & Utilidades',
    'Beleza & Cosméticos',
    'Catolicismo & Religiosos',
    'Cultura & Moda Afro',
    'Artesanato & Cultura',
    'Livraria & Papelaria',
    'Pet Shop',
    'Embalagens & Insumos',
  ];

  static const _presetColors = [
    0xFF15B976,
    0xFF073B3A,
    0xFF2563EB,
    0xFF0F172A,
    0xFF7C3AED,
    0xFFE11D48,
    0xFFEA580C,
    0xFF0D9488,
  ];

  static const _steps = [
    WizardStepMeta(
      title: 'Empresa, Contato & Local',
      shortLabel: 'Empresa',
      subtitle: 'Nome comercial, segmento, canais de contato e endereço.',
      icon: Icons.factory_outlined,
    ),
    WizardStepMeta(
      title: 'Espaço de Vídeo',
      shortLabel: 'Vídeos',
      subtitle: 'Suba vídeos MP4 ou vincule links do YouTube e Instagram Reels.',
      icon: Icons.videocam_outlined,
      isOptional: true,
    ),
    WizardStepMeta(
      title: 'Histórias & Marcos',
      shortLabel: 'Histórias',
      subtitle: 'Conte a trajetória institucional, diferenciais e conquistas.',
      icon: Icons.auto_stories_outlined,
      isOptional: true,
    ),
    WizardStepMeta(
      title: 'Responsáveis & Equipe',
      shortLabel: 'Responsáveis',
      subtitle: 'Diretores, gerentes e contato direto para parceiros.',
      icon: Icons.groups_outlined,
      isOptional: true,
    ),
    WizardStepMeta(
      title: 'Visual & Publicação',
      shortLabel: 'Publicação',
      subtitle: 'Logo, capa, paleta de cores, ordem e ativação no catálogo.',
      icon: Icons.palette_outlined,
    ),
  ];

  final _step0FormKey = GlobalKey<FormState>();
  final ScrollController _scrollController = ScrollController();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _segmentCtrl;
  late final TextEditingController _foundedYearCtrl;
  late final TextEditingController _headlineCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _whatsappCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _websiteCtrl;
  late final TextEditingController _postalCodeCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _neighborhoodCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _stateCtrl;
  late final TextEditingController _minimumOrderCtrl;
  late final TextEditingController _deliveryTimeCtrl;
  late final TextEditingController _hoursCtrl;
  late final TextEditingController _storyCtrl;
  late final TextEditingController _differentialsCtrl;
  late final TextEditingController _categoriesCtrl;
  late final TextEditingController _logoUrlCtrl;
  late final TextEditingController _coverUrlCtrl;

  late final List<_VideoDraft> _videoDrafts;
  late final List<_MilestoneDraft> _milestoneDrafts;
  late final List<_LeaderDraft> _leaderDrafts;

  int _currentStep = 0;
  double? _resolvedLat;
  double? _resolvedLng;
  bool _lookingUpCep = false;
  String? _cepFeedback;
  late int _primaryColorValue;
  late int _secondaryColorValue;
  late bool _verified;
  late bool _isActive;
  late int _displayOrder;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _segmentCtrl = TextEditingController(text: e?.segment ?? '');
    _foundedYearCtrl = TextEditingController(text: e?.foundedYear ?? '');
    _headlineCtrl = TextEditingController(text: e?.headline ?? '');
    _phoneCtrl = TextEditingController(text: e?.phone ?? '');
    _whatsappCtrl = TextEditingController(text: e?.whatsapp ?? '');
    _emailCtrl = TextEditingController(text: e?.email ?? '');
    _websiteCtrl = TextEditingController(text: e?.websiteUrl ?? '');
    _postalCodeCtrl = TextEditingController(text: e?.postalCode ?? '');
    _addressCtrl = TextEditingController(text: e?.address ?? '');
    _neighborhoodCtrl = TextEditingController(text: e?.neighborhood ?? '');
    _cityCtrl = TextEditingController(text: e?.city ?? '');
    _stateCtrl = TextEditingController(text: e?.state ?? '');
    _minimumOrderCtrl = TextEditingController(text: e?.minimumOrder ?? '');
    _deliveryTimeCtrl = TextEditingController(
      text: e?.deliveryTimeLabel ?? '',
    );
    _hoursCtrl = TextEditingController(
      text: e?.operatingHours ?? 'Seg à Sex · 08:00 às 18:00',
    );
    _storyCtrl = TextEditingController(text: e?.institutionalStory ?? '');
    _differentialsCtrl = TextEditingController(
      text: (e?.differentials ?? const []).join(', '),
    );
    _categoriesCtrl = TextEditingController(
      text: (e?.servedCategories ?? const []).join(', '),
    );
    _logoUrlCtrl = TextEditingController(text: e?.logoUrl ?? '');
    _coverUrlCtrl = TextEditingController(text: e?.coverPhotoUrl ?? '');

    _resolvedLat = e?.latitude;
    _resolvedLng = e?.longitude;
    _primaryColorValue = e?.primaryColorValue ?? 0xFF15B976;
    _secondaryColorValue = e?.secondaryColorValue ?? 0xFF073B3A;
    _verified = e?.verified ?? true;
    _isActive = e?.isActive ?? true;
    _displayOrder = e?.displayOrder ?? 0;

    _videoDrafts = (e?.videos.isNotEmpty == true)
        ? e!.videos
              .map(
                (v) => _VideoDraft(
                  id: v.id,
                  title: v.title,
                  description: v.description,
                  videoUrl: v.videoUrl,
                  thumbnailUrl: v.thumbnailUrl,
                  durationLabel: v.durationLabel,
                ),
              )
              .toList()
        : [_VideoDraft(id: 'video-1')];

    _milestoneDrafts = (e?.milestones.isNotEmpty == true)
        ? e!.milestones
              .map(
                (m) => _MilestoneDraft(
                  year: m.year,
                  title: m.title,
                  description: m.description,
                  imageUrl: m.imageUrl,
                ),
              )
              .toList()
        : [_MilestoneDraft()];

    _leaderDrafts = (e?.leaders.isNotEmpty == true)
        ? e!.leaders
              .map(
                (l) => _LeaderDraft(
                  name: l.name,
                  role: l.role,
                  department: l.department,
                  bio: l.bio,
                  photoUrl: l.photoUrl,
                  phone: l.phone,
                  email: l.email,
                ),
              )
              .toList()
        : [_LeaderDraft()];
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _nameCtrl.dispose();
    _segmentCtrl.dispose();
    _foundedYearCtrl.dispose();
    _headlineCtrl.dispose();
    _phoneCtrl.dispose();
    _whatsappCtrl.dispose();
    _emailCtrl.dispose();
    _websiteCtrl.dispose();
    _postalCodeCtrl.dispose();
    _addressCtrl.dispose();
    _neighborhoodCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _minimumOrderCtrl.dispose();
    _deliveryTimeCtrl.dispose();
    _hoursCtrl.dispose();
    _storyCtrl.dispose();
    _differentialsCtrl.dispose();
    _categoriesCtrl.dispose();
    _logoUrlCtrl.dispose();
    _coverUrlCtrl.dispose();
    for (final v in _videoDrafts) {
      v.dispose();
    }
    for (final m in _milestoneDrafts) {
      m.dispose();
    }
    for (final l in _leaderDrafts) {
      l.dispose();
    }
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

  Future<void> _runCepSearch() async {
    final digits = CepLocationService.normalizeCep(_postalCodeCtrl.text);
    if (digits.length != 8) {
      setState(() => _cepFeedback = 'Informe os 8 dígitos do CEP.');
      return;
    }
    setState(() {
      _lookingUpCep = true;
      _cepFeedback = null;
    });
    final res = await CepLocationService.lookupCep(digits);
    if (!mounted) return;
    setState(() {
      _lookingUpCep = false;
      if (res == null) {
        _cepFeedback = 'CEP não encontrado; preencha manualmente.';
      } else {
        _postalCodeCtrl.text = res.cep;
        if (res.street.isNotEmpty) _addressCtrl.text = res.street;
        if (res.neighborhood.isNotEmpty) {
          _neighborhoodCtrl.text = res.neighborhood;
        }
        if (res.city.isNotEmpty) _cityCtrl.text = res.city;
        if (res.state.isNotEmpty) _stateCtrl.text = res.state;
        _resolvedLat = res.coordinates.latitude;
        _resolvedLng = res.coordinates.longitude;
        _cepFeedback = 'CEP confirmado: ${res.city} (${res.state})';
      }
    });
  }

  Future<void> _uploadVideoToCloudinary(_VideoDraft draft) async {
    try {
      final picked = await ImagePicker().pickVideo(source: ImageSource.gallery);
      if (picked == null) return;
      if (mounted) setState(() => draft.uploadingVideo = true);
      final bytes = await picked.readAsBytes();
      final result = await CloudinaryImageUploader.uploadVideo(
        bytes: bytes,
        fileName: picked.name,
        folder: 'etem/suppliers/videos',
        tags: const ['supplier', 'video'],
      );
      draft.urlCtrl.text = result.secureUrl;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vídeo enviado com sucesso para o Cloudinary!'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao enviar vídeo: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => draft.uploadingVideo = false);
    }
  }

  List<String> _splitCommaList(String raw) => raw
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  void _handleSubmit() {
    if (_nameCtrl.text.trim().isEmpty || _cityCtrl.text.trim().isEmpty) {
      setState(() => _currentStep = 0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _step0FormKey.currentState?.validate();
      });
      return;
    }

    final videos = <SupplierVideo>[];
    for (var i = 0; i < _videoDrafts.length; i++) {
      final d = _videoDrafts[i];
      if (!d.isBlank && d.urlCtrl.text.trim().isNotEmpty) {
        videos.add(d.toModel(i));
      }
    }

    final milestones = _milestoneDrafts
        .where((m) => !m.isBlank && m.titleCtrl.text.trim().isNotEmpty)
        .map((m) => m.toModel())
        .toList();

    final leaders = _leaderDrafts
        .where((l) => !l.isBlank && l.nameCtrl.text.trim().isNotEmpty)
        .map((l) => l.toModel())
        .toList();

    final supplier = Supplier(
      id: widget.existing?.id ?? '',
      name: _nameCtrl.text.trim(),
      segment: _segmentCtrl.text.trim(),
      foundedYear: _foundedYearCtrl.text.trim(),
      headline: _headlineCtrl.text.trim(),
      description: _storyCtrl.text.trim(),
      institutionalStory: _storyCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      whatsapp: _whatsappCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      websiteUrl: _websiteCtrl.text.trim(),
      postalCode: CepLocationService.formatCep(_postalCodeCtrl.text),
      address: _addressCtrl.text.trim(),
      neighborhood: _neighborhoodCtrl.text.trim(),
      city: _cityCtrl.text.trim(),
      state: _stateCtrl.text.trim(),
      latitude: _resolvedLat,
      longitude: _resolvedLng,
      minimumOrder: _minimumOrderCtrl.text.trim(),
      deliveryTimeLabel: _deliveryTimeCtrl.text.trim(),
      operatingHours: _hoursCtrl.text.trim().isEmpty
          ? 'Seg à Sex · 08:00 às 18:00'
          : _hoursCtrl.text.trim(),
      servedCategories: _splitCommaList(_categoriesCtrl.text),
      differentials: _splitCommaList(_differentialsCtrl.text),
      videos: videos,
      milestones: milestones,
      leaders: leaders,
      logoUrl: _logoUrlCtrl.text.trim(),
      coverPhotoUrl: _coverUrlCtrl.text.trim(),
      primaryColorValue: _primaryColorValue,
      secondaryColorValue: _secondaryColorValue,
      verified: _verified,
      isActive: _isActive,
      displayOrder: _displayOrder,
      createdAt: widget.existing?.createdAt,
    );

    Navigator.pop(context, supplier);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    return StepWizardSheet(
      title: widget.existing == null
          ? 'Novo Fornecedor'
          : 'Editar ${widget.existing!.name}',
      headerIcon: Icons.factory_rounded,
      steps: _steps,
      currentStep: _currentStep,
      onSelectStep: _goToStep,
      onCancel: () => Navigator.pop(context),
      onPrevious: _handlePrevious,
      onNext: _handleNext,
      onSubmit: _handleSubmit,
      saveLabel: 'Salvar fornecedor',
      scrollController: _scrollController,
      stepBody: switch (_currentStep) {
        0 => _buildCompanyStep(context, tokens),
        1 => _buildVideosStep(context, tokens),
        2 => _buildStoriesStep(context, tokens),
        3 => _buildLeadersStep(context, tokens),
        _ => _buildVisualAndPublishStep(context, tokens),
      },
    );
  }

  Widget _buildCompanyStep(BuildContext context, WizardThemeTokens tokens) {
    return Form(
      key: _step0FormKey,
      child: Column(
        children: [
          WizardSectionCard(
            title: 'IDENTIFICAÇÃO & SEGMENTO',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _nameCtrl,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Nome do fornecedor *',
                    hint: 'Ex: Distribuidora Norte Atacado',
                    prefixIcon: const Icon(Icons.factory_outlined, size: 19),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Informe o nome do fornecedor.'
                      : null,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _segmentSuggestions.map((seg) {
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
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _segmentCtrl,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'Segmento',
                          hint: 'Ex: Moda & Calçados',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _foundedYearCtrl,
                        keyboardType: TextInputType.number,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'Fundação',
                          hint: '2016',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _headlineCtrl,
                  maxLines: 2,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Chamada curta / Slogan',
                    hint: 'Ex: Abastecimento ágil para lojistas da região',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          WizardSectionCard(
            title: 'CONTATO & LOGÍSTICA',
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _whatsappCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'WhatsApp',
                          hint: '(75) 99900-1122',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'Telefone fixo',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'E-mail comercial',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _websiteCtrl,
                        keyboardType: TextInputType.url,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'Site (opcional)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _minimumOrderCtrl,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'Pedido mínimo',
                          hint: 'Ex: R\$ 450,00',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _deliveryTimeCtrl,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'Prazo de entrega',
                          hint: 'Ex: 24h a 48h',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _hoursCtrl,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Horário de atendimento',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _categoriesCtrl,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Categorias atendidas (separadas por vírgula)',
                    hint: 'Calçados, Moda, Acessórios',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          WizardSectionCard(
            title: 'LOCALIZAÇÃO & CEP',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _postalCodeCtrl,
                        keyboardType: TextInputType.number,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'CEP',
                          hint: '44001-130',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 46,
                      child: FilledButton.tonalIcon(
                        onPressed: _lookingUpCep ? null : _runCepSearch,
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.softGreenBg,
                          foregroundColor: tokens.title,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.search_rounded, size: 18),
                        label: const Text('Buscar CEP'),
                      ),
                    ),
                  ],
                ),
                if (_cepFeedback != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _cepFeedback!,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: _resolvedLat != null
                          ? tokens.brandGreen
                          : const Color(0xFFB45309),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _addressCtrl,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Endereço comercial',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _neighborhoodCtrl,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'Bairro',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _cityCtrl,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'Cidade *',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Informe a cidade.'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 68,
                      child: TextFormField(
                        controller: _stateCtrl,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'UF',
                          hint: 'BA',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideosStep(BuildContext context, WizardThemeTokens tokens) {
    return Column(
      children: [
        for (var i = 0; i < _videoDrafts.length; i++) ...[
          WizardSectionCard(
            title: 'VÍDEO ${i + 1}${i == 0 ? ' (EM DESTAQUE)' : ''}',
            trailing: _videoDrafts.length > 1
                ? IconButton(
                    tooltip: 'Remover vídeo',
                    onPressed: () {
                      final removed = _videoDrafts.removeAt(i);
                      removed.dispose();
                      setState(() {});
                    },
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 19,
                      color: Color(0xFFE11D48),
                    ),
                  )
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _videoDrafts[i].titleCtrl,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Título do vídeo',
                    hint: 'Ex: Conheça nossa linha de produção',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _videoDrafts[i].urlCtrl,
                  keyboardType: TextInputType.url,
                  onChanged: (_) => setState(() {}),
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Link do vídeo (YouTube, Reels ou MP4)',
                    hint: 'https://youtube.com/... ou envie um MP4 abaixo',
                    prefixIcon: const Icon(Icons.link_rounded, size: 19),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: _videoDrafts[i].uploadingVideo
                          ? null
                          : () => _uploadVideoToCloudinary(_videoDrafts[i]),
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.softGreenBg,
                        foregroundColor: tokens.title,
                        minimumSize: const Size(0, 38),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      icon: _videoDrafts[i].uploadingVideo
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.video_library_outlined, size: 17),
                      label: Text(
                        _videoDrafts[i].uploadingVideo
                            ? 'Enviando vídeo...'
                            : 'Enviar MP4 (Cloudinary)',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (_videoDrafts[i].urlCtrl.text.trim().isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.softGreenBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          SupplierVideoSource.detectFromUrl(
                                    _videoDrafts[i].urlCtrl.text,
                                  ) ==
                                  SupplierVideoSource.nativeMp4
                              ? 'Reprodução no app'
                              : SupplierVideoSource.platformLabelForUrl(
                                  _videoDrafts[i].urlCtrl.text,
                                ),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: tokens.brandGreen,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _videoDrafts[i].durationCtrl,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'Duração (opcional)',
                          hint: 'Ex: 02:15',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _videoDrafts[i].descCtrl,
                  maxLines: 2,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Descrição do vídeo (opcional)',
                  ),
                ),
                const SizedBox(height: 10),
                StoreWizardImageUploadField(
                  ownerUid: 'supplier_videos',
                  controller: _videoDrafts[i].thumbCtrl,
                  label: 'Miniatura / Capa personalizada (opcional)',
                  folder: 'etem/suppliers/thumbs',
                  assetType: 'banner',
                  fit: BoxFit.cover,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              setState(() {
                _videoDrafts.add(
                  _VideoDraft(id: 'video-${_videoDrafts.length + 1}'),
                );
              });
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: tokens.brandGreen,
              side: BorderSide(color: tokens.brandGreen.withValues(alpha: 0.5)),
              minimumSize: const Size.fromHeight(44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text(
              'Adicionar outro vídeo',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStoriesStep(BuildContext context, WizardThemeTokens tokens) {
    return Column(
      children: [
        WizardSectionCard(
          title: 'HISTÓRIA INSTITUCIONAL',
          subtitle: 'Conte como a empresa começou, valores e capacidade de entrega.',
          child: Column(
            children: [
              TextFormField(
                controller: _storyCtrl,
                maxLines: 5,
                decoration: wizardInputDecoration(
                  context,
                  label: 'História completa da empresa',
                  hint:
                      'Ex: Fundada em 2016, conectando fábricas e comércio regional...',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _differentialsCtrl,
                maxLines: 2,
                decoration: wizardInputDecoration(
                  context,
                  label: 'Diferenciais (separados por vírgula)',
                  hint: 'Pronta entrega em 48h, Grade flexível, Troca garantida',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < _milestoneDrafts.length; i++) ...[
          WizardSectionCard(
            title: 'MARCO DA TRAJETÓRIA ${i + 1}',
            trailing: _milestoneDrafts.length > 1
                ? IconButton(
                    tooltip: 'Remover marco',
                    onPressed: () {
                      final removed = _milestoneDrafts.removeAt(i);
                      removed.dispose();
                      setState(() {});
                    },
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 19,
                      color: Color(0xFFE11D48),
                    ),
                  )
                : null,
            child: Column(
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 88,
                      child: TextFormField(
                        controller: _milestoneDrafts[i].yearCtrl,
                        keyboardType: TextInputType.number,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'Ano',
                          hint: '2020',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _milestoneDrafts[i].titleCtrl,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'Título do marco',
                          hint: 'Ex: Novo centro logístico',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _milestoneDrafts[i].descCtrl,
                  maxLines: 2,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Descrição do capítulo',
                  ),
                ),
                const SizedBox(height: 10),
                StoreWizardImageUploadField(
                  ownerUid: 'supplier_stories',
                  controller: _milestoneDrafts[i].imageCtrl,
                  label: 'Foto deste momento (opcional)',
                  folder: 'etem/suppliers/stories',
                  assetType: 'banner',
                  fit: BoxFit.cover,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              setState(() => _milestoneDrafts.add(_MilestoneDraft()));
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: tokens.brandGreen,
              side: BorderSide(color: tokens.brandGreen.withValues(alpha: 0.5)),
              minimumSize: const Size.fromHeight(44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text(
              'Adicionar outro marco histórico',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLeadersStep(BuildContext context, WizardThemeTokens tokens) {
    return Column(
      children: [
        for (var i = 0; i < _leaderDrafts.length; i++) ...[
          WizardSectionCard(
            title: 'RESPONSÁVEL ${i + 1}',
            trailing: _leaderDrafts.length > 1
                ? IconButton(
                    tooltip: 'Remover responsável',
                    onPressed: () {
                      final removed = _leaderDrafts.removeAt(i);
                      removed.dispose();
                      setState(() {});
                    },
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 19,
                      color: Color(0xFFE11D48),
                    ),
                  )
                : null,
            child: Column(
              children: [
                TextFormField(
                  controller: _leaderDrafts[i].nameCtrl,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Nome completo',
                    hint: 'Ex: Marcos Vinícius Almeida',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _leaderDrafts[i].roleCtrl,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'Cargo',
                          hint: 'Ex: Diretor Comercial',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _leaderDrafts[i].departmentCtrl,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'Área (opcional)',
                          hint: 'Ex: Atacado',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _leaderDrafts[i].bioCtrl,
                  maxLines: 2,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Apresentação curta (opcional)',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _leaderDrafts[i].phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'WhatsApp / Telefone',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _leaderDrafts[i].emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'E-mail direto',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                StoreWizardImageUploadField(
                  ownerUid: 'supplier_leaders',
                  controller: _leaderDrafts[i].photoCtrl,
                  label: 'Foto do responsável (opcional)',
                  folder: 'etem/suppliers/leaders',
                  assetType: 'perfil',
                  fit: BoxFit.cover,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              setState(() => _leaderDrafts.add(_LeaderDraft()));
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: tokens.brandGreen,
              side: BorderSide(color: tokens.brandGreen.withValues(alpha: 0.5)),
              minimumSize: const Size.fromHeight(44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.person_add_alt_1_outlined),
            label: const Text(
              'Adicionar outro responsável',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVisualAndPublishStep(
    BuildContext context,
    WizardThemeTokens tokens,
  ) {
    final videosCount = _videoDrafts
        .where((v) => !v.isBlank && v.urlCtrl.text.trim().isNotEmpty)
        .length;
    final milestonesCount = _milestoneDrafts
        .where((m) => !m.isBlank && m.titleCtrl.text.trim().isNotEmpty)
        .length;
    final leadersCount = _leaderDrafts
        .where((l) => !l.isBlank && l.nameCtrl.text.trim().isNotEmpty)
        .length;

    return Column(
      children: [
        WizardSectionCard(
          title: 'LOGOTIPO, CAPA E CORES',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StoreWizardImageUploadField(
                ownerUid: 'supplier_brand',
                controller: _logoUrlCtrl,
                label: 'Logo do Fornecedor',
                folder: 'etem/suppliers/logos',
                assetType: 'perfil',
                fit: BoxFit.contain,
              ),
              StoreWizardImageUploadField(
                ownerUid: 'supplier_cover',
                controller: _coverUrlCtrl,
                label: 'Foto de Capa / Fábrica (Opcional)',
                folder: 'etem/suppliers/covers',
                assetType: 'banner',
                fit: BoxFit.cover,
              ),
              Text(
                'Cor principal da capa',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: tokens.title,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _presetColors.map((colorInt) {
                  final selected = _primaryColorValue == colorInt;
                  return InkWell(
                    onTap: () => setState(() => _primaryColorValue = colorInt),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Color(colorInt),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected ? Colors.white : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: selected
                          ? const Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        WizardSectionCard(
          title: 'EXIBIÇÃO & RESUMO',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _SummaryChip(
                    tokens: tokens,
                    icon: Icons.videocam_outlined,
                    label: '$videosCount vídeo(s)',
                  ),
                  _SummaryChip(
                    tokens: tokens,
                    icon: Icons.auto_stories_outlined,
                    label: '$milestonesCount marco(s)',
                  ),
                  _SummaryChip(
                    tokens: tokens,
                    icon: Icons.groups_outlined,
                    label: '$leadersCount responsável(is)',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Posição no catálogo',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: tokens.title,
                      ),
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
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Selo Fornecedor Verificado',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: tokens.title,
                  ),
                ),
                value: _verified,
                activeTrackColor: AppColors.primaryGreen,
                onChanged: (v) => setState(() => _verified = v),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Exibir no catálogo do aplicativo',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: tokens.title,
                  ),
                ),
                value: _isActive,
                activeTrackColor: AppColors.primaryGreen,
                onChanged: (v) => setState(() => _isActive = v),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.tokens,
    required this.icon,
    required this.label,
  });

  final WizardThemeTokens tokens;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: tokens.softGreenBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: tokens.brandGreen),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: tokens.title,
            ),
          ),
        ],
      ),
    );
  }
}
