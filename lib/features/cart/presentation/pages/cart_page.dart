import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/adaptive_logo_box.dart';
import '../../../chat/data/repositories/chat_repository.dart';
import '../../../chat/presentation/pages/chat_room_page.dart';
import '../../../orders/presentation/pages/checkout_page.dart';
import '../../../orders/presentation/pages/my_orders_page.dart';
import '../../../product_search/presentation/pages/product_detail_page.dart';
import '../../../product_search/presentation/widgets/etem_top_bar.dart';
import '../../data/cart_manager.dart';

/// Tela do carrinho de compras com itens agrupados por loja, ajuste de
/// quantidades, cálculo de subtotal e envio direto do pedido via chat ou WhatsApp.
class CartPage extends StatefulWidget {
  const CartPage({
    super.key,
    this.onExploreProducts,
    this.onOpenMenu,
    this.embeddedInTab = false,
    this.urlLauncher,
    this.chatDataSource,
  });

  final VoidCallback? onExploreProducts;
  final VoidCallback? onOpenMenu;
  final bool embeddedInTab;
  final Future<bool> Function(Uri uri)? urlLauncher;
  final ChatDataSource? chatDataSource;

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  String? _sendingStoreKey;

  @override
  void initState() {
    super.initState();
    CartManager.instance.init();
  }

  String _buildOrderSummary(CartStoreGroup group) {
    final buffer = StringBuffer(
      'Olá, ${group.storeName}! Gostaria de reservar pelo eTem os seguintes itens do meu carrinho:\n',
    );
    for (final item in group.items) {
      buffer.writeln(
        '• ${item.quantity}x ${item.product.name} (${item.product.price})',
      );
    }
    if (group.subtotalValue > 0) {
      buffer.write('Total estimado: ${group.formattedSubtotal}');
    }
    return buffer.toString();
  }

  Uri? _whatsAppUriFor(CartStoreGroup group) {
    final digits = group.storePhone.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return null;
    final normalized = digits.length <= 11 ? '55$digits' : digits;
    final text = Uri.encodeComponent(_buildOrderSummary(group));
    return Uri.parse('https://wa.me/$normalized?text=$text');
  }

