import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../cart/data/cart_manager.dart';
import '../../data/repositories/orders_repository.dart';
import '../../domain/entities/order.dart';
import 'my_orders_page.dart';

/// Tela de instruções de pagamento (Pix ou Boleto) com atualização automática
/// via stream do pedido quando o Asaas confirmar o pagamento.
class OrderPaymentPage extends StatefulWidget {
  const OrderPaymentPage({
    required this.initialOrder,
    this.ordersRepository,
    super.key,
  });

  final MarketplaceOrder initialOrder;
  final OrdersDataSource? ordersRepository;

  @override
  State<OrderPaymentPage> createState() => _OrderPaymentPageState();
}

class _OrderPaymentPageState extends State<OrderPaymentPage> {
  bool _clearedPaidCartItems = false;

  void _clearCartIfConfirmed(MarketplaceOrder order) {
    if (_clearedPaidCartItems ||
        order.paymentStatus != PaymentStatus.confirmed) {
      return;
    }
    _clearedPaidCartItems = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      CartManager.instance.removeProductsByIds(
        order.items.map((item) => item.productId),
      );
    });
  }

  String _formatDateTime(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year;
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y às $h:$min';
  }

  Future<void> _copy(BuildContext context, String value, String label) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copiado!'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryGreen,
      ),
    );
  }

  Future<void> _openBoletoPdf(BuildContext context, String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível abrir o boleto agora.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = EtemThemeColors.of(context);
    final repo = widget.ordersRepository ?? FirebaseOrdersRepository();

    return StreamBuilder<MarketplaceOrder?>(
      stream: repo.watchOrder(widget.initialOrder.id),
      initialData: widget.initialOrder,
      builder: (context, snapshot) {
        final order = snapshot.data ?? widget.initialOrder;
        _clearCartIfConfirmed(order);
        final charge = order.charge;
        final isConfirmed = order.paymentStatus == PaymentStatus.confirmed;
        final isPix = order.paymentMethod == OrderPaymentMethod.pix;

        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            backgroundColor: c.headerBg,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            iconTheme: IconThemeData(color: c.textPrimary),
            title: Text(
              'Pedido ${order.orderNumber}',
              style: TextStyle(
                color: c.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: c.border),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              // Cartão de status do pagamento
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isConfirmed ? c.accentSoft : c.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isConfirmed ? c.brandGreen : c.border,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      isConfirmed
                          ? Icons.check_circle_rounded
                          : (isPix
                                ? Icons.pix_rounded
                                : Icons.receipt_long_rounded),
                      size: 40,
                      color: isConfirmed ? c.brandGreen : AppColors.orange,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      order.paymentStatus.label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: c.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isConfirmed
                          ? 'Recebemos a confirmação do pagamento! ${order.storeName} já pode preparar seu pedido.'
                          : isPix
                          ? 'Pague com o QR Code ou código copia e cola abaixo. A confirmação acontece automaticamente.'
                          : 'Pague o boleto até o vencimento. O pedido permanecerá aguardando pagamento até a compensação bancária.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: c.textMuted,
                        fontSize: 12.5,
                        height: 1.38,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      order.formattedTotal,
                      style: TextStyle(
                        color: c.brandGreen,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (charge?.expiresAt != null && !isConfirmed) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Vencimento: ${_formatDateTime(charge!.expiresAt!)}',
                        style: TextStyle(
                          color: c.textMuted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              if (!isConfirmed && charge != null) ...[
                const SizedBox(height: 16),
                if (isPix)
                  _buildPixCard(context, c, charge)
                else
                  _buildBoletoCard(context, c, charge),
              ],

              const SizedBox(height: 16),
              // Resumo resumido do pedido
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
                    Text(
                      order.storeName,
                      style: TextStyle(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${order.fulfillmentType.label} • ${order.operationalStatus.label}',
                      style: TextStyle(
                        color: c.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final item in order.items) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item.quantity}x ${item.name}',
                              style: TextStyle(
                                color: c.textPrimary,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          Text(
                            item.formattedSubtotal,
                            style: TextStyle(
                              color: c.textPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 18),
              if (!isConfirmed) ...[
                OutlinedButton.icon(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      final synced = await repo.syncOrderPaymentStatus(
                        order.id,
                      );
                      if (!context.mounted) return;
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            synced?.paymentStatus == PaymentStatus.confirmed
                                ? 'Pagamento confirmado pelo Asaas!'
                                : 'Status atualizado: ${(synced ?? order).paymentStatus.label}.',
                          ),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: AppColors.primaryGreen,
                        ),
                      );
                    } catch (_) {
                      if (!context.mounted) return;
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Não foi possível consultar o Asaas agora.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: c.brandGreen,
                    side: BorderSide(color: c.brandGreen),
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.sync_rounded, size: 18),
                  label: const Text(
                    'Verificar pagamento no Asaas',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => MyOrdersPage(
                        customerUid: order.customerUid,
                        ordersRepository: repo,
                      ),
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.receipt_outlined, size: 18),
                label: const Text(
                  'Ver Meus Pedidos',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPixCard(
    BuildContext context,
    EtemThemeColors c,
    OrderPaymentCharge charge,
  ) {
    Widget? qrWidget;
    if (charge.qrCodeBase64.trim().isNotEmpty) {
      try {
        qrWidget = ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.all(10),
            child: Image.memory(
              base64Decode(charge.qrCodeBase64.trim()),
              width: 190,
              height: 190,
              fit: BoxFit.contain,
            ),
          ),
        );
      } catch (_) {}
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          if (qrWidget != null) ...[
            qrWidget,
            const SizedBox(height: 14),
          ],
          if (charge.qrCodePayload.trim().isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: c.subtle,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.border),
              ),
              child: SelectableText(
                charge.qrCodePayload,
                maxLines: 3,
                style: TextStyle(
                  color: c.textBody,
                  fontSize: 11.5,
                  fontFamily: 'monospace',
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () =>
                    _copy(context, charge.qrCodePayload, 'Código Pix'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.brandGreen,
                  side: BorderSide(color: c.brandGreen),
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.copy_rounded, size: 17),
                label: const Text(
                  'Copiar código Pix',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBoletoCard(
    BuildContext context,
    EtemThemeColors c,
    OrderPaymentCharge charge,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Linha digitável',
            style: TextStyle(
              color: c.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 8),
          if (charge.boletoDigitableLine.trim().isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: c.subtle,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.border),
              ),
              child: SelectableText(
                charge.boletoDigitableLine,
                style: TextStyle(
                  color: c.textBody,
                  fontSize: 12,
                  fontFamily: 'monospace',
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _copy(
                  context,
                  charge.boletoDigitableLine,
                  'Linha digitável',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.brandGreen,
                  side: BorderSide(color: c.brandGreen),
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.copy_rounded, size: 17),
                label: const Text(
                  'Copiar linha digitável',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
          if (charge.boletoPdfUrl.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _openBoletoPdf(context, charge.boletoPdfUrl),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.darkTeal,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text(
                  'Visualizar / Baixar boleto',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
