import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/adaptive_logo_box.dart';
import '../../../cart/data/cart_manager.dart';
import '../../../profile/data/repositories/store_repository.dart';
import '../../../profile/domain/entities/store_account_profile.dart';
import '../../data/repositories/orders_repository.dart';
import '../../domain/entities/order.dart';
import 'order_payment_page.dart';

/// Fluxo de checkout em 3 etapas para um único estabelecimento do carrinho:
/// 1. Forma de recebimento (Retirada na loja ou Entrega)
/// 2. Forma de pagamento (Exclusivamente Pix ou Boleto bancário)
/// 3. Revisão e confirmação da compra
class CheckoutPage extends StatefulWidget {
  const CheckoutPage({
    required this.storeGroup,
    this.storeProfile,
    this.ordersRepository,
    this.storeRepository,
    super.key,
  });

  final CartStoreGroup storeGroup;
  final StoreAccountProfile? storeProfile;
  final OrdersDataSource? ordersRepository;
  final StoreManagementRepository? storeRepository;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _deliveryFormKey = GlobalKey<FormState>();
  final _payerFormKey = GlobalKey<FormState>();

  late final TextEditingController _streetController;
  late final TextEditingController _numberController;
  late final TextEditingController _complementController;
  late final TextEditingController _neighborhoodController;
  late final TextEditingController _cityController;
  late final TextEditingController _stateController;
  late final TextEditingController _postalCodeController;
  late final TextEditingController _referenceController;

  late final TextEditingController _payerNameController;
  late final TextEditingController _payerEmailController;
  late final TextEditingController _payerCpfController;

  StoreAccountProfile? _storeProfile;
  bool _loadingStore = true;
  int _step = 0; // 0 = Recebimento, 1 = Pagamento, 2 = Revisão
  OrderFulfillmentType _fulfillmentType = OrderFulfillmentType.pickup;
  OrderPaymentMethod _paymentMethod = OrderPaymentMethod.pix;
  bool _submitting = false;
  String? _idempotencyKey;

  @override
  void initState() {
    super.initState();
    _streetController = TextEditingController();
    _numberController = TextEditingController();
    _complementController = TextEditingController();
    _neighborhoodController = TextEditingController();
    _cityController = TextEditingController(
      text: widget.storeGroup.city.isNotEmpty
          ? widget.storeGroup.city
          : 'Feira de Santana',
    );
    _stateController = TextEditingController(text: 'BA');
    _postalCodeController = TextEditingController();
    _referenceController = TextEditingController();

    String initialName = '';
    String initialEmail = '';
    if (Firebase.apps.isNotEmpty) {
      final user = FirebaseAuth.instance.currentUser;
      initialName = user?.displayName?.trim() ?? '';
      initialEmail = user?.email?.trim() ?? '';
    }
    _payerNameController = TextEditingController(text: initialName);
    _payerEmailController = TextEditingController(text: initialEmail);
    _payerCpfController = TextEditingController();

    _loadStoreProfile();
  }

  Future<void> _loadStoreProfile() async {
    if (widget.storeProfile != null) {
      _applyStoreProfile(widget.storeProfile!);
      return;
    }
    try {
      final repo = widget.storeRepository ??
          (Firebase.apps.isNotEmpty ? StoreRepository() : null);
      final profile = repo != null && widget.storeGroup.ownerUid.isNotEmpty
          ? await repo.getProfile(widget.storeGroup.ownerUid)
          : null;
      if (!mounted) return;
      _applyStoreProfile(
        profile ??
            StoreAccountProfile(
              name: widget.storeGroup.storeName,
              neighborhood: widget.storeGroup.neighborhood,
              city: widget.storeGroup.city,
              phone: widget.storeGroup.storePhone,
              logoUrl: widget.storeGroup.storeLogoUrl,
              allowPickup: true,
              allowDelivery: false,
            ),
      );
    } catch (_) {
      if (!mounted) return;
      _applyStoreProfile(
        StoreAccountProfile(
          name: widget.storeGroup.storeName,
          neighborhood: widget.storeGroup.neighborhood,
          city: widget.storeGroup.city,
          phone: widget.storeGroup.storePhone,
          logoUrl: widget.storeGroup.storeLogoUrl,
          allowPickup: true,
          allowDelivery: false,
        ),
      );
    }
  }

