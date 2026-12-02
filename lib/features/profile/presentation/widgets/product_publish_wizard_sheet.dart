import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/step_wizard_sheet.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../domain/entities/store_account_profile.dart';
import 'store_profile_wizard_sheet.dart';

/// Resultado do assistente guiado de publicação/edição de produto.
class ProductPublishResult {
  const ProductPublishResult({
    required this.product,
    required this.featured,
  });

  final Product product;
  final bool featured;
}

/// Modal moderno em 3 etapas para publicação e edição de produtos da loja.
class ProductPublishWizardSheet extends StatefulWidget {
  const ProductPublishWizardSheet({
    required this.ownerUid,
    required this.profile,
    this.initialProduct,
    this.initialCategory,
    this.initialFeatured = false,
    this.sortOrder = 0,
    super.key,
  });

  final String ownerUid;
  final StoreAccountProfile profile;
  final Product? initialProduct;
  final String? initialCategory;
  final bool initialFeatured;
  final int sortOrder;

  static Future<ProductPublishResult?> show(
    BuildContext context, {
    required String ownerUid,
    required StoreAccountProfile profile,
    Product? initialProduct,
    String? initialCategory,
    bool initialFeatured = false,
    int sortOrder = 0,
  }) {
    return showModalBottomSheet<ProductPublishResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => ProductPublishWizardSheet(
        ownerUid: ownerUid,
        profile: profile,
        initialProduct: initialProduct,
        initialCategory: initialCategory,
        initialFeatured: initialFeatured,
        sortOrder: sortOrder,
      ),
    );
  }

  @override
  State<ProductPublishWizardSheet> createState() =>
      _ProductPublishWizardSheetState();
}

class _ProductPublishWizardSheetState extends State<ProductPublishWizardSheet> {
  static const List<String> _suggestedCategories = [
    'Moda & Vestuário',
    'Calçados',
    'Eletrônicos',
    'Beleza & Cosméticos',
    'Casa & Decoração',
    'Alimentos & Bebidas',
    'Acessórios',
    'Artigos Católicos',
    'Devoção & Fé',
    'Cultura Afro',
    'Moda Afro',
    'Beleza Afro',
    'Artesanato',
    'Livros & Papelaria',
    'Pet Shop',
    'Saúde & Bem-estar',
    'Infantil',
    'Esporte & Lazer',
    'Automotivo',
    'Serviços',
  ];

  static const List<WizardStepMeta> _steps = [
    WizardStepMeta(
      title: 'Produto & Categoria',
      shortLabel: 'Produto',
      subtitle: 'Informe nome, categoria e detalhes que destacam o item.',
      icon: Icons.inventory_2_outlined,
    ),
    WizardStepMeta(
      title: 'Preço & Oferta',
      shortLabel: 'Preço',
      subtitle: 'Configure valor, desconto promocional e visibilidade.',
      icon: Icons.local_offer_outlined,
    ),
    WizardStepMeta(
      title: 'Foto & Pré-visualização',
      shortLabel: 'Foto',
      subtitle: 'Adicione a imagem principal e confira como ficará na vitrine.',
      icon: Icons.photo_camera_outlined,
    ),
  ];

  final _step0FormKey = GlobalKey<FormState>();
  final _step1FormKey = GlobalKey<FormState>();
  final ScrollController _scrollController = ScrollController();

  late final TextEditingController _name;
  late final TextEditingController _category;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _oldPrice;
  late final TextEditingController _imageUrl;

  int _currentStep = 0;
  bool _hasPromo = false;
  bool _published = true;
  bool _featured = false;
  bool _showCategoryChoices = false;

  bool get _isEditing => widget.initialProduct != null;

