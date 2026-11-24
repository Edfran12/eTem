import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/widgets/adaptive_logo_box.dart';
import '../../../../core/widgets/step_wizard_sheet.dart';
import '../../../media/data/repositories/media_asset_repository.dart';
import '../../../media/domain/entities/media_asset.dart';
import '../../../media/presentation/widgets/media_gallery_dialog.dart';
import '../../../product_search/data/datasources/cloudinary_image_uploader.dart';
import '../../../product_search/data/services/cep_location_service.dart';
import '../../domain/entities/store_account_profile.dart';

/// Modal moderno em 5 etapas para cadastro e personalização completa da loja.
class StoreProfileWizardSheet extends StatefulWidget {
  const StoreProfileWizardSheet({
    required this.ownerUid,
    required this.initialProfile,
    super.key,
  });

  final String ownerUid;
  final StoreAccountProfile initialProfile;

  static Future<StoreAccountProfile?> show(
    BuildContext context, {
    required String ownerUid,
    required StoreAccountProfile initialProfile,
  }) {
    return showModalBottomSheet<StoreAccountProfile>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => StoreProfileWizardSheet(
        ownerUid: ownerUid,
        initialProfile: initialProfile,
      ),
    );
  }

  @override
  State<StoreProfileWizardSheet> createState() =>
      _StoreProfileWizardSheetState();
}

class _StoreProfileWizardSheetState extends State<StoreProfileWizardSheet> {
  static const List<int> _presetColors = [
    0xFF15B976, // Verde eTem
    0xFF073B3A, // Verde Petróleo Escuro
    0xFF2563EB, // Azul Royal
    0xFF0F172A, // Azul Noturno
    0xFF7C3AED, // Violeta / Roxo
    0xFFDB2777, // Rosa
    0xFFE11D48, // Vermelho Carmim
    0xFFEA580C, // Laranja
    0xFFD97706, // Âmbar / Ouro
    0xFF0D9488, // Verde Água
    0xFF0284C7, // Azul Céu
    0xFF475569, // Cinza Chumbo
  ];

  static const List<WizardStepMeta> _steps = [
    WizardStepMeta(
      title: 'Identidade & Contato',
      shortLabel: 'Identidade',
      subtitle: 'Defina o nome da loja, slogan e canal de atendimento.',
      icon: Icons.storefront_rounded,
    ),
    WizardStepMeta(
      title: 'Localização & CEP',
      shortLabel: 'Endereço',
      subtitle: 'Informe CEP, bairro e cidade para proximidade e rotas.',
      icon: Icons.location_on_outlined,
    ),
    WizardStepMeta(
      title: 'Marca, Fotos & Cores',
      shortLabel: 'Visual',
      subtitle: 'Envie logotipo, foto da fachada e personalize as cores.',
      icon: Icons.palette_outlined,
    ),
    WizardStepMeta(
      title: 'História & Equipe',
      shortLabel: 'Equipe',
      subtitle: 'Conte os diferenciais da loja e apresente os responsáveis.',
      icon: Icons.groups_outlined,
      isOptional: true,
    ),
    WizardStepMeta(
      title: 'Vitrine & Destaques',
      shortLabel: 'Vitrine',
      subtitle: 'Ajuste os cartões promocionais e revise antes de salvar.',
      icon: Icons.auto_awesome_outlined,
      isOptional: true,
    ),
  ];

  final _step0FormKey = GlobalKey<FormState>();
  final _step1FormKey = GlobalKey<FormState>();
  final ScrollController _scrollController = ScrollController();

  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _storeStory;
  late final TextEditingController _phone;
  late final TextEditingController _postalCode;
  late final TextEditingController _address;
  late final TextEditingController _neighborhood;
  late final TextEditingController _city;
  late final TextEditingController _logoUrl;
  late final TextEditingController _coverPhotoUrl;
  late final TextEditingController _primaryColor;
  late final TextEditingController _secondaryColor;
  late final TextEditingController _bannerTitle;
  late final TextEditingController _bannerDescription;
  late final TextEditingController _directorName1;
  late final TextEditingController _directorRole1;
  late final TextEditingController _directorPhotoUrl1;
  late final TextEditingController _directorName2;
  late final TextEditingController _directorRole2;
  late final TextEditingController _directorPhotoUrl2;
  late final TextEditingController _promoCardTitle1;
  late final TextEditingController _promoCardDescription1;
  late final TextEditingController _promoCardBadge1;
  late final TextEditingController _promoCardPhotoUrl1;
  late final TextEditingController _promoCardTitle2;
  late final TextEditingController _promoCardDescription2;
  late final TextEditingController _promoCardBadge2;
  late final TextEditingController _promoCardPhotoUrl2;
  late final Listenable _previewListenable;