  void _applyStoreProfile(StoreAccountProfile profile) {
    setState(() {
      _storeProfile = profile;
      _loadingStore = false;
      if (!profile.allowPickup && profile.allowDelivery) {
        _fulfillmentType = OrderFulfillmentType.delivery;
      } else {
        _fulfillmentType = OrderFulfillmentType.pickup;
      }
    });
  }

  @override
  void dispose() {
    _streetController.dispose();
    _numberController.dispose();
    _complementController.dispose();
    _neighborhoodController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _postalCodeController.dispose();
    _referenceController.dispose();
    _payerNameController.dispose();
    _payerEmailController.dispose();
    _payerCpfController.dispose();
    super.dispose();
  }

  double get _deliveryFee =>
      _fulfillmentType == OrderFulfillmentType.delivery
          ? (_storeProfile?.deliveryFee ?? 0.0)
          : 0.0;

  double get _subtotal => widget.storeGroup.subtotalValue;

  double get _total => _subtotal + _deliveryFee;

  String get _storeAddressText {
    final p = _storeProfile;
    if (p == null) {
      return [widget.storeGroup.neighborhood, widget.storeGroup.city]
          .where((e) => e.trim().isNotEmpty)
          .join(' • ');
    }
    final parts = [
      if (p.address.trim().isNotEmpty) p.address.trim(),
      if (p.neighborhood.trim().isNotEmpty) p.neighborhood.trim(),
      if (p.city.trim().isNotEmpty) p.city.trim(),
      if (p.postalCode.trim().isNotEmpty) 'CEP ${p.postalCode.trim()}',
    ];
    return parts.isEmpty ? 'Endereço informado pela loja' : parts.join(', ');
  }

  OrderDeliveryAddress? get _currentDeliveryAddress {
    if (_fulfillmentType != OrderFulfillmentType.delivery) return null;
    return OrderDeliveryAddress(
      street: _streetController.text.trim(),
      number: _numberController.text.trim(),
      complement: _complementController.text.trim(),
      neighborhood: _neighborhoodController.text.trim(),
      city: _cityController.text.trim(),
      state: _stateController.text.trim().toUpperCase(),
      postalCode: _postalCodeController.text.trim(),
      reference: _referenceController.text.trim(),
    );
  }

  void _nextStep() {
    if (_step == 0) {
      final profile = _storeProfile;
      if (profile != null && !profile.allowPickup && !profile.allowDelivery) {
        _showSnack(
          'Esta loja ainda não configurou retirada ou entrega.',
          isError: true,
        );
        return;
      }
      if (_fulfillmentType == OrderFulfillmentType.delivery &&
          !(_deliveryFormKey.currentState?.validate() ?? false)) {
        return;
      }
      setState(() => _step = 1);
      return;
    }
    if (_step == 1) {
      if (!(_payerFormKey.currentState?.validate() ?? false)) return;
      setState(() => _step = 2);
      return;
    }
  }