  @override
  void initState() {
    super.initState();
    final product = widget.initialProduct;
    _name = TextEditingController(text: product?.name ?? '');
    _category = TextEditingController(
      text: product?.category ?? widget.initialCategory ?? '',
    );
    _description = TextEditingController(text: product?.description ?? '');
    _price = TextEditingController(text: _stripCurrency(product?.price ?? ''));
    _oldPrice = TextEditingController(
      text: _stripCurrency(product?.oldPrice ?? ''),
    );
    _imageUrl = TextEditingController(text: product?.imageUrl ?? '');

    _hasPromo = (product?.oldPrice ?? '').trim().isNotEmpty;
    _published = product?.published ?? true;
    _featured = widget.initialFeatured;
    _showCategoryChoices = _category.text.trim().isEmpty;

    _name.addListener(_onFieldChanged);
    _category.addListener(_onFieldChanged);
    _price.addListener(_onFieldChanged);
    _oldPrice.addListener(_onFieldChanged);
    _imageUrl.addListener(_onFieldChanged);
  }

  @override
  void dispose() {
    _name.removeListener(_onFieldChanged);
    _category.removeListener(_onFieldChanged);
    _price.removeListener(_onFieldChanged);
    _oldPrice.removeListener(_onFieldChanged);
    _imageUrl.removeListener(_onFieldChanged);
    _scrollController.dispose();
    _name.dispose();
    _category.dispose();
    _description.dispose();
    _price.dispose();
    _oldPrice.dispose();
    _imageUrl.dispose();
    super.dispose();
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  String _stripCurrency(String raw) {
    return raw.replaceAll('R\$', '').trim();
  }

  double? _parsePrice(String value) {
    final text = value.trim().replaceAll(RegExp(r'[^0-9,.]'), '');
    if (text.isEmpty) return null;
    final normalized = text.contains(',')
        ? text.replaceAll('.', '').replaceAll(',', '.')
        : text;
    final amount = double.tryParse(normalized);
    return amount != null && amount > 0 ? amount : null;
  }

  String _formatPrice(double amount) =>
      'R\$ ${amount.toStringAsFixed(2).replaceAll('.', ',')}';

  int get _computedDiscount {
    if (!_hasPromo) return 0;
    final current = _parsePrice(_price.text);
    final previous = _parsePrice(_oldPrice.text);
    if (current == null || previous == null || previous <= current) return 0;
    return ((previous - current) / previous * 100).round();
  }

  double get _computedSavings {
    if (!_hasPromo) return 0;
    final current = _parsePrice(_price.text);
    final previous = _parsePrice(_oldPrice.text);
    if (current == null || previous == null || previous <= current) return 0;
    return previous - current;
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
      return _step0FormKey.currentState?.validate() ?? true;
    }
    if (_currentStep == 1) {
      return _step1FormKey.currentState?.validate() ?? true;
    }
    return true;
  }

  void _goToStep(int target) {
    if (target == _currentStep) return;
    if (target > _currentStep && !_validateCurrentStep()) return;
    setState(() => _currentStep = target.clamp(0, _steps.length - 1));
    _scrollToTop();
  }

  void _handleNext() {
    if (!_validateCurrentStep()) return;
    if (_currentStep < _steps.length - 1) {
      setState(() => _currentStep += 1);
      _scrollToTop();
    }
  }

  void _handlePrevious() {
    if (_currentStep > 0) {
      setState(() => _currentStep -= 1);
      _scrollToTop();
    }
  }