  int _currentStep = 0;
  double? _resolvedLat;
  double? _resolvedLng;
  bool _lookingUpCep = false;
  String? _cepFeedback;
  late String _selectedImageKind;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProfile;
    _name = TextEditingController(text: p.name);
    _description = TextEditingController(text: p.description);
    _storeStory = TextEditingController(text: p.storeStory);
    _phone = TextEditingController(text: p.phone);
    _postalCode = TextEditingController(text: p.postalCode);
    _address = TextEditingController(text: p.address);
    _neighborhood = TextEditingController(text: p.neighborhood);
    _city = TextEditingController(text: p.city);
    _resolvedLat = p.latitude;
    _resolvedLng = p.longitude;
    _logoUrl = TextEditingController(text: p.logoUrl);
    _coverPhotoUrl = TextEditingController(text: p.coverPhotoUrl);
    _selectedImageKind = p.imageKind.isEmpty ? 'auto' : p.imageKind;
    _primaryColor = TextEditingController(
      text: _formatColorHex(p.primaryColorValue),
    );
    _secondaryColor = TextEditingController(
      text: _formatColorHex(p.secondaryColorValue),
    );
    _bannerTitle = TextEditingController(text: p.bannerTitle);
    _bannerDescription = TextEditingController(text: p.bannerDescription);
    _directorName1 = TextEditingController(text: p.directorName1);
    _directorRole1 = TextEditingController(text: p.directorRole1);
    _directorPhotoUrl1 = TextEditingController(text: p.directorPhotoUrl1);
    _directorName2 = TextEditingController(text: p.directorName2);
    _directorRole2 = TextEditingController(text: p.directorRole2);
    _directorPhotoUrl2 = TextEditingController(text: p.directorPhotoUrl2);
    _promoCardTitle1 = TextEditingController(
      text: p.promoCardTitle1.isEmpty ? 'ÁUDIO & FONES' : p.promoCardTitle1,
    );
    _promoCardDescription1 = TextEditingController(
      text: p.promoCardDescription1.isEmpty
          ? 'Ofertas com até 35% de desconto para retirar hoje.'
          : p.promoCardDescription1,
    );
    _promoCardBadge1 = TextEditingController(
      text: p.promoCardBadge1.isEmpty ? 'Oferta Local' : p.promoCardBadge1,
    );
    _promoCardPhotoUrl1 = TextEditingController(text: p.promoCardPhotoUrl1);
    _promoCardTitle2 = TextEditingController(
      text: p.promoCardTitle2.isEmpty ? 'ACESSÓRIOS' : p.promoCardTitle2,
    );
    _promoCardDescription2 = TextEditingController(
      text: p.promoCardDescription2.isEmpty
          ? 'Cabos, powerbanks e carregadores pelo menor preço do bairro.'
          : p.promoCardDescription2,
    );
    _promoCardBadge2 = TextEditingController(
      text: p.promoCardBadge2.isEmpty ? 'Menor Preço' : p.promoCardBadge2,
    );
    _promoCardPhotoUrl2 = TextEditingController(text: p.promoCardPhotoUrl2);

    _previewListenable = Listenable.merge([
      _name,
      _description,
      _neighborhood,
      _city,
      _logoUrl,
      _coverPhotoUrl,
      _primaryColor,
      _secondaryColor,
    ]);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _name.dispose();
    _description.dispose();
    _storeStory.dispose();
    _phone.dispose();
    _postalCode.dispose();
    _address.dispose();
    _neighborhood.dispose();
    _city.dispose();
    _logoUrl.dispose();
    _coverPhotoUrl.dispose();
    _primaryColor.dispose();
    _secondaryColor.dispose();
    _bannerTitle.dispose();
    _bannerDescription.dispose();
    _directorName1.dispose();
    _directorRole1.dispose();
    _directorPhotoUrl1.dispose();
    _directorName2.dispose();
    _directorRole2.dispose();
    _directorPhotoUrl2.dispose();
    _promoCardTitle1.dispose();
    _promoCardDescription1.dispose();
    _promoCardBadge1.dispose();
    _promoCardPhotoUrl1.dispose();
    _promoCardTitle2.dispose();
    _promoCardDescription2.dispose();
    _promoCardBadge2.dispose();
    _promoCardPhotoUrl2.dispose();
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

