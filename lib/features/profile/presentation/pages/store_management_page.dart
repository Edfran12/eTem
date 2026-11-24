import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../campaigns/presentation/pages/merchant_seasons_page.dart';
import '../../../chat/presentation/pages/conversations_list_page.dart';
import '../../../media/data/repositories/media_asset_repository.dart';
import '../../../media/domain/entities/media_asset.dart';
import '../../../media/presentation/widgets/media_gallery_dialog.dart';
import '../../../product_search/data/datasources/cloudinary_image_uploader.dart';
import '../../../product_search/data/services/cep_location_service.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../data/repositories/store_repository.dart';
import '../../domain/entities/store_account_profile.dart';

class StoreManagementPage extends StatefulWidget {
  const StoreManagementPage({
    required this.ownerUid,
    required this.accountName,
    super.key,
    this.repository,
  });

  final String ownerUid;
  final String accountName;
  final StoreManagementRepository? repository;

  @override
  State<StoreManagementPage> createState() => _StoreManagementPageState();
}

class _StoreManagementPageState extends State<StoreManagementPage> {
  final _profileFormKey = GlobalKey<FormState>();
  final _productFormKey = GlobalKey<FormState>();
  late final StoreManagementRepository _repository;
  late Stream<List<Product>> _productsStream;
  late Future<StoreAccountProfile?> _profileFuture;
  int _nextProductSortOrder = 0;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? StoreRepository();
    _productsStream = _repository.watchProductsForOwner(widget.ownerUid);
    _profileFuture = _repository.getProfile(widget.ownerUid);
  }

  StoreAccountProfile _defaultProfile() => StoreAccountProfile(
    name: widget.accountName.trim().isEmpty
        ? 'Minha loja'
        : widget.accountName.trim(),
  );

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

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

  Future<void> _editProfile(StoreAccountProfile profile) async {
    final name = TextEditingController(text: profile.name);
    final description = TextEditingController(text: profile.description);
    final storeStory = TextEditingController(text: profile.storeStory);
    final phone = TextEditingController(text: profile.phone);
    final postalCode = TextEditingController(text: profile.postalCode);
    final address = TextEditingController(text: profile.address);
    final neighborhood = TextEditingController(text: profile.neighborhood);
    final city = TextEditingController(text: profile.city);
    double? resolvedLat = profile.latitude;
    double? resolvedLng = profile.longitude;
    var lookingUpCep = false;
    String? cepFeedback;
    final logoUrl = TextEditingController(text: profile.logoUrl);
    final coverPhotoUrl = TextEditingController(text: profile.coverPhotoUrl);
    var selectedImageKind = profile.imageKind.isEmpty
        ? 'auto'
        : profile.imageKind;
    final primaryColor = TextEditingController(
      text: _formatColorHex(profile.primaryColorValue),
    );
    final secondaryColor = TextEditingController(
      text: _formatColorHex(profile.secondaryColorValue),
    );
    final bannerTitle = TextEditingController(text: profile.bannerTitle);
    final bannerDescription = TextEditingController(
      text: profile.bannerDescription,
    );
    final directorName1 = TextEditingController(text: profile.directorName1);
    final directorRole1 = TextEditingController(text: profile.directorRole1);
    final directorPhotoUrl1 = TextEditingController(
      text: profile.directorPhotoUrl1,
    );
    final directorName2 = TextEditingController(text: profile.directorName2);
    final directorRole2 = TextEditingController(text: profile.directorRole2);
    final directorPhotoUrl2 = TextEditingController(
      text: profile.directorPhotoUrl2,
    );
    final promoCardTitle1 = TextEditingController(
      text: profile.promoCardTitle1.isEmpty
          ? 'ÁUDIO & FONES'
          : profile.promoCardTitle1,
    );
    final promoCardDescription1 = TextEditingController(
      text: profile.promoCardDescription1.isEmpty
          ? 'Ofertas com até 35% de desconto para retirar hoje.'
          : profile.promoCardDescription1,
    );
    final promoCardBadge1 = TextEditingController(
      text: profile.promoCardBadge1.isEmpty
          ? 'Oferta Local'
          : profile.promoCardBadge1,
    );
    final promoCardPhotoUrl1 = TextEditingController(
      text: profile.promoCardPhotoUrl1,
    );
    final promoCardTitle2 = TextEditingController(
      text: profile.promoCardTitle2.isEmpty
          ? 'ACESSÓRIOS'
          : profile.promoCardTitle2,
    );
    final promoCardDescription2 = TextEditingController(
      text: profile.promoCardDescription2.isEmpty
          ? 'Cabos, powerbanks e carregadores pelo menor preço do bairro.'
          : profile.promoCardDescription2,
    );
    final promoCardBadge2 = TextEditingController(
      text: profile.promoCardBadge2.isEmpty
          ? 'Menor Preço'
          : profile.promoCardBadge2,
    );
    final promoCardPhotoUrl2 = TextEditingController(
      text: profile.promoCardPhotoUrl2,
    );

    final updatedProfile = await showDialog<StoreAccountProfile>(
      context: context,
      builder: (dialogContext) => _DialogControllerOwner(
        controllers: [
          name,
          description,
          storeStory,
          phone,
          postalCode,
          address,
          neighborhood,
          city,
          logoUrl,
          coverPhotoUrl,
          primaryColor,
          secondaryColor,
          bannerTitle,
          bannerDescription,
          directorName1,
          directorRole1,
          directorPhotoUrl1,
          directorName2,
          directorRole2,
          directorPhotoUrl2,
          promoCardTitle1,
          promoCardDescription1,
          promoCardBadge1,
          promoCardPhotoUrl1,
          promoCardTitle2,
          promoCardDescription2,
          promoCardBadge2,
          promoCardPhotoUrl2,
        ],
        child: AlertDialog(
          title: const Text('Personalizar Loja e Perfil'),
          content: Form(
            key: _profileFormKey,
            child: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _dialogSectionHeader('IDENTIDADE & CONTATO'),
                    _textField(name, 'Nome da loja', required: true),
                    _textField(description, 'Descrição curta', maxLines: 2),
                    _textField(phone, 'Telefone / WhatsApp'),
                    StatefulBuilder(
                      builder: (context, setCepState) {
                        Future<void> runCepSearch() async {
                          final digits = CepLocationService.normalizeCep(
                            postalCode.text,
                          );
                          if (digits.length != 8) {
                            setCepState(
                              () => cepFeedback =
                                  'Informe os 8 dígitos do CEP da loja.',
                            );
                            return;
                          }
                          setCepState(() {
                            lookingUpCep = true;
                            cepFeedback = null;
                          });
                          final result = await CepLocationService.lookupCep(
                            digits,
                          );
                          if (!context.mounted) return;
                          setCepState(() {
                            lookingUpCep = false;
                            if (result == null) {
                              cepFeedback =
                                  'CEP não encontrado. Preencha o endereço manualmente.';
                            } else {
                              postalCode.text = result.cep;
                              if (result.street.isNotEmpty) {
                                address.text = result.street;
                              }
                              if (result.neighborhood.isNotEmpty) {
                                neighborhood.text = result.neighborhood;
                              }
                              if (result.city.isNotEmpty) {
                                city.text = result.city;
                              }
                              resolvedLat = result.coordinates.latitude;
                              resolvedLng = result.coordinates.longitude;
                              cepFeedback =
                                  'Localização encontrada: ${result.neighborhood.isNotEmpty ? '${result.neighborhood}, ' : ''}${result.city} (${result.state})';
                            }
                          });
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: postalCode,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      labelText: 'CEP da loja',
                                      hintText: 'Ex: 44001-000',
                                      isDense: true,
                                      suffixIcon: lookingUpCep
                                          ? const Padding(
                                              padding: EdgeInsets.all(10),
                                              child: SizedBox(
                                                width: 16,
                                                height: 16,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                    ),
                                              ),
                                            )
                                          : null,
                                    ),
                                    onChanged: (value) {
                                      resolvedLat = null;
                                      resolvedLng = null;
                                      if (CepLocationService.normalizeCep(
                                            value,
                                          ).length ==
                                          8) {
                                        runCepSearch();
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  onPressed: lookingUpCep ? null : runCepSearch,
                                  child: const Text('Buscar CEP'),
                                ),
                              ],
                            ),
                            if (cepFeedback != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                cepFeedback!,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: resolvedLat != null
                                      ? AppColors.primaryGreen
                                      : const Color(0xFFB45309),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                          ],
                        );
                      },
                    ),
                    _textField(address, 'Endereço comercial'),
                    _textField(neighborhood, 'Bairro', required: true),
                    _textField(city, 'Cidade', required: true),
                    _imageUploadField(
                      context: dialogContext,
                      controller: logoUrl,
                      label: 'Logotipo da Loja (Marca)',
                      folder: 'etem/perfis/${widget.ownerUid}',
                      assetType: 'perfil',
                    ),
                    _imageUploadField(
                      context: dialogContext,
                      controller: coverPhotoUrl,
                      label: 'Foto da Fachada / Estabelecimento (Opcional)',
                      folder: 'etem/fachadas/${widget.ownerUid}',
                      assetType: 'banner',
                    ),
                    StatefulBuilder(
                      builder: (context, setKindState) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: const {'auto', 'logo', 'photo'}
                                  .contains(selectedImageKind)
                              ? selectedImageKind
                              : 'auto',
                          decoration: const InputDecoration(
                            labelText: 'Exibição da imagem nos cards',
                            isDense: true,
                            helperText:
                                'Logos ficam centralizadas sem cortes; fotos preenchem o espaço.',
                            helperMaxLines: 2,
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
                              setKindState(() => selectedImageKind = value);
                            }
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),
                    _dialogSectionHeader('CORES DA LOJA (ESCOLHA VISUAL)'),
                    _colorSelector(
                      primaryColor,
                      'Cor Principal da Vitrine',
                      profile.primaryColorValue,
                    ),
                    const SizedBox(height: 10),
                    _colorSelector(
                      secondaryColor,
                      'Cor Secundária da Vitrine',
                      profile.secondaryColorValue,
                    ),

                    const SizedBox(height: 14),
                    _dialogSectionHeader('BANNER DE DESTAQUE NA VITRINE'),
                    _textField(bannerTitle, 'Título do destaque na vitrine'),
                    _textField(
                      bannerDescription,
                      'Mensagem do destaque',
                      maxLines: 2,
                    ),

                    const SizedBox(height: 14),
                    _dialogSectionHeader('SOBRE A LOJA (HISTÓRIA INSTITUCIONAL)'),
                    _textField(
                      storeStory,
                      'História e diferenciais da loja',
                      maxLines: 4,
                    ),

                    const SizedBox(height: 14),
                    _dialogSectionHeader('RESPONSÁVEIS & DIRETORES'),
                    const Text(
                      'Apresente quem faz a loja acontecer (até 2 pessoas):',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Responsável 1',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.darkTeal,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _textField(directorName1, 'Nome completo'),
                          _textField(
                            directorRole1,
                            'Cargo (ex.: Fundadora, Diretor Comercial)',
                          ),
                          _imageUploadField(
                            context: dialogContext,
                            controller: directorPhotoUrl1,
                            label: 'Foto do Responsável 1',
                            folder: 'etem/diretores/${widget.ownerUid}',
                            assetType: 'perfil',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Responsável 2 (Opcional)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.darkTeal,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _textField(directorName2, 'Nome completo'),
                          _textField(
                            directorRole2,
                            'Cargo (ex.: Gerente de Atendimento)',
                          ),
                          _imageUploadField(
                            context: dialogContext,
                            controller: directorPhotoUrl2,
                            label: 'Foto do Responsável 2',
                            folder: 'etem/diretores/${widget.ownerUid}',
                            assetType: 'perfil',
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),
                    _dialogSectionHeader('CARDS DE DESTAQUE NA ABA PRODUTOS'),
                    const Text(
                      'Personalize os cartões promocionais com foto e texto que aparecem no topo da aba Produtos:',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Card de Destaque 1',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.darkTeal,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _textField(promoCardTitle1, 'Título do Destaque 1'),
                          _textField(
                            promoCardDescription1,
                            'Descrição / Subtítulo',
                            maxLines: 2,
                          ),
                          _textField(promoCardBadge1, 'Etiqueta (ex: Oferta Local)'),
                          _imageUploadField(
                            context: dialogContext,
                            controller: promoCardPhotoUrl1,
                            label: 'Foto do Card 1 (Cloudinary)',
                            folder: 'etem/destaques/${widget.ownerUid}',
                            assetType: 'perfil',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Card de Destaque 2',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.darkTeal,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _textField(promoCardTitle2, 'Título do Destaque 2'),
                          _textField(
                            promoCardDescription2,
                            'Descrição / Subtítulo',
                            maxLines: 2,
                          ),
                          _textField(promoCardBadge2, 'Etiqueta (ex: Menor Preço)'),
                          _imageUploadField(
                            context: dialogContext,
                            controller: promoCardPhotoUrl2,
                            label: 'Foto do Card 2 (Cloudinary)',
                            folder: 'etem/destaques/${widget.ownerUid}',
                            assetType: 'perfil',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (!_profileFormKey.currentState!.validate()) return;
                Navigator.pop(
                  dialogContext,
                  profile.copyWith(
                    name: name.text.trim(),
                    description: description.text.trim(),
                    storeStory: storeStory.text.trim(),
                    phone: phone.text.trim(),
                    address: address.text.trim(),
                    postalCode: CepLocationService.formatCep(postalCode.text),
                    latitude: resolvedLat,
                    longitude: resolvedLng,
                    neighborhood: neighborhood.text.trim(),
                    city: city.text.trim(),
                    logoUrl: logoUrl.text.trim(),
                    coverPhotoUrl: coverPhotoUrl.text.trim(),
                    imageKind: selectedImageKind,
                    bannerTitle: bannerTitle.text.trim(),
                    bannerDescription: bannerDescription.text.trim(),
                    primaryColorValue: _parseColorHex(primaryColor.text)!,
                    secondaryColorValue: _parseColorHex(secondaryColor.text)!,
                    directorName1: directorName1.text.trim(),
                    directorRole1: directorRole1.text.trim(),
                    directorPhotoUrl1: directorPhotoUrl1.text.trim(),
                    directorName2: directorName2.text.trim(),
                    directorRole2: directorRole2.text.trim(),
                    directorPhotoUrl2: directorPhotoUrl2.text.trim(),
                    promoCardTitle1: promoCardTitle1.text.trim(),
                    promoCardDescription1: promoCardDescription1.text.trim(),
                    promoCardBadge1: promoCardBadge1.text.trim(),
                    promoCardPhotoUrl1: promoCardPhotoUrl1.text.trim(),
                    promoCardTitle2: promoCardTitle2.text.trim(),
                    promoCardDescription2: promoCardDescription2.text.trim(),
                    promoCardBadge2: promoCardBadge2.text.trim(),
                    promoCardPhotoUrl2: promoCardPhotoUrl2.text.trim(),
                  ),
                );
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );

    if (updatedProfile == null) return;
    var profileToSave = updatedProfile;
    if (profileToSave.latitude == null || profileToSave.longitude == null) {
      final syncCoords = CepLocationService.resolveCoordinatesSync(
        postalCode: profileToSave.postalCode,
        neighborhood: profileToSave.neighborhood,
        city: profileToSave.city,
        address: profileToSave.address,
      );
      if (syncCoords != null) {
        profileToSave = profileToSave.copyWith(
          latitude: syncCoords.latitude,
          longitude: syncCoords.longitude,
        );
      } else if (profileToSave.postalCode.trim().isNotEmpty) {
        final cepResult = await CepLocationService.lookupCep(
          profileToSave.postalCode,
        );
        if (cepResult != null) {
          profileToSave = profileToSave.copyWith(
            postalCode: cepResult.cep,
            latitude: cepResult.coordinates.latitude,
            longitude: cepResult.coordinates.longitude,
          );
        }
      } else if (profileToSave.city.trim().isNotEmpty) {
        final geocoded = await CepLocationService.geocodeAddress(
          street: profileToSave.address,
          neighborhood: profileToSave.neighborhood,
          city: profileToSave.city,
        );
        if (geocoded != null) {
          profileToSave = profileToSave.copyWith(
            latitude: geocoded.latitude,
            longitude: geocoded.longitude,
          );
        }
      }
    }
    try {
      await _repository.saveProfile(
        ownerUid: widget.ownerUid,
        profile: profileToSave,
      );
      if (!mounted) return;
      setState(() => _profileFuture = Future.value(profileToSave));
      _showMessage('Perfil da loja atualizado.');
    } on Object catch (error) {
      if (mounted) _showMessage('Não foi possível salvar o perfil: $error');
    }
  }

  Future<void> _editProduct(
    StoreAccountProfile profile, {
    Product? product,
    int sortOrder = 0,
  }) async {
    if (profile.name.trim().isEmpty ||
        profile.neighborhood.trim().isEmpty ||
        profile.city.trim().isEmpty) {
      _showMessage(
        'Complete nome, bairro e cidade no perfil da loja primeiro.',
      );
      await _editProfile(profile);
      return;
    }

    final name = TextEditingController(text: product?.name ?? '');
    final category = TextEditingController(text: product?.category ?? '');
    final description = TextEditingController(text: product?.description ?? '');
    final price = TextEditingController(text: product?.price ?? '');
    final oldPrice = TextEditingController(text: product?.oldPrice ?? '');
    final imageUrl = TextEditingController(text: product?.imageUrl ?? '');

    final updatedProduct = await showDialog<Product>(
      context: context,
      builder: (dialogContext) => _DialogControllerOwner(
        controllers: [name, category, description, price, oldPrice, imageUrl],
        child: AlertDialog(
          title: Text(product == null ? 'Publicar produto' : 'Editar produto'),
          content: Form(
            key: _productFormKey,
            child: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                  _textField(name, 'Nome do produto', required: true),
                  _textField(category, 'Categoria', required: true),
                  _textField(description, 'Descrição', maxLines: 3),
                  _textField(
                    price,
                    'Preço atual (ex.: 49,90)',
                    required: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    isPrice: true,
                  ),
                  _textField(
                    oldPrice,
                    'Preço anterior (opcional)',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    isPrice: true,
                    additionalValidator: (value) {
                      if (value == null || value.trim().isEmpty) return null;
                      final previousPrice = _parsePrice(value);
                      final currentPrice = _parsePrice(price.text);
                      if (previousPrice != null &&
                          currentPrice != null &&
                          previousPrice <= currentPrice) {
                        return 'O preço anterior deve ser maior que o atual.';
                      }
                      return null;
                    },
                  ),
                  _imageUploadField(
                    context: dialogContext,
                    controller: imageUrl,
                    label: 'Foto do Produto',
                    folder: 'etem/produtos/${widget.ownerUid}',
                    assetType: 'produto',
                  ),
                ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (!_productFormKey.currentState!.validate()) return;
                final currentPrice = _parsePrice(price.text)!;
                final previousPrice = _parsePrice(oldPrice.text);
                final discount =
                    previousPrice != null && previousPrice > currentPrice
                    ? ((previousPrice - currentPrice) / previousPrice * 100)
                          .round()
                    : 0;
                Navigator.pop(
                  dialogContext,
                  Product(
                    id: product?.id ?? '',
                    ownerUid: widget.ownerUid,
                    name: name.text.trim(),
                    store: profile.name,
                    category: category.text.trim(),
                    neighborhood: profile.neighborhood,
                    distanceInKm: 0,
                    hasDistance: false,
                    oldPrice: previousPrice == null
                        ? ''
                        : _formatPrice(previousPrice),
                    price: _formatPrice(currentPrice),
                    discount: discount,
                    city: profile.city,
                    description: description.text.trim(),
                    imageUrl: imageUrl.text.trim(),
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
                    published: product?.published ?? true,
                    sortOrder: product?.sortOrder ?? sortOrder,
                  ),
                );
              },
              child: Text(
                product == null ? 'Publicar produto' : 'Salvar alterações',
              ),
            ),
          ],
        ),
      ),
    );

    if (updatedProduct == null) return;
    try {
      final existingProductId = product?.id;
      await _repository.saveProduct(
        updatedProduct,
        productId: existingProductId == null || existingProductId.isEmpty
            ? null
            : existingProductId,
      );
      if (mounted) {
        _showMessage(
          product == null
              ? 'Produto publicado na loja.'
              : 'Alterações do produto salvas.',
        );
      }
    } on Object catch (error) {
      if (mounted) _showMessage('Não foi possível salvar o produto: $error');
    }
  }

  Future<void> _deleteProduct(Product product) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir produto?'),
        content: Text('“${product.name}” deixará de aparecer na loja.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (shouldDelete != true) return;

    try {
      await _repository.deleteProduct(product.id);
      if (mounted) _showMessage('Produto excluído.');
    } on Object catch (error) {
      if (mounted) _showMessage('Não foi possível excluir o produto: $error');
    }
  }

  Future<void> _toggleProductFeatured(
    StoreAccountProfile profile,
    String productId,
  ) async {
    final currentList = [...profile.featuredProductIds];
    final isFeatured = currentList.contains(productId);
    if (isFeatured) {
      currentList.remove(productId);
    } else {
      currentList.add(productId);
    }
    final updated = profile.copyWith(featuredProductIds: currentList);
    try {
      await _repository.saveProfile(
        ownerUid: widget.ownerUid,
        profile: updated,
      );
      if (mounted) {
        setState(() => _profileFuture = Future.value(updated));
        _showMessage(
          isFeatured
              ? 'Produto removido dos destaques da vitrine.'
              : 'Produto colocado em destaque na vitrine!',
        );
      }
    } on Object catch (error) {
      if (mounted) {
        _showMessage('Não foi possível atualizar o destaque: $error');
      }
    }
  }

  Future<void> _toggleProductVisibility(Product product) async {
    final published = !product.published;
    try {
      await _repository.setProductPublished(product.id, published);
      if (mounted) {
        _showMessage(
          published ? 'Produto publicado na vitrine.' : 'Produto ocultado.',
        );
      }
    } on Object catch (error) {
      if (mounted) _showMessage('Não foi possível atualizar o produto: $error');
    }
  }

  Future<void> _saveProductOrder(
    List<Product> products,
    int oldIndex,
    int newIndex,
  ) async {
    if (oldIndex == newIndex) return;

    final reordered = [...products];
    final product = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, product);
    try {
      await _repository.saveProductOrder(reordered);
      if (mounted) _showMessage('Ordem dos produtos atualizada.');
    } on Object catch (error) {
      if (mounted) {
        _showMessage('Não foi possível organizar os produtos: $error');
      }
    }
  }

  Future<void> _organizeCategories(
    StoreAccountProfile profile,
    List<Product> products,
  ) async {
    final categories = products.map((product) => product.category).toSet();
    final orderedCategories = profile.categoryOrder
        .where(categories.remove)
        .toList();
    final remainingCategories = categories.toList()..sort();
    final initialOrder = [...orderedCategories, ...remainingCategories];
    final updatedOrder = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Organizar categorias'),
          content: SizedBox(
            width: 360,
            height: initialOrder.length * 56.0 < 340
                ? initialOrder.length * 56.0
                : 340,
            child: ReorderableListView(
              children: [
                for (final category in initialOrder)
                  ListTile(
                    key: ValueKey(category),
                    title: Text(category),
                    trailing: const Icon(Icons.drag_handle_rounded),
                  ),
              ],
              onReorderItem: (oldIndex, newIndex) {
                setDialogState(() {
                  final category = initialOrder.removeAt(oldIndex);
                  initialOrder.insert(newIndex, category);
                });
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, List<String>.from(initialOrder)),
              child: const Text('Salvar ordem'),
            ),
          ],
        ),
      ),
    );
    if (updatedOrder == null) return;

    final updatedProfile = profile.copyWith(categoryOrder: updatedOrder);
    try {
      await _repository.saveProfile(
        ownerUid: widget.ownerUid,
        profile: updatedProfile,
      );
      if (!mounted) return;
      setState(() => _profileFuture = Future.value(updatedProfile));
      _showMessage('Ordem das categorias atualizada.');
    } on Object catch (error) {
      if (mounted) {
        _showMessage('Não foi possível organizar categorias: $error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F8),
      appBar: AppBar(
        title: const Text('Personalizar minha loja'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: 'Participar de Temporadas',
            icon: const Icon(
              Icons.calendar_month_outlined,
              color: AppColors.primaryGreen,
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => MerchantSeasonsPage(
                    ownerUid: widget.ownerUid,
                    storeName: widget.accountName,
                    storeRepository: _repository,
                  ),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Mensagens dos Clientes',
            icon: const Icon(
              Icons.chat_bubble_outline_rounded,
              color: AppColors.darkTeal,
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ConversationsListPage(
                    currentUid: widget.ownerUid,
                    currentUserName: widget.accountName,
                    currentUserRole: 'advertiser',
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<StoreAccountProfile?>(
        future: _profileFuture,
        builder: (context, profileSnapshot) {
          if (profileSnapshot.hasError) {
            return _LoadError(
              message: profileSnapshot.error.toString(),
              onRetry: () => setState(
                () => _profileFuture = _repository.getProfile(widget.ownerUid),
              ),
            );
          }
          if (profileSnapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          final profile = profileSnapshot.data ?? _defaultProfile();
          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              _StoreProfileCard(
                profile: profile,
                onEdit: () => _editProfile(profile),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Produtos da loja',
                      style: TextStyle(
                        color: AppColors.darkPetrol,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () =>
                        _editProduct(profile, sortOrder: _nextProductSortOrder),
                    icon: const Icon(Icons.publish_rounded),
                    label: const Text('Publicar produto'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              StreamBuilder<List<Product>>(
                stream: _productsStream,
                builder: (context, productsSnapshot) {
                  if (productsSnapshot.hasError) {
                    return _LoadError(
                      message: productsSnapshot.error.toString(),
                      onRetry: () => setState(() {
                        _productsStream = _repository.watchProductsForOwner(
                          widget.ownerUid,
                        );
                      }),
                    );
                  }
                  if (!productsSnapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(28),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final products = productsSnapshot.data!;
                  _nextProductSortOrder = products.length;
                  if (products.isEmpty) {
                    return const _EmptyProducts();
                  }
                  return Column(
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () =>
                              _organizeCategories(profile, products),
                          icon: const Icon(Icons.category_outlined, size: 18),
                          label: const Text('Organizar categorias'),
                        ),
                      ),
                      ReorderableListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        buildDefaultDragHandles: false,
                        itemCount: products.length,
                        onReorderItem: (oldIndex, newIndex) =>
                            _saveProductOrder(products, oldIndex, newIndex),
                        itemBuilder: (context, index) {
                          final item = products[index];
                          return _ProductManagementTile(
                            key: ValueKey(item.id),
                            index: index,
                            product: item,
                            isFeatured: profile.featuredProductIds.contains(
                              item.id,
                            ),
                            onToggleFeatured: () =>
                                _toggleProductFeatured(profile, item.id),
                            onEdit: () => _editProduct(profile, product: item),
                            onDelete: () => _deleteProduct(item),
                            onToggleVisibility: () =>
                                _toggleProductVisibility(item),
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  Future<void> _uploadImageToCloudinary({
    required BuildContext context,
    required TextEditingController controller,
    required String folder,
    required String assetType,
    required void Function(bool) setLoading,
    ImageSource source = ImageSource.gallery,
  }) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (pickedFile == null) return;

      setLoading(true);
      final bytes = await pickedFile.readAsBytes();

      final result = await CloudinaryImageUploader.upload(
        bytes: bytes,
        fileName: pickedFile.name,
        folder: folder,
        tags: [assetType, 'userId_${widget.ownerUid}'],
      );

      controller.text = result.secureUrl;

      try {
        await MediaAssetRepository.saveAsset(
          MediaAsset(
            id: '',
            imageUrl: result.secureUrl,
            publicId: result.publicId,
            userId: widget.ownerUid,
            type: assetType,
            createdAt: DateTime.now(),
            fileName: pickedFile.name,
          ),
        );
      } catch (_) {
        // Ignora erro caso Firebase Firestore não esteja ativo no ambiente local
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto enviada com sucesso para o Cloudinary!'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro no upload para Cloudinary: $error'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      setLoading(false);
    }
  }

  Widget _imageUploadField({
    required BuildContext context,
    required TextEditingController controller,
    required String label,
    required String folder,
    required String assetType,
  }) {
    return StatefulBuilder(
      builder: (context, setFieldState) {
        bool isUploading = false;

        return AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final hasImage = controller.text.trim().isNotEmpty;

            void pickFromSource(ImageSource source) {
              _uploadImageToCloudinary(
                context: context,
                controller: controller,
                folder: folder,
                assetType: assetType,
                source: source,
                setLoading: (loading) {
                  setFieldState(() => isUploading = loading);
                },
              );
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: hasImage
                            ? AppColors.primaryGreen
                            : const Color(0xFFE2E8F0),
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
                                  height: 130,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    height: 80,
                                    color: const Color(0xFFE2E8F0),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.broken_image_rounded,
                                      color: Color(0xFF94A3B8),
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
                                      color: Colors.black.withValues(
                                        alpha: 0.65,
                                      ),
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
                                      controller.clear();
                                      setFieldState(() {});
                                    },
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
                        if (isUploading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'Enviando para o Cloudinary...',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryGreen,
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
                                  onPressed: () => pickFromSource(
                                    ImageSource.gallery,
                                  ),
                                  icon: const Icon(
                                    Icons.photo_library_outlined,
                                    size: 17,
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
                                  onPressed: () => pickFromSource(
                                    ImageSource.camera,
                                  ),
                                  icon: const Icon(
                                    Icons.photo_camera_outlined,
                                    size: 17,
                                  ),
                                  label: const Text(
                                    'Câmera',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton.outlined(
                                tooltip: 'Minhas fotos salvas no Cloudinary',
                                icon: const Icon(
                                  Icons.cloud_queue_rounded,
                                  size: 20,
                                ),
                                onPressed: () async {
                                  final selected =
                                      await MediaGalleryDialog.show(
                                    context,
                                    userId: widget.ownerUid,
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
              ),
            );
          },
        );
      },
    );
  }

  Widget _textField(
    TextEditingController controller,
    String label, {
    bool required = false,
    bool isUrl = false,
    bool isPrice = false,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? additionalValidator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        validator: (value) {
          final text = value?.trim() ?? '';
          if (required && text.isEmpty) return 'Campo obrigatório.';
          if (isUrl && text.isNotEmpty) {
            final uri = Uri.tryParse(text);
            if (uri == null ||
                !uri.hasScheme ||
                !{'http', 'https'}.contains(uri.scheme)) {
              return 'Informe uma URL http ou https válida.';
            }
          }
          if (isPrice && text.isNotEmpty && _parsePrice(text) == null) {
            return 'Informe um preço válido.';
          }
          if (additionalValidator != null) return additionalValidator(value);
          return null;
        },
      ),
    );
  }

  Widget _dialogSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.darkTeal,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _colorSelector(
    TextEditingController controller,
    String label,
    int fallbackColor,
  ) {
    return StatefulBuilder(
      builder: (context, setPickerState) {
        final currentColorValue =
            _parseColorHex(controller.text) ?? fallbackColor;
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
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
                      label,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  Text(
                    _formatColorHex(currentColorValue),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _presetColors.map((colorValue) {
                  final isSelected = currentColorValue == colorValue;
                  return InkWell(
                    onTap: () {
                      controller.text = _formatColorHex(colorValue);
                      setPickerState(() {});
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
                                  color: Color(
                                    colorValue,
                                  ).withValues(alpha: 0.6),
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
      },
    );
  }

  int? _parseColorHex(String value) {
    final normalized = value.trim().replaceFirst('#', '');
    if (!RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(normalized)) return null;
    return int.tryParse('FF$normalized', radix: 16);
  }

  String _formatColorHex(int value) =>
      '#${(value & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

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
}

class _StoreProfileCard extends StatelessWidget {
  const _StoreProfileCard({required this.profile, required this.onEdit});

  final StoreAccountProfile profile;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5ECE9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _StoreLogo(url: profile.logoUrl, size: 54),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name,
                      style: const TextStyle(
                        color: AppColors.darkPetrol,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      [
                        profile.neighborhood,
                        profile.city,
                      ].where((part) => part.isNotEmpty).join(' · '),
                      style: const TextStyle(
                        color: Color(0xFF788685),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onEdit,
                tooltip: 'Editar perfil da loja',
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
          if (profile.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              profile.description,
              style: const TextStyle(color: AppColors.darkPetrol, height: 1.4),
            ),
          ],
          if (profile.phone.isNotEmpty || profile.address.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              [
                profile.phone,
                profile.address,
              ].where((part) => part.isNotEmpty).join(' · '),
              style: const TextStyle(color: Color(0xFF788685), fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProductManagementTile extends StatelessWidget {
  const _ProductManagementTile({
    super.key,
    required this.index,
    required this.product,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleVisibility,
    this.isFeatured = false,
    this.onToggleFeatured,
  });

  final int index;
  final Product product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleVisibility;
  final bool isFeatured;
  final VoidCallback? onToggleFeatured;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isFeatured
              ? const Color(0xFFFBBF24)
              : const Color(0xFFE5ECE9),
          width: isFeatured ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: index,
            child: const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Icon(Icons.drag_handle_rounded, color: Color(0xFF788685)),
            ),
          ),
          _ProductImage(url: product.imageUrl, size: 58),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.darkPetrol,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (isFeatured)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        margin: const EdgeInsets.only(left: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6),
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
                Text(
                  '${product.category} · ${product.price}',
                  style: const TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  product.published
                      ? 'Visível na vitrine'
                      : 'Oculto da vitrine',
                  style: TextStyle(
                    color: product.published
                        ? AppColors.primaryGreen
                        : const Color(0xFF788685),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          if (onToggleFeatured != null)
            IconButton(
              onPressed: onToggleFeatured,
              tooltip: isFeatured
                  ? 'Remover destaque da vitrine'
                  : 'Destacar na vitrine',
              color: isFeatured
                  ? const Color(0xFFF59E0B)
                  : const Color(0xFFCBD5E1),
              icon: Icon(
                isFeatured ? Icons.star_rounded : Icons.star_outline_rounded,
              ),
            ),
          IconButton(
            onPressed: onToggleVisibility,
            tooltip: product.published ? 'Ocultar produto' : 'Publicar produto',
            color: product.published
                ? AppColors.primaryGreen
                : const Color(0xFF788685),
            icon: Icon(
              product.published
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Ações do produto',
            onSelected: (action) {
              if (action == 'edit') {
                onEdit();
              }
              if (action == 'delete') {
                onDelete();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'edit',
                child: ListTile(
                  leading: Icon(Icons.edit_outlined),
                  title: Text('Editar'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(Icons.delete_outline_rounded),
                  title: Text('Excluir'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StoreLogo extends StatelessWidget {
  const _StoreLogo({required this.url, required this.size});

  final String url;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: Container(
      width: size,
      height: size,
      color: const Color(0xFFF8FAFC),
      child: url.isEmpty
          ? const ColoredBox(
              color: Color(0xFFD6F5E8),
              child: Icon(
                Icons.storefront_rounded,
                color: AppColors.primaryGreen,
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(6),
              child: Image.network(
                url,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: Color(0xFFD6F5E8),
                  child: Icon(
                    Icons.storefront_rounded,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ),
            ),
    ),
  );
}

class _ProductImage extends StatelessWidget {
  const _ProductImage({required this.url, required this.size});

  final String url;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: SizedBox(
      width: size,
      height: size,
      child: url.isEmpty
          ? const ColoredBox(
              color: Color(0xFFEAF7F1),
              child: Icon(
                Icons.inventory_2_outlined,
                color: AppColors.primaryGreen,
              ),
            )
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: Color(0xFFEAF7F1),
                child: Icon(
                  Icons.inventory_2_outlined,
                  color: AppColors.primaryGreen,
                ),
              ),
            ),
    ),
  );
}

class _EmptyProducts extends StatelessWidget {
  const _EmptyProducts();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE5ECE9)),
    ),
    child: const Column(
      children: [
        Icon(
          Icons.inventory_2_outlined,
          color: AppColors.primaryGreen,
          size: 34,
        ),
        SizedBox(height: 8),
        Text(
          'Você ainda não cadastrou produtos.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.darkPetrol),
        ),
      ],
    ),
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 36),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onRetry,
            child: const Text('Tentar novamente'),
          ),
        ],
      ),
    ),
  );
}

class _DialogControllerOwner extends StatefulWidget {
  const _DialogControllerOwner({
    required this.controllers,
    required this.child,
  });

  final List<TextEditingController> controllers;
  final Widget child;

  @override
  State<_DialogControllerOwner> createState() => _DialogControllerOwnerState();
}

class _DialogControllerOwnerState extends State<_DialogControllerOwner> {
  @override
  void dispose() {
    for (final controller in widget.controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
