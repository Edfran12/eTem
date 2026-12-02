import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/adaptive_logo_box.dart';
import '../../data/repositories/orders_repository.dart';
import '../../domain/entities/order.dart';
import 'order_payment_page.dart';

/// Área "Meus pedidos" com acompanhamento independente da situação do
/// pagamento e da situação operacional de cada pedido por estabelecimento.
class MyOrdersPage extends StatelessWidget {
  const MyOrdersPage({
    this.customerUid,
    this.ordersRepository,
    super.key,
  });

  final String? customerUid;
  final OrdersDataSource? ordersRepository;

  String get _resolvedUid {
    if (customerUid != null && customerUid!.trim().isNotEmpty) {
      return customerUid!.trim();
    }
    if (Firebase.apps.isNotEmpty) {
      return FirebaseAuth.instance.currentUser?.uid ?? '';
    }
    return '';
  }

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year;
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y · $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final c = EtemThemeColors.of(context);
    final uid = _resolvedUid;
    final repo = ordersRepository ??
        (Firebase.apps.isNotEmpty ? FirebaseOrdersRepository() : null);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.headerBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Text(
          'Meus Pedidos',
          style: TextStyle(
            color: c.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: c.border),
        ),
      ),
      body: uid.isEmpty || repo == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Text(
                  'Faça login para acompanhar seus pedidos.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.textMuted, fontSize: 14),
                ),
              ),
            )
          : StreamBuilder<List<MarketplaceOrder>>(
              stream: repo.watchCustomerOrders(uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return Center(
                    child: CircularProgressIndicator(color: c.brandGreen),
                  );
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Não foi possível carregar seus pedidos.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.textMuted),
                      ),
                    ),
                  );
                }
                final orders = snapshot.data ?? const <MarketplaceOrder>[];
                if (orders.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 52,
                            color: c.textMuted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Você ainda não realizou pedidos',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Quando finalizar uma compra pelo carrinho, seus pedidos por loja aparecerão aqui.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: c.textMuted,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  itemCount: orders.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    return _OrderCard(
                      order: order,
                      dateLabel: _formatDate(order.createdAt),
                      onOpenPayment: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => OrderPaymentPage(
                              initialOrder: order,
                              ordersRepository: repo,
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.dateLabel,
    required this.onOpenPayment,
  });

  final MarketplaceOrder order;
  final String dateLabel;
  final VoidCallback onOpenPayment;

  Color _paymentColor(PaymentStatus status, EtemThemeColors c) {
    return switch (status) {
      PaymentStatus.confirmed => c.brandGreen,
      PaymentStatus.awaitingPayment => const Color(0xFFF59E0B),
      PaymentStatus.expired => const Color(0xFFF97316),
      PaymentStatus.canceled => const Color(0xFFE11D48),
    };
  }

  Color _operationalColor(OrderOperationalStatus status, EtemThemeColors c) {
    return switch (status) {
      OrderOperationalStatus.completed => c.brandGreen,
      OrderOperationalStatus.readyForPickup ||
      OrderOperationalStatus.outForDelivery => const Color(0xFF0284C7),
      OrderOperationalStatus.canceled => const Color(0xFFE11D48),
      _ => c.textMuted,
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = EtemThemeColors.of(context);
    final payColor = _paymentColor(order.paymentStatus, c);
    final opColor = _operationalColor(order.operationalStatus, c);

    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpenPayment,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AdaptiveLogoBox(
                    imageUrl: order.storeLogoUrl,
                    size: 38,
                    borderRadius: 10,
                    fallbackIcon: Icons.storefront_rounded,
                    fallbackIconColor: c.brandGreen,
                    fallbackBackgroundColor: c.accentSoft,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                order.storeName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: c.textPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                            ),
                            Text(
                              order.orderNumber,
                              style: TextStyle(
                                color: c.textMuted,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dateLabel,
                          style: TextStyle(color: c.textMuted, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Status independentes: Pagamento e Operacional
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _Badge(
                    label: order.paymentStatus.label,
                    color: payColor,
                  ),
                  _Badge(
                    label: order.operationalStatus.label,
                    color: opColor,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (final item in order.items.take(3)) ...[
                Text(
                  '${item.quantity}x ${item.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: c.textBody,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (order.items.length > 3)
                Text(
                  '+ ${order.items.length - 3} outro(s) item(ns)',
                  style: TextStyle(color: c.textMuted, fontSize: 11.5),
                ),
              const SizedBox(height: 10),
              Divider(height: 1, color: c.border),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${order.fulfillmentType.label} · ${order.paymentMethod.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: c.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    order.formattedTotal,
                    style: TextStyle(
                      color: c.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              if (order.paymentStatus == PaymentStatus.awaitingPayment) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: onOpenPayment,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.brandGreen,
                      side: BorderSide(color: c.brandGreen),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      order.paymentMethod == OrderPaymentMethod.pix
                          ? 'Ver QR Code / Código Pix'
                          : 'Ver Boleto / Linha digitável',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