  bool _validateStep(int step) {
    if (step == 0) {
      final form = _step0FormKey.currentState;
      if (form != null) return form.validate();
      return _name.text.trim().isNotEmpty;
    }
    if (step == 1) {
      final form = _step1FormKey.currentState;
      if (form != null) return form.validate();
      return _neighborhood.text.trim().isNotEmpty &&
          _city.text.trim().isNotEmpty;
    }
    return true;
  }

  void _goToStep(int target) {
    if (target == _currentStep || target < 0 || target >= _steps.length) {
      return;
    }
    if (target > _currentStep) {
      if (!_validateStep(_currentStep)) return;
      if (_currentStep == 0 && target > 1) {
        if (_neighborhood.text.trim().isEmpty || _city.text.trim().isEmpty) {
          setState(() => _currentStep = 1);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _step1FormKey.currentState?.validate();
          });
          _scrollToTop();
          return;
        }
      }
    }
    setState(() => _currentStep = target);
    _scrollToTop();
  }

  void _handleNext() {
    if (!_validateStep(_currentStep)) return;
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

  void _handleSubmit() {
    if (_name.text.trim().isEmpty) {
      setState(() => _currentStep = 0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _step0FormKey.currentState?.validate();
      });
      return;
    }
    if (_neighborhood.text.trim().isEmpty || _city.text.trim().isEmpty) {
      setState(() => _currentStep = 1);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _step1FormKey.currentState?.validate();
      });
      return;
    }

    final p = widget.initialProfile;
    Navigator.pop(
      context,
      p.copyWith(
        name: _name.text.trim(),
        description: _description.text.trim(),
        storeStory: _storeStory.text.trim(),
        phone: _phone.text.trim(),
        address: _address.text.trim(),
        postalCode: CepLocationService.formatCep(_postalCode.text),
        latitude: _resolvedLat,
        longitude: _resolvedLng,
        neighborhood: _neighborhood.text.trim(),
        city: _city.text.trim(),
        logoUrl: _logoUrl.text.trim(),
        coverPhotoUrl: _coverPhotoUrl.text.trim(),
        imageKind: _selectedImageKind,
        bannerTitle: _bannerTitle.text.trim(),
        bannerDescription: _bannerDescription.text.trim(),
        primaryColorValue:
            _parseColorHex(_primaryColor.text) ?? p.primaryColorValue,
        secondaryColorValue:
            _parseColorHex(_secondaryColor.text) ?? p.secondaryColorValue,
        directorName1: _directorName1.text.trim(),
        directorRole1: _directorRole1.text.trim(),
        directorPhotoUrl1: _directorPhotoUrl1.text.trim(),
        directorName2: _directorName2.text.trim(),
        directorRole2: _directorRole2.text.trim(),
        directorPhotoUrl2: _directorPhotoUrl2.text.trim(),
        promoCardTitle1: _promoCardTitle1.text.trim(),
        promoCardDescription1: _promoCardDescription1.text.trim(),
        promoCardBadge1: _promoCardBadge1.text.trim(),
        promoCardPhotoUrl1: _promoCardPhotoUrl1.text.trim(),
        promoCardTitle2: _promoCardTitle2.text.trim(),
        promoCardDescription2: _promoCardDescription2.text.trim(),
        promoCardBadge2: _promoCardBadge2.text.trim(),
        promoCardPhotoUrl2: _promoCardPhotoUrl2.text.trim(),
      ),
    );
  }

  Future<void> _runCepSearch() async {
    final digits = CepLocationService.normalizeCep(_postalCode.text);
    if (digits.length != 8) {
      setState(() => _cepFeedback = 'Informe os 8 dígitos do CEP da loja.');
      return;
    }
    setState(() {
      _lookingUpCep = true;
      _cepFeedback = null;
    });
    final result = await CepLocationService.lookupCep(digits);
    if (!mounted) return;
    setState(() {
      _lookingUpCep = false;
      if (result == null) {
        _cepFeedback =
            'CEP não encontrado. Você pode preencher o endereço manualmente abaixo.';
      } else {
        _postalCode.text = result.cep;
        if (result.street.isNotEmpty) _address.text = result.street;
        if (result.neighborhood.isNotEmpty) {
          _neighborhood.text = result.neighborhood;
        }
        if (result.city.isNotEmpty) _city.text = result.city;
        _resolvedLat = result.coordinates.latitude;
        _resolvedLng = result.coordinates.longitude;
        _cepFeedback =
            'Localização confirmada: ${result.neighborhood.isNotEmpty ? '${result.neighborhood}, ' : ''}${result.city} (${result.state})';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return StepWizardSheet(
      title: 'Personalizar Loja e Perfil',
      headerIcon: Icons.store_mall_directory_rounded,
      steps: _steps,
      currentStep: _currentStep,
      onSelectStep: _goToStep,
      onCancel: () => Navigator.pop(context),
      onPrevious: _handlePrevious,
      onNext: _handleNext,
      onSubmit: _handleSubmit,
      saveLabel: 'Salvar loja',
      scrollController: _scrollController,
      stepBody: switch (_currentStep) {
        0 => _buildIdentityStep(context),
        1 => _buildLocationStep(context),
        2 => _buildVisualStep(context),
        3 => _buildStoryAndTeamStep(context),
        _ => _buildShowcaseStep(context),
      },
    );
  }

  Widget _buildIdentityStep(BuildContext context) {
    return Form(
      key: _step0FormKey,
      child: Column(
        children: [
          WizardSectionCard(
            title: 'DADOS PRINCIPAIS DA LOJA',
            subtitle: 'Essas informações aparecem no cabeçalho da vitrine e na busca.',
            child: Column(
              children: [
                TextFormField(
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Nome da loja *',
                    hint: 'Ex: Calçados & Estilo Centro',
                    prefixIcon: const Icon(Icons.storefront_rounded, size: 19),
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Informe o nome da loja.'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Descrição curta / slogan',
                    hint: 'Ex: Calçados, vestuário e acessórios com entrega local.',
                    prefixIcon: const Icon(Icons.notes_rounded, size: 19),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          WizardSectionCard(
            title: 'CANAL DE CONTATO',
            subtitle: 'Usado para atendimento e exibição prática aos consumidores.',
            child: TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: wizardInputDecoration(
                context,
                label: 'Telefone / WhatsApp',
                hint: 'Ex: (75) 99999-0000',
                prefixIcon: const Icon(Icons.call_outlined, size: 19),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationStep(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 440;

    return Form(
      key: _step1FormKey,
      child: Column(
        children: [
          WizardSectionCard(
            title: 'BUSCA RÁPIDA POR CEP',
            subtitle:
                'Preencha automaticamente rua, bairro, cidade e coordenadas GPS para rotas.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _postalCode,
                        keyboardType: TextInputType.number,
                        decoration: wizardInputDecoration(
                          context,
                          label: 'CEP da loja',
                          hint: 'Ex: 44001-000',
                          prefixIcon: const Icon(
                            Icons.markunread_mailbox_outlined,
                            size: 19,
                          ),
                          suffixIcon: _lookingUpCep
                              ? const Padding(
                                  padding: EdgeInsets.all(11),
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                              : null,
                        ),
                        onChanged: (value) {
                          _resolvedLat = null;
                          _resolvedLng = null;
                          if (CepLocationService.normalizeCep(value).length ==
                              8) {
                            _runCepSearch();
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 48,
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
                        label: const Text(
                          'Buscar',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_cepFeedback != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: _resolvedLat != null
                          ? tokens.softGreenBg
                          : const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _resolvedLat != null
                            ? tokens.brandGreen.withValues(alpha: 0.4)
                            : const Color(0xFFF59E0B).withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _resolvedLat != null
                              ? Icons.check_circle_outline_rounded
                              : Icons.info_outline_rounded,
                          size: 16,
                          color: _resolvedLat != null
                              ? tokens.brandGreen
                              : const Color(0xFFB45309),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _cepFeedback!,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: _resolvedLat != null
                                  ? tokens.title
                                  : const Color(0xFF92400E),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          WizardSectionCard(
            title: 'ENDEREÇO DA LOJA',
            subtitle:
                'Clientes podem abrir esse endereço direto no Google Maps ou Waze.',
            child: Column(
              children: [
                TextFormField(
                  controller: _address,
                  textInputAction: TextInputAction.next,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Endereço comercial',
                    hint: 'Ex: Av. Getúlio Vargas, 500',
                    prefixIcon: const Icon(Icons.signpost_outlined, size: 19),
                  ),
                ),
                const SizedBox(height: 14),
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _neighborhood,
                          textInputAction: TextInputAction.next,
                          decoration: wizardInputDecoration(
                            context,
                            label: 'Bairro *',
                            hint: 'Ex: Centro',
                            prefixIcon: const Icon(
                              Icons.holiday_village_outlined,
                              size: 19,
                            ),
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty)
                                  ? 'Campo obrigatório.'
                                  : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _city,
                          decoration: wizardInputDecoration(
                            context,
                            label: 'Cidade *',
                            hint: 'Ex: Feira de Santana',
                            prefixIcon: const Icon(
                              Icons.location_city_outlined,
                              size: 19,
                            ),
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty)
                                  ? 'Campo obrigatório.'
                                  : null,
                        ),
                      ),
                    ],
                  )
                else ...[
                  TextFormField(
                    controller: _neighborhood,
                    textInputAction: TextInputAction.next,
                    decoration: wizardInputDecoration(
                      context,
                      label: 'Bairro *',
                      hint: 'Ex: Centro',
                      prefixIcon: const Icon(
                        Icons.holiday_village_outlined,
                        size: 19,
                      ),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Campo obrigatório.'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _city,
                    decoration: wizardInputDecoration(
                      context,
                      label: 'Cidade *',
                      hint: 'Ex: Feira de Santana',
                      prefixIcon: const Icon(
                        Icons.location_city_outlined,
                        size: 19,
                      ),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Campo obrigatório.'
                        : null,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVisualStep(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    return Column(
      children: [
        // Prévia em tempo real da vitrine da loja
        WizardSectionCard(
          title: 'PRÉVIA EM TEMPO REAL',
          child: ListenableBuilder(
            listenable: _previewListenable,
            builder: (context, _) {
              final primary = Color(
                _parseColorHex(_primaryColor.text) ??
                    widget.initialProfile.primaryColorValue,
              );
              final secondary = Color(
                _parseColorHex(_secondaryColor.text) ??
                    widget.initialProfile.secondaryColorValue,
              );
              final displayName = _name.text.trim().isEmpty
                  ? 'Nome da sua loja'
                  : _name.text.trim();
              final locationText = [
                _neighborhood.text.trim(),
                _city.text.trim(),
              ].where((e) => e.isNotEmpty).join(' · ');
              final logo = _logoUrl.text.trim();
              final cover = _coverPhotoUrl.text.trim();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 82,
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [primary, secondary],
                      ),
                    ),
                    child: cover.isNotEmpty
                        ? Image.network(
                            cover,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          )
                        : Stack(
                            children: [
                              Positioned(
                                right: -14,
                                top: -18,
                                child: Container(
                                  width: 90,
                                  height: 90,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              Align(
                                alignment: Alignment.bottomLeft,
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Text(
                                    'Capa do perfil da loja',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.9,
                                      ),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      // Logo com moldura adaptativa fiel ao perfil da loja
                      AdaptiveLogoBox(
                        imageUrl: logo,
                        size: 50,
                        borderRadius: 10,
                        borderColor: tokens.border,
                        fallbackIcon: Icons.storefront_rounded,
                        fallbackIconColor: tokens.brandGreen,
                        fallbackBackgroundColor: tokens.softGreenBg,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: tokens.title,
                              ),
                            ),
                            if (locationText.isNotEmpty)
                              Text(
                                locationText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: tokens.muted,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        WizardSectionCard(
          title: 'IMAGENS DA MARCA E FACHADA',
          subtitle:
              'Os botões ficam organizados sem cortes ou quebras em qualquer tela.',
          child: Column(
            children: [
              StoreWizardImageUploadField(
                ownerUid: widget.ownerUid,
                controller: _logoUrl,
                label: 'Logotipo da Loja (Marca)',
                folder: 'etem/perfis/${widget.ownerUid}',
                assetType: 'perfil',
                fit: BoxFit.contain,
              ),
              StoreWizardImageUploadField(
                ownerUid: widget.ownerUid,
                controller: _coverPhotoUrl,
                label: 'Foto da Fachada / Capa (Opcional)',
                folder: 'etem/fachadas/${widget.ownerUid}',
                assetType: 'banner',
                fit: BoxFit.cover,
              ),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue:
                    const {'auto', 'logo', 'photo'}.contains(_selectedImageKind)
                    ? _selectedImageKind
                    : 'auto',
                decoration: wizardInputDecoration(
                  context,
                  label: 'Exibição da imagem nos cards',
                  helperText:
                      'Logos ficam centralizadas sem cortes; fotos preenchem o espaço.',
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'auto',
                    child: Text(
                      'Detectar automaticamente',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'logo',
                    child: Text(
                      'Sempre Logo (centralizada)',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'photo',
                    child: Text(
                      'Sempre Foto da loja (capa)',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedImageKind = value);
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        WizardSectionCard(
          title: 'CORES DA LOJA',
          subtitle: 'Escolha a identidade cromática do topo da vitrine.',
          child: Column(
            children: [
              _WizardColorSelector(
                controller: _primaryColor,
                label: 'Cor Principal da Vitrine',
                fallbackColor: widget.initialProfile.primaryColorValue,
                presetColors: _presetColors,
              ),
              const SizedBox(height: 10),
              _WizardColorSelector(
                controller: _secondaryColor,
                label: 'Cor Secundária da Vitrine',
                fallbackColor: widget.initialProfile.secondaryColorValue,
                presetColors: _presetColors,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStoryAndTeamStep(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    return Column(
      children: [
        WizardSectionCard(
          title: 'SOBRE A LOJA (HISTÓRIA INSTITUCIONAL)',
          subtitle: 'Exibida na aba Sobre a Loja para gerar confiança.',
          child: TextFormField(
            controller: _storeStory,
            maxLines: 4,
            decoration: wizardInputDecoration(
              context,
              label: 'História e diferenciais da loja',
              hint: 'Conte quando surgiu, atendimento e garantias oferecidas...',
            ),
          ),
        ),
        const SizedBox(height: 14),
        WizardSectionCard(
          title: 'RESPONSÁVEIS & DIRETORES',
          subtitle: 'Apresente até 2 pessoas que representam a loja.',
          child: Column(
            children: [
              _DirectorCard(
                tokens: tokens,
                title: 'Responsável 1',
                ownerUid: widget.ownerUid,
                nameCtrl: _directorName1,
                roleCtrl: _directorRole1,
                photoCtrl: _directorPhotoUrl1,
                roleHint: 'Cargo (ex.: Fundadora, Diretor Comercial)',
              ),
              const SizedBox(height: 12),
              _DirectorCard(
                tokens: tokens,
                title: 'Responsável 2 (Opcional)',
                ownerUid: widget.ownerUid,
                nameCtrl: _directorName2,
                roleCtrl: _directorRole2,
                photoCtrl: _directorPhotoUrl2,
                roleHint: 'Cargo (ex.: Gerente de Atendimento)',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildShowcaseStep(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final hasIdentity = _name.text.trim().isNotEmpty;
    final hasLocation =
        _neighborhood.text.trim().isNotEmpty && _city.text.trim().isNotEmpty;
    final hasMedia =
        _logoUrl.text.trim().isNotEmpty ||
        _coverPhotoUrl.text.trim().isNotEmpty;

    return Column(
      children: [
        WizardSectionCard(
          title: 'BANNER DE DESTAQUE NA VITRINE',
          subtitle: 'Título e mensagem exibidos nos destaques da sua loja.',
          child: Column(
            children: [
              TextFormField(
                controller: _bannerTitle,
                decoration: wizardInputDecoration(
                  context,
                  label: 'Título do destaque na vitrine',
                  hint: 'Ex: Entrega expressa no bairro',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bannerDescription,
                maxLines: 2,
                decoration: wizardInputDecoration(
                  context,
                  label: 'Mensagem do destaque',
                  hint: 'Ex: Condições especiais para retirada na loja física.',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        WizardSectionCard(
          title: 'CARDS PROMOCIONAIS DA VITRINE',
          subtitle: 'Personalize até 2 cards promocionais com foto e etiqueta.',
          child: Column(
            children: [
              _PromoCardBlock(
                tokens: tokens,
                title: 'Card de Destaque 1',
                ownerUid: widget.ownerUid,
                titleCtrl: _promoCardTitle1,
                descCtrl: _promoCardDescription1,
                badgeCtrl: _promoCardBadge1,
                badgeLabel: 'Etiqueta (ex: Oferta Local)',
                photoCtrl: _promoCardPhotoUrl1,
                photoLabel: 'Foto do Card 1 (Cloudinary)',
              ),
              const SizedBox(height: 12),
              _PromoCardBlock(
                tokens: tokens,
                title: 'Card de Destaque 2',
                ownerUid: widget.ownerUid,
                titleCtrl: _promoCardTitle2,
                descCtrl: _promoCardDescription2,
                badgeCtrl: _promoCardBadge2,
                badgeLabel: 'Etiqueta (ex: Menor Preço)',
                photoCtrl: _promoCardPhotoUrl2,
                photoLabel: 'Foto do Card 2 (Cloudinary)',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        WizardSectionCard(
          title: 'RESUMO DA CONFIGURAÇÃO',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SummaryStatusPill(
                tokens: tokens,
                label: 'Identidade',
                done: hasIdentity,
              ),
              _SummaryStatusPill(
                tokens: tokens,
                label: 'Localização',
                done: hasLocation,
              ),
              _SummaryStatusPill(
                tokens: tokens,
                label: 'Logo / Fachada',
                done: hasMedia,
              ),
              _SummaryStatusPill(
                tokens: tokens,
                label: 'História / Equipe',
                done:
                    _storeStory.text.trim().isNotEmpty ||
                    _directorName1.text.trim().isNotEmpty,
              ),
            ],
          ),
        ),
      ],
    );
  }

  static int? _parseColorHex(String value) {
    final normalized = value.trim().replaceFirst('#', '');
    if (!RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(normalized)) return null;
    return int.tryParse('FF$normalized', radix: 16);
  }

  static String _formatColorHex(int value) =>
      '#${(value & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// Bloco reutilizável de upload de imagem (Galeria, Câmera, Cloudinary) sem quebra
/// de texto em telas estreitas.
class StoreWizardImageUploadField extends StatefulWidget {
  const StoreWizardImageUploadField({
    required this.ownerUid,
    required this.controller,
    required this.label,
    required this.folder,
    required this.assetType,
    this.fit = BoxFit.cover,
    super.key,
  });

  final String ownerUid;
  final TextEditingController controller;
  final String label;
  final String folder;
  final String assetType;
  final BoxFit fit;

  @override
  State<StoreWizardImageUploadField> createState() =>
      _StoreWizardImageUploadFieldState();
}

class _StoreWizardImageUploadFieldState
    extends State<StoreWizardImageUploadField> {
  bool _isUploading = false;

  Future<void> _pickAndUpload(ImageSource source) async {
    try {
      final pickedFile = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (pickedFile == null) return;

      if (mounted) setState(() => _isUploading = true);
      final bytes = await pickedFile.readAsBytes();
      final result = await CloudinaryImageUploader.upload(
        bytes: bytes,
        fileName: pickedFile.name,
        folder: widget.folder,
        tags: [widget.assetType, 'userId_${widget.ownerUid}'],
      );
      widget.controller.text = result.secureUrl;

      try {
        await MediaAssetRepository.saveAsset(
          MediaAsset(
            id: '',
            imageUrl: result.secureUrl,
            publicId: result.publicId,
            userId: widget.ownerUid,
            type: widget.assetType,
            createdAt: DateTime.now(),
            fileName: pickedFile.name,
          ),
        );
      } catch (_) {}

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto enviada com sucesso para o Cloudinary!'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro no upload para Cloudinary: $error'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _pickFromCloudGallery() async {
    final selected = await MediaGalleryDialog.show(
      context,
      userId: widget.ownerUid,
      initialType: widget.assetType,
    );
    if (selected != null && selected.isNotEmpty && mounted) {
      widget.controller.text = selected;
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final hasImage = widget.controller.text.trim().isNotEmpty;
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: tokens.title,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tokens.subtleBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: hasImage ? tokens.brandGreen : tokens.border,
                    width: hasImage ? 1.4 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasImage) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Stack(
                          alignment: Alignment.topRight,
                          children: [
                            Container(
                              height: 124,
                              width: double.infinity,
                              color: tokens.cardBg,
                              child: Image.network(
                                widget.controller.text.trim(),
                                fit: widget.fit,
                                errorBuilder: (_, _, _) => Center(
                                  child: Icon(
                                    Icons.broken_image_rounded,
                                    color: tokens.muted,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.cloud_done_rounded,
                                      size: 13,
                                      color: Color(0xFF4ADE80),
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Cloudinary',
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
                            Padding(
                              padding: const EdgeInsets.all(6),
                              child: InkWell(
                                onTap: () {
                                  widget.controller.clear();
                                  setState(() {});
                                },
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  padding: const EdgeInsets.all(5),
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
                    if (_isUploading)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Enviando para o Cloudinary...',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: tokens.brandGreen,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () =>
                                _pickAndUpload(ImageSource.gallery),
                            style: FilledButton.styleFrom(
                              backgroundColor: tokens.softGreenBg,
                              foregroundColor: tokens.title,
                              minimumSize: const Size(0, 38),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            icon: const Icon(
                              Icons.photo_library_outlined,
                              size: 17,
                            ),
                            label: Text(
                              hasImage ? 'Trocar foto' : 'Galeria',
                              maxLines: 1,
                              softWrap: false,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _pickAndUpload(ImageSource.camera),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: tokens.title,
                              side: BorderSide(color: tokens.border),
                              minimumSize: const Size(0, 38),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            icon: const Icon(
                              Icons.photo_camera_outlined,
                              size: 17,
                            ),
                            label: const Text(
                              'Câmera',
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: _pickFromCloudGallery,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: tokens.title,
                              side: BorderSide(color: tokens.border),
                              minimumSize: const Size(0, 38),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            icon: const Icon(
                              Icons.cloud_queue_rounded,
                              size: 17,
                            ),
                            label: const Text(
                              'Salvas',
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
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
      },
    );
  }
}

class _WizardColorSelector extends StatefulWidget {
  const _WizardColorSelector({
    required this.controller,
    required this.label,
    required this.fallbackColor,
    required this.presetColors,
  });

  final TextEditingController controller;
  final String label;
  final int fallbackColor;
  final List<int> presetColors;

  @override
  State<_WizardColorSelector> createState() => _WizardColorSelectorState();
}

class _WizardColorSelectorState extends State<_WizardColorSelector> {
  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final currentColorValue =
        _StoreProfileWizardSheetState._parseColorHex(widget.controller.text) ??
        widget.fallbackColor;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.subtleBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Color(currentColorValue),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1F000000),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: tokens.title,
                  ),
                ),
              ),
              Text(
                _StoreProfileWizardSheetState._formatColorHex(
                  currentColorValue,
                ),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: tokens.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.presetColors.map((colorValue) {
              final isSelected = currentColorValue == colorValue;
              return InkWell(
                onTap: () {
                  widget.controller.text =
                      _StoreProfileWizardSheetState._formatColorHex(colorValue);
                  setState(() {});
                },
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Color(colorValue),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? Colors.white : Colors.transparent,
                      width: 2.5,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: Color(colorValue).withValues(alpha: 0.6),
                              blurRadius: 6,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                  child: isSelected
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
    );
  }
}

class _DirectorCard extends StatelessWidget {
  const _DirectorCard({
    required this.tokens,
    required this.title,
    required this.ownerUid,
    required this.nameCtrl,
    required this.roleCtrl,
    required this.photoCtrl,
    required this.roleHint,
  });

  final WizardThemeTokens tokens;
  final String title;
  final String ownerUid;
  final TextEditingController nameCtrl;
  final TextEditingController roleCtrl;
  final TextEditingController photoCtrl;
  final String roleHint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.subtleBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: tokens.title,
            ),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: nameCtrl,
            decoration: wizardInputDecoration(context, label: 'Nome completo'),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: roleCtrl,
            decoration: wizardInputDecoration(context, label: roleHint),
          ),
          const SizedBox(height: 10),
          StoreWizardImageUploadField(
            ownerUid: ownerUid,
            controller: photoCtrl,
            label: 'Foto de $title',
            folder: 'etem/diretores/$ownerUid',
            assetType: 'perfil',
            fit: BoxFit.cover,
          ),
        ],
      ),
    );
  }
}

class _PromoCardBlock extends StatelessWidget {
  const _PromoCardBlock({
    required this.tokens,
    required this.title,
    required this.ownerUid,
    required this.titleCtrl,
    required this.descCtrl,
    required this.badgeCtrl,
    required this.badgeLabel,
    required this.photoCtrl,
    required this.photoLabel,
  });

  final WizardThemeTokens tokens;
  final String title;
  final String ownerUid;
  final TextEditingController titleCtrl;
  final TextEditingController descCtrl;
  final TextEditingController badgeCtrl;
  final String badgeLabel;
  final TextEditingController photoCtrl;
  final String photoLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.subtleBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: tokens.title,
            ),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: titleCtrl,
            decoration: wizardInputDecoration(context, label: 'Título do card'),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: descCtrl,
            maxLines: 2,
            decoration: wizardInputDecoration(
              context,
              label: 'Descrição / Subtítulo',
            ),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: badgeCtrl,
            decoration: wizardInputDecoration(context, label: badgeLabel),
          ),
          const SizedBox(height: 10),
          StoreWizardImageUploadField(
            ownerUid: ownerUid,
            controller: photoCtrl,
            label: photoLabel,
            folder: 'etem/destaques/$ownerUid',
            assetType: 'perfil',
            fit: BoxFit.cover,
          ),
        ],
      ),
    );
  }
}

class _SummaryStatusPill extends StatelessWidget {
  const _SummaryStatusPill({
    required this.tokens,
    required this.label,
    required this.done,
  });

  final WizardThemeTokens tokens;
  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: done ? tokens.softGreenBg : tokens.subtleBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: done ? tokens.brandGreen.withValues(alpha: 0.45) : tokens.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 14,
            color: done ? tokens.brandGreen : tokens.muted,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: done ? tokens.title : tokens.muted,
            ),
          ),
        ],
      ),
    );
  }
}