  void _handleSubmit() {
    if (_name.text.trim().isEmpty || _category.text.trim().isEmpty) {
      setState(() => _currentStep = 0);
      _scrollToTop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _step0FormKey.currentState?.validate();
      });
      return;
    }

    final currentPrice = _parsePrice(_price.text);
    final previousPrice = _hasPromo ? _parsePrice(_oldPrice.text) : null;
    if (currentPrice == null ||
        (_hasPromo &&
            previousPrice != null &&
            previousPrice <= currentPrice)) {
      setState(() => _currentStep = 1);
      _scrollToTop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _step1FormKey.currentState?.validate();
      });
      return;
    }

    final profile = widget.profile;
    final product = widget.initialProduct;
    final discount =
        previousPrice != null && previousPrice > currentPrice
            ? ((previousPrice - currentPrice) / previousPrice * 100).round()
            : 0;

    final resultProduct = Product(
      id: product?.id ?? '',
      ownerUid: widget.ownerUid,
      name: _name.text.trim(),
      store: profile.name,
      category: _category.text.trim(),
      neighborhood: profile.neighborhood,
      distanceInKm: 0,
      hasDistance: false,
      oldPrice: previousPrice == null ? '' : _formatPrice(previousPrice),
      price: _formatPrice(currentPrice),
      discount: discount,
      city: profile.city,
      description: _description.text.trim(),
      imageUrl: _imageUrl.text.trim(),
      storePhone: profile.phone,
      storeAddress: profile.address,
      storePostalCode: profile.postalCode,
      storeLatitude: profile.latitude,
      storeLongitude: profile.longitude,
      storeDescription: profile.description,
      storeLogoUrl: profile.logoUrl,
      storeCoverPhotoUrl: profile.coverPhotoUrl,
      storeImageKind: profile.imageKind,
      storePrimaryColorValue: profile.primaryColorValue,
      storeSecondaryColorValue: profile.secondaryColorValue,
      storeBannerTitle: profile.bannerTitle,
      storeBannerDescription: profile.bannerDescription,
      storeCategoryOrder: profile.categoryOrder,
      storeDirectorName1: profile.directorName1,
      storeDirectorRole1: profile.directorRole1,
      storeDirectorPhotoUrl1: profile.directorPhotoUrl1,
      storeDirectorName2: profile.directorName2,
      storeDirectorRole2: profile.directorRole2,
      storeDirectorPhotoUrl2: profile.directorPhotoUrl2,
      storePromoCardTitle1: profile.promoCardTitle1,
      storePromoCardDescription1: profile.promoCardDescription1,
      storePromoCardBadge1: profile.promoCardBadge1,
      storePromoCardPhotoUrl1: profile.promoCardPhotoUrl1,
      storePromoCardTitle2: profile.promoCardTitle2,
      storePromoCardDescription2: profile.promoCardDescription2,
      storePromoCardBadge2: profile.promoCardBadge2,
      storePromoCardPhotoUrl2: profile.promoCardPhotoUrl2,
      storeRating: profile.rating,
      storeReviewCount: profile.reviewCount,
      published: _published,
      sortOrder: product?.sortOrder ?? widget.sortOrder,
    );

    Navigator.of(context).pop(
      ProductPublishResult(
        product: resultProduct,
        featured: _featured,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StepWizardSheet(
      title: _isEditing ? 'Editar produto' : 'Publicar produto',
      headerIcon: _isEditing ? Icons.edit_note_rounded : Icons.publish_rounded,
      steps: _steps,
      currentStep: _currentStep,
      onSelectStep: _goToStep,
      onCancel: () => Navigator.of(context).pop(),
      onPrevious: _handlePrevious,
      onNext: _handleNext,
      onSubmit: _handleSubmit,
      saveLabel: _isEditing ? 'Salvar alterações' : 'Publicar produto',
      nextLabel: 'Próxima etapa',
      scrollController: _scrollController,
      stepBody: switch (_currentStep) {
        0 => _buildStep0Basics(context),
        1 => _buildStep1Pricing(context),
        _ => _buildStep2MediaPreview(context),
      },
    );
  }

  Widget _buildStep0Basics(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final selectedCategory = _category.text.trim();

    return Form(
      key: _step0FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WizardSectionCard(
            title: 'DADOS DO PRODUTO',
            subtitle:
                'Um título claro e uma boa descrição aumentam as conversões na vitrine.',
            child: Column(
              children: [
                TextFormField(
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Nome do produto *',
                    hint: 'Ex.: Tênis Running Pro Masculino',
                    prefixIcon: const Icon(Icons.shopping_bag_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Informe o nome do produto.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  maxLength: 400,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Descrição e diferenciais',
                    hint: 'Informe tamanho, cor, material, marca ou garantia...',
                    prefixIcon: const Icon(Icons.description_outlined),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          WizardSectionCard(
            title: 'CATEGORIA NA VITRINE',
            subtitle: 'Ajuda os clientes a encontrarem seu produto na busca.',
            trailing: selectedCategory.isNotEmpty
                ? TextButton.icon(
                    onPressed: () => setState(
                      () => _showCategoryChoices = !_showCategoryChoices,
                    ),
                    icon: Icon(
                      _showCategoryChoices
                          ? Icons.expand_less_rounded
                          : Icons.swap_horiz_rounded,
                      size: 16,
                    ),
                    label: Text(
                      _showCategoryChoices ? 'Ocultar opções' : 'Trocar',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (selectedCategory.isNotEmpty && !_showCategoryChoices) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.chipSelectedBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: tokens.brandGreen.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 18,
                          color: tokens.brandGreen,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            selectedCategory,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: tokens.title,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final cat in _suggestedCategories)
                        ChoiceChip(
                          label: Text(cat),
                          selected: selectedCategory.toLowerCase() ==
                              cat.toLowerCase(),
                          selectedColor: tokens.chipSelectedBg,
                          backgroundColor: tokens.subtleBg,
                          side: BorderSide(
                            color: selectedCategory.toLowerCase() ==
                                    cat.toLowerCase()
                                ? tokens.brandGreen
                                : tokens.border,
                          ),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: selectedCategory.toLowerCase() ==
                                    cat.toLowerCase()
                                ? tokens.brandGreen
                                : tokens.body,
                          ),
                          onSelected: (_) {
                            setState(() {
                              _category.text = cat;
                              _showCategoryChoices = false;
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _category,
                    textInputAction: TextInputAction.done,
                    decoration: wizardInputDecoration(
                      context,
                      label: 'Categoria *',
                      hint: 'Ou digite uma categoria personalizada',
                      prefixIcon: const Icon(Icons.category_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Selecione ou digite uma categoria.';
                      }
                      return null;
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep1Pricing(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final discount = _computedDiscount;
    final savings = _computedSavings;

    return Form(
      key: _step1FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WizardSectionCard(
            title: 'PREÇO E OFERTA',
            subtitle:
                'Produtos com preço promocional aparecem automaticamente na aba Ofertas.',
            child: Column(
              children: [
                TextFormField(
                  controller: _price,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: wizardInputDecoration(
                    context,
                    label: 'Preço atual (ex.: 49,90) *',
                    hint: '0,00',
                    prefixIcon: const Icon(Icons.attach_money_rounded),
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) return 'Informe o preço atual.';
                    if (_parsePrice(text) == null) {
                      return 'Informe um preço válido maior que zero.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _hasPromo,
                  activeTrackColor: AppColors.primaryGreen,
                  title: Text(
                    'Este produto está em promoção?',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: tokens.title,
                    ),
                  ),
                  subtitle: Text(
                    'Exibe preço anterior riscado e selo de % OFF.',
                    style: TextStyle(fontSize: 11.5, color: tokens.muted),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _hasPromo = value;
                      if (!value) _oldPrice.clear();
                    });
                  },
                ),
                if (_hasPromo) ...[
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _oldPrice,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: wizardInputDecoration(
                      context,
                      label: 'Preço anterior (De R\$)',
                      hint: 'Ex.: 79,90',
                      prefixIcon: const Icon(Icons.money_off_csred_outlined),
                    ),
                    validator: (value) {
                      if (!_hasPromo) return null;
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return null;
                      final previousPrice = _parsePrice(text);
                      if (previousPrice == null) {
                        return 'Informe um preço anterior válido.';
                      }
                      final currentPrice = _parsePrice(_price.text);
                      if (currentPrice != null &&
                          previousPrice <= currentPrice) {
                        return 'O preço anterior deve ser maior que o atual.';
                      }
                      return null;
                    },
                  ),
                  if (discount > 0) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: tokens.softGreenBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: tokens.brandGreen.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGreen,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$discount% OFF',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Economia de ${_formatPrice(savings)} · elegível para a aba Ofertas.',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: tokens.title,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          WizardSectionCard(
            title: 'PUBLICAÇÃO E DESTAQUE',
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _published,
                  activeTrackColor: AppColors.primaryGreen,
                  title: Text(
                    'Publicar imediatamente na vitrine',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: tokens.title,
                    ),
                  ),
                  subtitle: Text(
                    _published
                        ? 'Ficará visível para todos os clientes assim que salvar.'
                        : 'Salvo como rascunho oculto até você publicar.',
                    style: TextStyle(fontSize: 11.5, color: tokens.muted),
                  ),
                  onChanged: (value) => setState(() => _published = value),
                ),
                Divider(color: tokens.border),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _featured,
                  activeTrackColor: const Color(0xFFF59E0B),
                  title: Text(
                    'Destacar na vitrine da loja',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: tokens.title,
                    ),
                  ),
                  subtitle: Text(
                    'Exibe o selo ★ Vitrine e prioriza o produto no perfil da loja.',
                    style: TextStyle(fontSize: 11.5, color: tokens.muted),
                  ),
                  onChanged: (value) => setState(() => _featured = value),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2MediaPreview(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final currentPrice = _parsePrice(_price.text);
    final previousPrice = _hasPromo ? _parsePrice(_oldPrice.text) : null;
    final discount = _computedDiscount;
    final previewName = _name.text.trim().isEmpty
        ? 'Nome do produto'
        : _name.text.trim();
    final previewCategory = _category.text.trim().isEmpty
        ? 'Categoria'
        : _category.text.trim();
    final previewImage = _imageUrl.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WizardSectionCard(
          title: 'FOTO PRINCIPAL DO PRODUTO',
          subtitle:
              'Envie uma foto nítida da galeria ou escolha uma imagem já salva.',
          child: StoreWizardImageUploadField(
            ownerUid: widget.ownerUid,
            controller: _imageUrl,
            label: 'Foto do Produto',
            folder: 'etem/produtos/${widget.ownerUid}',
            assetType: 'produto',
          ),
        ),
        const SizedBox(height: 14),
        WizardSectionCard(
          title: 'PRÉ-VISUALIZAÇÃO DO CARD',
          subtitle: 'Confira como o produto aparecerá para os clientes.',
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: tokens.subtleBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: tokens.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 92,
                        height: 92,
                        child: previewImage.isEmpty
                            ? ColoredBox(
                                color: tokens.softGreenBg,
                                child: Icon(
                                  Icons.inventory_2_outlined,
                                  size: 32,
                                  color: tokens.brandGreen,
                                ),
                              )
                            : Image.network(
                                previewImage,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => ColoredBox(
                                  color: tokens.softGreenBg,
                                  child: Icon(
                                    Icons.inventory_2_outlined,
                                    size: 32,
                                    color: tokens.brandGreen,
                                  ),
                                ),
                              ),
                      ),
                    ),
                    if (discount > 0)
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGreen,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '-$discount%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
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
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.softGreenBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              previewCategory,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: tokens.brandGreen,
                              ),
                            ),
                          ),
                          if (_featured)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                '★ Vitrine',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFD97706),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        previewName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: tokens.title,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.profile.name} · ${widget.profile.neighborhood}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: tokens.muted),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (previousPrice != null &&
                              currentPrice != null &&
                              previousPrice > currentPrice)
                            Text(
                              _formatPrice(previousPrice),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: tokens.muted,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          Text(
                            currentPrice != null
                                ? _formatPrice(currentPrice)
                                : 'R\$ 0,00',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: tokens.brandGreen,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _published
                            ? '● Visível na vitrine ao publicar'
                            : '○ Salvo como rascunho oculto',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _published ? tokens.brandGreen : tokens.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
