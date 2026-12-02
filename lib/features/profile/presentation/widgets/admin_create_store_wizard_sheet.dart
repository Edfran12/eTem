import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/step_wizard_sheet.dart';
import '../../../authentication/data/auth_gateway.dart';
import '../../../product_search/data/services/cep_location_service.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../data/repositories/admin_store_provisioning_service.dart';
import '../../domain/entities/store_account_profile.dart';

/// Resultado da criação assistida de loja pelo Administrador.
class AdminCreatedStoreResult {
  const AdminCreatedStoreResult({
    required this.account,
    required this.profile,
    required this.publishedCount,
  });

  final ManagedAccount account;
  final StoreAccountProfile profile;
  final int publishedCount;
}

/// Wizard em 3 etapas para o Administrador criar uma nova loja já com:
/// 1) E-mail e senha de acesso do lojista
/// 2) Perfil + CEP/localização em Feira de Santana
/// 3) Catálogo inicial de produtos publicado automaticamente
class AdminCreateStoreWizardSheet extends StatefulWidget {
  const AdminCreateStoreWizardSheet({
    required this.provisioningGateway,
    super.key,
  });

  final AdminStoreProvisioningGateway provisioningGateway;

  static Future<AdminCreatedStoreResult?> show(
    BuildContext context, {
    required AdminStoreProvisioningGateway provisioningGateway,
  }) {
    return showModalBottomSheet<AdminCreatedStoreResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => AdminCreateStoreWizardSheet(
        provisioningGateway: provisioningGateway,
      ),
    );
  }

  @override
  State<AdminCreateStoreWizardSheet> createState() =>
      _AdminCreateStoreWizardSheetState();
}