  Future<void> _confirmCheckout() async {
    if (_submitting) return;
    setState(() => _submitting = true);

    // Chave de idempotência estável por tentativa evita pedidos duplicados
    // caso o usuário toque novamente ou ocorra retry de rede.
    _idempotencyKey ??=
        'chk_${widget.storeGroup.ownerUid}_${DateTime.now().millisecondsSinceEpoch}';

    try {
      final repo = widget.ordersRepository ?? FirebaseOrdersRepository();
      final request = CheckoutOrderRequest(
        idempotencyKey: _idempotencyKey!,
        storeOwnerUid: widget.storeGroup.ownerUid,
        storeName: widget.storeGroup.storeName,
        items: widget.storeGroup.items
            .map(
              (item) => (
                productId: item.product.id,
                quantity: item.quantity,
              ),
            )
            .toList(),
        fulfillmentType: _fulfillmentType,
        paymentMethod: _paymentMethod,
        payerName: _payerNameController.text.trim(),
        payerEmail: _payerEmailController.text.trim(),
        payerCpf: _payerCpfController.text.trim(),
        deliveryAddress: _currentDeliveryAddress,
      );

      final createdOrder = await repo.createCheckoutOrder(request);

      // Mantém os itens no carrinho enquanto o pagamento estiver pendente;
      // eles só são removidos automaticamente quando o Asaas confirmar o pagamento.
      _idempotencyKey = null;

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => OrderPaymentPage(
            initialOrder: createdOrder,
            ordersRepository: repo,
          ),
        ),
      );
    } on Object catch (error) {
      if (mounted) {
        setState(() => _submitting = false);
        _showSnack(error.toString(), isError: true);
      }
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError
            ? const Color(0xFFE11D48)
            : AppColors.primaryGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = EtemThemeColors.of(context);
    final profile = _storeProfile;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.headerBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Finalizar Compra',
              style: TextStyle(
                color: c.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
            Text(
              widget.storeGroup.storeName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: c.textMuted,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(44),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Row(
                  children: [
                    _StepChip(
                      index: 1,
                      label: 'Recebimento',
                      active: _step == 0,
                      done: _step > 0,
                      onTap: () => setState(() => _step = 0),
                    ),
                    const SizedBox(width: 6),
                    _StepChip(
                      index: 2,
                      label: 'Pagamento',
                      active: _step == 1,
                      done: _step > 1,
                      onTap: _step >= 1 ? () => setState(() => _step = 1) : null,
                    ),
                    const SizedBox(width: 6),
                    _StepChip(
                      index: 3,
                      label: 'Revisão',
                      active: _step == 2,
                      done: false,
                      onTap: null,
                    ),
                  ],
                ),
              ),
              Container(height: 1, color: c.border),
            ],
          ),
        ),
      ),
      body: _loadingStore
          ? Center(child: CircularProgressIndicator(color: c.brandGreen))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                if (_step == 0) _buildFulfillmentStep(c, profile!),
                if (_step == 1) _buildPaymentStep(c),
                if (_step == 2) _buildReviewStep(c),
              ],
            ),
      bottomNavigationBar: _loadingStore
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                decoration: BoxDecoration(
                  color: c.surface,
                  border: Border(top: BorderSide(color: c.border)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Total do pedido',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: c.textMuted,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          CartManager.formatPriceReais(_total),
                          style: TextStyle(
                            color: c.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (_step > 0) ...[
                          OutlinedButton(
                            onPressed: _submitting
                                ? null
                                : () => setState(() => _step--),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: c.textPrimary,
                              side: BorderSide(color: c.border),
                              minimumSize: const Size(92, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text('Voltar'),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: FilledButton(
                            onPressed: _submitting
                                ? null
                                : (_step < 2 ? _nextStep : _confirmCheckout),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primaryGreen,
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: _submitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    _step < 2
                                        ? 'Continuar'
                                        : 'Confirmar compra',
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildFulfillmentStep(EtemThemeColors c, StoreAccountProfile profile) {
    final canPickup = profile.allowPickup;
    final canDelivery = profile.allowDelivery;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
          title: 'Como você deseja receber?',
          subtitle:
              'As opções abaixo respeitam as configurações de ${widget.storeGroup.storeName}.',
        ),
        const SizedBox(height: 12),
        if (canPickup)
          _OptionCard(
            selected: _fulfillmentType == OrderFulfillmentType.pickup,
            icon: Icons.storefront_rounded,
            title: 'Retirar na loja',
            trailing: 'Grátis',
            subtitle: _storeAddressText,
            extraNote: profile.pickupInstructions.trim().isNotEmpty
                ? profile.pickupInstructions.trim()
                : 'Apresente o número do pedido no balcão após a confirmação do pagamento.',
            onTap: () =>
                setState(() => _fulfillmentType = OrderFulfillmentType.pickup),
          ),
        if (canPickup && canDelivery) const SizedBox(height: 10),
        if (canDelivery)
          _OptionCard(
            selected: _fulfillmentType == OrderFulfillmentType.delivery,
            icon: Icons.local_shipping_outlined,
            title: 'Receber por entrega',
            trailing: profile.deliveryFee <= 0
                ? 'Grátis'
                : CartManager.formatPriceReais(profile.deliveryFee),
            subtitle: profile.deliveryConditions.trim().isNotEmpty
                ? profile.deliveryConditions.trim()
                : 'Entrega organizada diretamente por ${widget.storeGroup.storeName}.',
            onTap: () =>
                setState(() => _fulfillmentType = OrderFulfillmentType.delivery),
          ),
        if (canDelivery &&
            _fulfillmentType == OrderFulfillmentType.delivery) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.border),
            ),
            child: Form(
              key: _deliveryFormKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Endereço de entrega',
                    style: TextStyle(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _field(
                    c,
                    controller: _postalCodeController,
                    label: 'CEP *',
                    hint: '44000-000',
                    keyboardType: TextInputType.number,
                    validator: (v) => (v == null || v.trim().length < 8)
                        ? 'Informe um CEP válido.'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: _field(
                          c,
                          controller: _streetController,
                          label: 'Rua / Avenida *',
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Informe a rua.'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _field(
                          c,
                          controller: _numberController,
                          label: 'Nº *',
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Nº'
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _field(
                    c,
                    controller: _neighborhoodController,
                    label: 'Bairro *',
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Informe o bairro.'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: _field(
                          c,
                          controller: _cityController,
                          label: 'Cidade *',
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Informe a cidade.'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _field(
                          c,
                          controller: _stateController,
                          label: 'UF *',
                          validator: (v) => (v == null || v.trim().length < 2)
                              ? 'UF'
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _field(
                    c,
                    controller: _complementController,
                    label: 'Complemento / Referência (opcional)',
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPaymentStep(EtemThemeColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          title: 'Forma de pagamento',
          subtitle:
              'Nesta versão aceitamos exclusivamente Pix e Boleto bancário.',
        ),
        const SizedBox(height: 12),
        _OptionCard(
          selected: _paymentMethod == OrderPaymentMethod.pix,
          icon: Icons.pix_rounded,
          title: 'Pix',
          trailing: 'Aprovação rápida',
          subtitle:
              'Gera QR Code e código Pix copia e cola. Confirmação automática após o pagamento.',
          onTap: () => setState(() => _paymentMethod = OrderPaymentMethod.pix),
        ),
        const SizedBox(height: 10),
        _OptionCard(
          selected: _paymentMethod == OrderPaymentMethod.boleto,
          icon: Icons.receipt_long_rounded,
          title: 'Boleto bancário',
          trailing: 'Compensação bancária',
          subtitle:
              'Gera linha digitável e boleto em PDF. O pedido aguarda confirmação do banco.',
          onTap: () =>
              setState(() => _paymentMethod = OrderPaymentMethod.boleto),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.border),
          ),
          child: Form(
            key: _payerFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dados para emissão da cobrança',
                  style: TextStyle(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 12),
                _field(
                  c,
                  controller: _payerNameController,
                  label: 'Nome completo *',
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? 'Informe seu nome completo.'
                      : null,
                ),
                const SizedBox(height: 10),
                _field(
                  c,
                  controller: _payerEmailController,
                  label: 'E-mail *',
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) =>
                      (v == null || !v.contains('@') || !v.contains('.'))
                      ? 'Informe um e-mail válido.'
                      : null,
                ),
                const SizedBox(height: 10),
                _field(
                  c,
                  controller: _payerCpfController,
                  label: 'CPF (somente números) *',
                  hint: '00000000000',
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                    if (digits.length != 11) {
                      return 'Informe um CPF com 11 dígitos.';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReviewStep(EtemThemeColors c) {
    final addr = _fulfillmentType == OrderFulfillmentType.delivery
        ? (_currentDeliveryAddress?.formattedSingleLine ?? '')
        : _storeAddressText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          title: 'Revisão do pedido',
          subtitle: 'Confira todos os detalhes antes de gerar a cobrança.',
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AdaptiveLogoBox(
                    imageUrl: widget.storeGroup.storeLogoUrl,
                    size: 36,
                    borderRadius: 10,
                    fallbackIcon: Icons.storefront_rounded,
                    fallbackIconColor: c.brandGreen,
                    fallbackBackgroundColor: c.accentSoft,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.storeGroup.storeName,
                      style: TextStyle(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Divider(height: 1, color: c.border),
              const SizedBox(height: 10),
              for (final item in widget.storeGroup.items) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.quantity}x ${item.product.name}',
                        style: TextStyle(
                          color: c.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      item.formattedSubtotal,
                      style: TextStyle(
                        color: c.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.border),
          ),
          child: Column(
            children: [
              _ReviewRow(
                label: 'Recebimento',
                value: _fulfillmentType.label,
              ),
              const SizedBox(height: 6),
              _ReviewRow(
                label: _fulfillmentType == OrderFulfillmentType.delivery
                    ? 'Endereço de entrega'
                    : 'Endereço de retirada',
                value: addr,
              ),
              const SizedBox(height: 6),
              _ReviewRow(
                label: 'Forma de pagamento',
                value: _paymentMethod.label,
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(height: 1),
              ),
              _ReviewRow(
                label: 'Subtotal dos produtos',
                value: CartManager.formatPriceReais(_subtotal),
              ),
              const SizedBox(height: 6),
              _ReviewRow(
                label: 'Entrega',
                value: _deliveryFee <= 0
                    ? 'Grátis'
                    : CartManager.formatPriceReais(_deliveryFee),
              ),
              const SizedBox(height: 8),
              _ReviewRow(
                label: 'Total',
                value: CartManager.formatPriceReais(_total),
                bold: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _field(
    EtemThemeColors c, {
    required TextEditingController controller,
    required String label,
    String? hint,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      style: TextStyle(color: c.textPrimary, fontSize: 13.5),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: TextStyle(color: c.textMuted, fontSize: 12.5),
        filled: true,
        fillColor: c.inputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.brandGreen, width: 1.4),
        ),
      ),
    );
  }
}

class _StepChip extends StatelessWidget {
  const _StepChip({
    required this.index,
    required this.label,
    required this.active,
    required this.done,
    required this.onTap,
  });

  final int index;
  final String label;
  final bool active;
  final bool done;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = EtemThemeColors.of(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
          decoration: BoxDecoration(
            color: active
                ? c.accentSoft
                : (done ? c.subtle : Colors.transparent),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active || done ? c.brandGreen : c.border,
            ),
          ),
          child: Text(
            '$index. $label',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              color: active || done ? c.brandGreen : c.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final c = EtemThemeColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: c.textPrimary,
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: TextStyle(color: c.textMuted, fontSize: 12.5, height: 1.35),
        ),
      ],
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.trailing,
    required this.subtitle,
    required this.onTap,
    this.extraNote,
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String trailing;
  final String subtitle;
  final String? extraNote;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = EtemThemeColors.of(context);
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? c.brandGreen : c.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: selected ? c.accentSoft : c.subtle,
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  color: selected ? c.brandGreen : c.textMuted,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            trailing,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: c.brandGreen,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: c.textMuted,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                    if (extraNote != null && extraNote!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        extraNote!,
                        style: TextStyle(
                          color: c.textBody,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final c = EtemThemeColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: bold ? c.textPrimary : c.textMuted,
              fontSize: bold ? 14.5 : 12.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: c.textPrimary,
              fontSize: bold ? 16 : 12.5,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