  Future<void> _sendStoreOrderViaChat(CartStoreGroup group) async {
    if (_sendingStoreKey != null) return;
    final summary = _buildOrderSummary(group);
    final ownerUid = group.ownerUid.trim();
    final canUseLiveChat =
        Firebase.apps.isNotEmpty &&
        ownerUid.isNotEmpty &&
        FirebaseAuth.instance.currentUser != null;

    if (canUseLiveChat) {
      final currentUser = FirebaseAuth.instance.currentUser!;
      if (currentUser.uid != ownerUid) {
        setState(() => _sendingStoreKey = group.storeKey);
        try {
          final repo = widget.chatDataSource ?? ChatRepository();
          final conv = await repo.getOrCreateConversation(
            customerUid: currentUser.uid,
            customerName: currentUser.displayName ?? 'Cliente eTem',
            storeOwnerUid: ownerUid,
            storeName: group.storeName,
            storeLogoUrl: group.storeLogoUrl,
            initialProduct: group.items.first.product,
          );
          await repo.sendMessage(
            conversation: conv,
            senderUid: currentUser.uid,
            senderName: currentUser.displayName ?? 'Cliente eTem',
            text: summary,
            product: group.items.first.product,
          );
          if (!mounted) return;
          setState(() => _sendingStoreKey = null);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Pedido enviado no chat para ${group.storeName}!'),
              backgroundColor: AppColors.primaryGreen,
            ),
          );
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ChatRoomPage(
                conversation: conv,
                currentUid: currentUser.uid,
                currentUserName: currentUser.displayName ?? 'Cliente eTem',
                repository: repo,
              ),
            ),
          );
          return;
        } catch (_) {
          if (mounted) setState(() => _sendingStoreKey = null);
        }
      }
    }

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
        final bg = isDark ? const Color(0xFF0A2A2D) : Colors.white;
        final titleColor = isDark ? Colors.white : AppColors.darkTeal;
        final waUri = _whatsAppUriFor(group);

        return Container(
          color: bg,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Resumo do pedido · ${group.storeName}',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: titleColor,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0E373B)
                      : const Color(0xFFF4F8F6),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SelectableText(
                  summary,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: titleColor,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: summary));
                        if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Resumo do pedido copiado!'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.copy_rounded, size: 17),
                      label: const Text('Copiar pedido'),
                    ),
                  ),
                  if (waUri != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          Navigator.pop(sheetCtx);
                          await _openExternal(waUri);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryGreen,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.chat_rounded, size: 17),
                        label: const Text('WhatsApp'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openExternal(Uri uri) async {
    final launcher =
        widget.urlLauncher ??
        ((target) => launchUrl(target, mode: LaunchMode.externalApplication));
    final ok = await launcher(uri);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o WhatsApp.')),
      );
    }
  }

  void _confirmClearCart() {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Esvaziar carrinho?'),
        content: const Text(
          'Todos os produtos adicionados serão removidos do seu carrinho.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              CartManager.instance.clear();
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
            ),
            child: const Text('Limpar tudo'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = isDark
        ? const Color(0xFF051F20)
        : const Color(0xFFF6F9F8);
    final surfaceBg = isDark ? const Color(0xFF0A2A2D) : Colors.white;
    final subtleBg = isDark ? const Color(0xFF0F363A) : const Color(0xFFF2F7F5);
    final titleColor = isDark ? const Color(0xFFF1F8F7) : AppColors.darkTeal;
    final mutedColor = isDark
        ? const Color(0xFF9BB8B8)
        : const Color(0xFF64748B);
    final borderColor = isDark
        ? const Color(0xFF174549)
        : const Color(0xFFE2EBE7);
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;

    return ListenableBuilder(
      listenable: CartManager.instance,
      builder: (context, _) {
        final groups = CartManager.instance.storeGroups;
        final totalCount = CartManager.instance.totalItemsCount;
        final totalFormatted = CartManager.instance.formattedTotal;

        return Scaffold(
          backgroundColor: scaffoldBg,
          appBar: AppBar(
            backgroundColor: surfaceBg,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            automaticallyImplyLeading: !widget.embeddedInTab,
            titleSpacing: widget.embeddedInTab ? 10 : null,
            iconTheme: IconThemeData(color: titleColor),
            title: widget.embeddedInTab
                ? Row(
                    children: [
                      EtemBrandMenuLeading(onOpenMenu: widget.onOpenMenu),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          totalCount > 0
                              ? 'Meu Carrinho ($totalCount)'
                              : 'Meu Carrinho',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: titleColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  )
                : Text(
                    totalCount > 0
                        ? 'Meu Carrinho ($totalCount)'
                        : 'Meu Carrinho',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: titleColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
            actions: [
              IconButton(
                tooltip: 'Meus pedidos',
                icon: Icon(
                  Icons.receipt_long_outlined,
                  color: titleColor,
                  size: 21,
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const MyOrdersPage(),
                    ),
                  );
                },
              ),
              if (groups.isNotEmpty)
                TextButton(
                  onPressed: _confirmClearCart,
                  child: const Text(
                    'Limpar',
                    style: TextStyle(
                      color: Color(0xFFE11D48),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: borderColor),
            ),
          ),
          body: groups.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF0D3D38)
                                : const Color(0xFFE6F7F0),
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Icon(
                            Icons.shopping_cart_outlined,
                            size: 42,
                            color: accentGreen,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Seu carrinho está vazio',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: titleColor,
                            fontSize: 18.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Adicione produtos das lojas próximas para montar seu pedido ou reservar direto pelo chat.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: mutedColor,
                            fontSize: 13.5,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: () {
                            Navigator.of(context).maybePop();
                            widget.onExploreProducts?.call();
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.explore_outlined, size: 19),
                          label: const Text(
                            'Explorar produtos',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    16,
                    16,
                    MediaQuery.paddingOf(context).bottom + 24,
                  ),
                  itemCount: groups.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    final group = groups[index];
                    final isSending = _sendingStoreKey == group.storeKey;
                    final waUri = _whatsAppUriFor(group);

                    return Container(
                      decoration: BoxDecoration(
                        color: surfaceBg,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: borderColor),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0A073B3A),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              AdaptiveLogoBox(
                                imageUrl: group.storeLogoUrl,
                                size: 40,
                                borderRadius: 12,
                                borderColor: borderColor,
                                fallbackIcon: Icons.storefront_rounded,
                                fallbackIconColor: accentGreen,
                                fallbackBackgroundColor: subtleBg,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      group.storeName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: titleColor,
                                      ),
                                    ),
                                    if (group.neighborhood.isNotEmpty ||
                                        group.city.isNotEmpty)
                                      Text(
                                        [
                                          if (group.neighborhood.isNotEmpty)
                                            group.neighborhood,
                                          if (group.city.isNotEmpty) group.city,
                                        ].join(' · '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: mutedColor,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: subtleBg,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${group.totalQuantity} un.',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: accentGreen,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Divider(height: 1, color: borderColor),
                          const SizedBox(height: 10),
                          ...group.items.map(
                            (item) => _CartItemTile(
                              item: item,
                              titleColor: titleColor,
                              mutedColor: mutedColor,
                              subtleBg: subtleBg,
                              borderColor: borderColor,
                              accentGreen: accentGreen,
                              onOpenDetail: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      ProductDetailPage(product: item.product),
                                ),
                              ),
                              onDecrement: () =>
                                  CartManager.instance.decrement(item.product),
                              onIncrement: () =>
                                  CartManager.instance.increment(item.product),
                              onRemove: () =>
                                  CartManager.instance.removeProduct(item.product),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Subtotal da loja',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: mutedColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    group.formattedSubtotal,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: accentGreen,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        CheckoutPage(storeGroup: group),
                                  ),
                                );
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primaryGreen,
                                foregroundColor: Colors.white,
                                minimumSize: const Size.fromHeight(44),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              icon: const Icon(
                                Icons.shopping_bag_outlined,
                                size: 18,
                              ),
                              label: const Text(
                                'Finalizar compra (Pix / Boleto)',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: isSending
                                      ? null
                                      : () => _sendStoreOrderViaChat(group),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: titleColor,
                                    side: BorderSide(color: borderColor),
                                    minimumSize: const Size.fromHeight(42),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                  ),
                                  icon: isSending
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.chat_bubble_outline_rounded,
                                          size: 16,
                                        ),
                                  label: Text(
                                    isSending
                                        ? 'Enviando...'
                                        : 'Enviar pedido na loja',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              if (waUri != null) ...[
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  onPressed: () => _openExternal(waUri),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: titleColor,
                                    side: BorderSide(color: borderColor),
                                    minimumSize: const Size(0, 44),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                  ),
                                  icon: const Icon(Icons.chat_rounded, size: 17),
                                  label: const Text(
                                    'WhatsApp',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
          bottomNavigationBar: groups.isEmpty
              ? null
              : SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                    decoration: BoxDecoration(
                      color: surfaceBg,
                      border: Border(top: BorderSide(color: borderColor)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total geral ($totalCount ${totalCount == 1 ? 'item' : 'itens'})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: mutedColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  totalFormatted,
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: accentGreen,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: titleColor,
                              side: BorderSide(color: borderColor),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                            child: const Text(
                              'Continuar comprando',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }
}

class _CartItemTile extends StatelessWidget {
  const _CartItemTile({
    required this.item,
    required this.titleColor,
    required this.mutedColor,
    required this.subtleBg,
    required this.borderColor,
    required this.accentGreen,
    required this.onOpenDetail,
    required this.onDecrement,
    required this.onIncrement,
    required this.onRemove,
  });

  final CartItem item;
  final Color titleColor;
  final Color mutedColor;
  final Color subtleBg;
  final Color borderColor;
  final Color accentGreen;
  final VoidCallback onOpenDetail;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final product = item.product;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onOpenDetail,
        borderRadius: BorderRadius.circular(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 66,
                height: 66,
                color: subtleBg,
                child: product.imageUrl.trim().isNotEmpty
                    ? Image.network(
                        product.imageUrl.trim(),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.shopping_bag_outlined,
                          color: accentGreen,
                          size: 28,
                        ),
                      )
                    : Icon(
                        Icons.shopping_bag_outlined,
                        color: accentGreen,
                        size: 28,
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: titleColor,
                            height: 1.2,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: onRemove,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: mutedColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    product.price,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: mutedColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: subtleBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: borderColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: onDecrement,
                              borderRadius: BorderRadius.circular(10),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 5,
                                ),
                                child: Icon(
                                  Icons.remove_rounded,
                                  size: 16,
                                  color: titleColor,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: Text(
                                '${item.quantity}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: titleColor,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: onIncrement,
                              borderRadius: BorderRadius.circular(10),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 5,
                                ),
                                child: Icon(
                                  Icons.add_rounded,
                                  size: 16,
                                  color: accentGreen,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              item.formattedSubtotal,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w900,
                                color: accentGreen,
                              ),
                            ),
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
      ),
    );
  }
}