class _AdminCreateStoreWizardSheetState
    extends State<AdminCreateStoreWizardSheet> {
  final _accountNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _storeNameCtrl = TextEditingController();
  final _postalCodeCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _neighborhoodCtrl = TextEditingController();
  final _cityCtrl = TextEditingController(text: 'Feira de Santana');
  final _phoneCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final _logoUrlCtrl = TextEditingController();
  final _coverUrlCtrl = TextEditingController();
  final _customCategoryCtrl = TextEditingController();

  int _step = 0;
  bool _obscurePassword = true;
  bool _isLookingUpCep = false;
  bool _isSaving = false;
  bool _generateCatalog = true;
  String _selectedSegmentId = AdminCatalogTemplates.segments.first.id;
  double? _latitude;
  double? _longitude;

  @override
  void dispose() {
    _accountNameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _storeNameCtrl.dispose();
    _postalCodeCtrl.dispose();
    _addressCtrl.dispose();
    _neighborhoodCtrl.dispose();
    _cityCtrl.dispose();
    _phoneCtrl.dispose();
    _descriptionCtrl.dispose();
    _logoUrlCtrl.dispose();
    _coverUrlCtrl.dispose();
    _customCategoryCtrl.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _lookupCep() async {
    final cep = _postalCodeCtrl.text.trim();
    if (CepLocationService.normalizeCep(cep).length != 8) {
      _showError('Informe um CEP válido com 8 dígitos.');
      return;
    }
    setState(() => _isLookingUpCep = true);
    try {
      final result = await CepLocationService.lookupCep(cep);
      if (!mounted) return;
      if (result == null) {
        _showError('CEP não encontrado. Preencha endereço e bairro manualmente.');
      } else {
        setState(() {
          _postalCodeCtrl.text = result.cep;
          if (result.street.isNotEmpty) _addressCtrl.text = result.street;
          if (result.neighborhood.isNotEmpty) {
            _neighborhoodCtrl.text = result.neighborhood;
          }
          if (result.city.isNotEmpty) _cityCtrl.text = result.city;
          _latitude = result.coordinates.latitude;
          _longitude = result.coordinates.longitude;
        });
      }
    } finally {
      if (mounted) setState(() => _isLookingUpCep = false);
    }
  }

  bool _validateStep(int index) {
    if (index == 0) {
      final email = _emailCtrl.text.trim();
      final password = _passwordCtrl.text;
      if (!email.contains('@') || !email.contains('.')) {
        _showError('Informe um e-mail válido para acesso da loja.');
        return false;
      }
      if (password.length < 6) {
        _showError('A senha de acesso deve ter pelo menos 6 caracteres.');
        return false;
      }
      return true;
    }
    if (index == 1) {
      if (_storeNameCtrl.text.trim().isEmpty) {
        _showError('Informe o nome comercial da loja.');
        return false;
      }
      if (_cityCtrl.text.trim().isEmpty) {
        _showError('Informe a cidade da loja.');
        return false;
      }
      return true;
    }
    return true;
  }

  Future<void> _submit() async {
    if (!_validateStep(0) || !_validateStep(1)) return;
    setState(() => _isSaving = true);
    try {
      final resolvedCoords = CepLocationService.resolveCoordinatesSync(
        latitude: _latitude,
        longitude: _longitude,
        postalCode: _postalCodeCtrl.text.trim(),
        neighborhood: _neighborhoodCtrl.text.trim(),
        city: _cityCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
      );
      final segment = AdminCatalogTemplates.byId(_selectedSegmentId);
      final customCategory = _customCategoryCtrl.text.trim();
      final effectiveLabel = customCategory.isNotEmpty
          ? customCategory
          : segment.label;
      final effectiveCategories = customCategory.isNotEmpty
          ? <String>[
              customCategory,
              ...segment.defaultCategoryOrder.where(
                (c) => c.toLowerCase() != customCategory.toLowerCase(),
              ),
            ]
          : segment.defaultCategoryOrder;
      final profile = StoreAccountProfile(
        name: _storeNameCtrl.text.trim(),
        description: _descriptionCtrl.text.trim().isNotEmpty
            ? _descriptionCtrl.text.trim()
            : 'Produtos selecionados da linha $effectiveLabel em ${_cityCtrl.text.trim()}.',
        phone: _phoneCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        postalCode: CepLocationService.formatCep(_postalCodeCtrl.text.trim()),
        latitude: _latitude ?? resolvedCoords?.latitude,
        longitude: _longitude ?? resolvedCoords?.longitude,
        neighborhood: _neighborhoodCtrl.text.trim().isEmpty
            ? 'Centro'
            : _neighborhoodCtrl.text.trim(),
        city: _cityCtrl.text.trim().isEmpty
            ? 'Feira de Santana'
            : _cityCtrl.text.trim(),
        logoUrl: _logoUrlCtrl.text.trim(),
        coverPhotoUrl: _coverUrlCtrl.text.trim(),
        categoryOrder: effectiveCategories,
        bannerTitle: _storeNameCtrl.text.trim(),
        bannerDescription:
            'Ofertas locais em ${effectiveLabel.toLowerCase()} com retirada no bairro.',
      );

      final initialProducts = _generateCatalog
          ? segment.products
                .asMap()
                .entries
                .map(
                  (e) => e.value.toProduct(
                    ownerUid: '',
                    store: profile,
                    sortOrder: e.key,
                  ),
                )
                .toList()
          : const <Product>[];

      final accountName = _accountNameCtrl.text.trim().isEmpty
          ? profile.name
          : _accountNameCtrl.text.trim();
      final createdAccount = await widget.provisioningGateway
          .createStoreAccount(
            accountName: accountName,
            email: _emailCtrl.text.trim(),
            password: _passwordCtrl.text,
            profile: profile,
            initialProducts: initialProducts,
          );

      if (!mounted) return;
      Navigator.pop(
        context,
        AdminCreatedStoreResult(
          account: createdAccount,
          profile: profile,
          publishedCount: initialProducts.length,
        ),
      );
    } on Object catch (error) {
      _showError(authenticationErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stepBody = switch (_step) {
      0 => _buildCredentialsStep(context),
      1 => _buildStoreLocationStep(context),
      _ => _buildCatalogStep(context),
    };

    return StepWizardSheet(
      title: 'Nova Loja com Acesso',
      headerIcon: Icons.add_business_rounded,
      currentStep: _step,
      isSaving: _isSaving,
      saveLabel: 'Criar loja',
      onCancel: () => Navigator.pop(context),
      onSelectStep: (index) {
        if (index < _step || _validateStep(_step)) {
          setState(() => _step = index);
        }
      },
      onPrevious: () => setState(() => _step = (_step - 1).clamp(0, 2)),
      onNext: () {
        if (_validateStep(_step)) {
          setState(() => _step = (_step + 1).clamp(0, 2));
        }
      },
      onSubmit: _submit,
      stepBody: stepBody,
      steps: const [
        WizardStepMeta(
          title: 'Login & Senha',
          shortLabel: 'Acesso',
          subtitle: 'E-mail e senha de login do lojista',
          icon: Icons.vpn_key_outlined,
        ),
        WizardStepMeta(
          title: 'Loja & CEP',
          shortLabel: 'Localização',
          subtitle: 'Dados comerciais e CEP em Feira',
          icon: Icons.storefront_rounded,
        ),
        WizardStepMeta(
          title: 'Produtos Iniciais',
          shortLabel: 'Catálogo',
          subtitle: 'Publicação automática de produtos',
          icon: Icons.inventory_2_outlined,
          isOptional: true,
        ),
      ],
    );
  }

  Widget _buildCredentialsStep(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    return WizardSectionCard(
      title: 'ACESSO DO LOJISTA',
      subtitle:
          'Configure o e-mail e a senha que o responsável usará para entrar no app. Você continua conectado como Admin.',
      child: Column(
        children: [
          TextFormField(
            controller: _accountNameCtrl,
            decoration: wizardInputDecoration(
              context,
              label: 'Nome do responsável (opcional)',
              hint: 'Ex.: Gerência Loja Centro',
              prefixIcon: const Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: wizardInputDecoration(
              context,
              label: 'E-mail de acesso *',
              hint: 'Ex.: minhastores@etem.app',
              prefixIcon: const Icon(Icons.alternate_email_rounded),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _passwordCtrl,
            obscureText: _obscurePassword,
            decoration: wizardInputDecoration(
              context,
              label: 'Senha inicial (mín. 6 caracteres) *',
              hint: 'Ex.: EtemLoja2026!',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () => setState(() {
                      _passwordCtrl.text = 'EtemLoja2026!';
                    }),
                    child: Text(
                      'Sugerir',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: tokens.brandGreen,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(
                      () => _obscurePassword = !_obscurePassword,
                    ),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreLocationStep(BuildContext context) {
    return WizardSectionCard(
      title: 'DADOS DA LOJA E LOCALIZAÇÃO',
      subtitle:
          'Busque o CEP para preencher rua, bairro e coordenadas de Feira de Santana.',
      child: Column(
        children: [
          TextFormField(
            controller: _storeNameCtrl,
            decoration: wizardInputDecoration(
              context,
              label: 'Nome da loja *',
              hint: 'Ex.: Moda & Estilo Feira',
              prefixIcon: const Icon(Icons.storefront_rounded),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _postalCodeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: wizardInputDecoration(
                    context,
                    label: 'CEP',
                    hint: 'Ex.: 44033-160',
                    prefixIcon: const Icon(Icons.markunread_mailbox_outlined),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.tonalIcon(
                onPressed: _isLookingUpCep ? null : _lookupCep,
                icon: _isLookingUpCep
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.search_rounded, size: 18),
                label: const Text('Buscar CEP'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _addressCtrl,
            decoration: wizardInputDecoration(
              context,
              label: 'Logradouro / Endereço',
              hint: 'Ex.: Travessa Água Verde',
              prefixIcon: const Icon(Icons.signpost_outlined),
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
                    hint: 'Ex.: Campo Limpo',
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
                    hint: 'Feira de Santana',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: wizardInputDecoration(
              context,
              label: 'WhatsApp / Telefone (opcional)',
              hint: 'Ex.: (75) 99988-0011',
              prefixIcon: const Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _descriptionCtrl,
            maxLines: 2,
            decoration: wizardInputDecoration(
              context,
              label: 'Descrição da loja (opcional)',
              hint: 'Especialidades, diferenciais e atendimento local.',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCatalogStep(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final segment = AdminCatalogTemplates.byId(_selectedSegmentId);

    return WizardSectionCard(
      title: 'CATEGORIA & CATÁLOGO INICIAL',
      subtitle:
          'Escolha a categoria da loja (ou informe uma personalizada) e opcionalmente publique produtos prontos.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Segmento / categoria da loja',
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
            children: AdminCatalogTemplates.segments.map((item) {
              final selected = item.id == _selectedSegmentId;
              return ChoiceChip(
                label: Text(item.label),
                selected: selected,
                onSelected: (_) =>
                    setState(() => _selectedSegmentId = item.id),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _customCategoryCtrl,
            decoration: wizardInputDecoration(
              context,
              label: 'Categoria personalizada (opcional)',
              hint: 'Ex: Artigos Católicos, Moda Afro, Floricultura...',
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _generateCatalog,
            onChanged: (v) => setState(() => _generateCatalog = v),
            activeTrackColor: AppColors.primaryGreen,
            title: Text(
              'Publicar ${segment.products.length} produtos automaticamente',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
                color: tokens.title,
              ),
            ),
            subtitle: Text(
              'Já inclui fotos, preços promocionais e localização de Feira de Santana.',
              style: TextStyle(fontSize: 12, color: tokens.muted),
            ),
          ),
          if (_generateCatalog) ...[
            const SizedBox(height: 10),
            ...segment.products.map(
              (prod) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 16,
                      color: tokens.brandGreen,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        prod.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: tokens.title,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      prod.price,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: tokens.brandGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
