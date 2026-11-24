import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../product_search/presentation/widgets/product_card.dart';
import '../../data/favorites_manager.dart';

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = isDark
        ? const Color(0xFF051F20)
        : const Color(0xFFF7F9F8);
    final surfaceBg = isDark ? const Color(0xFF0A2A2D) : Colors.white;
    final borderColor = isDark
        ? const Color(0xFF174549)
        : const Color(0xFFE9EFED);
    final softGreenBg = isDark
        ? const Color(0xFF0D3D38)
        : const Color(0xFFE9F8F1);
    final titleColor = isDark
        ? const Color(0xFFF1F8F7)
        : AppColors.darkPetrol;
    final mutedColor = isDark
        ? const Color(0xFF9BB8B8)
        : const Color(0xFF788685);
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;

    return ListenableBuilder(
      listenable: FavoritesManager.instance,
      builder: (context, _) {
        final favorites = FavoritesManager.instance.items;

        return Scaffold(
          backgroundColor: scaffoldBg,
          appBar: AppBar(
            title: Text(
              'Favoritos',
              style: TextStyle(
                color: titleColor,
                fontWeight: FontWeight.w700,
                fontSize: 20,
              ),
            ),
            centerTitle: false,
            backgroundColor: surfaceBg,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            actions: [
              if (favorites.isNotEmpty)
                TextButton(
                  onPressed: () {
                    showDialog<void>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Limpar favoritos?'),
                        content: const Text(
                          'Todos os produtos salvos serão removidos da sua lista.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(dialogContext).pop(),
                            child: const Text('Cancelar'),
                          ),
                          FilledButton(
                            onPressed: () {
                              Navigator.of(dialogContext).pop();
                              FavoritesManager.instance.clear();
                            },
                            child: const Text('Limpar'),
                          ),
                        ],
                      ),
                    );
                  },
                  child: const Text(
                    'Limpar tudo',
                    style: TextStyle(color: Color(0xFFE46E4E)),
                  ),
                ),
              const SizedBox(width: 8),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(color: borderColor, height: 1),
            ),
          ),
          body: favorites.isEmpty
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
                            color: softGreenBg,
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Icon(
                            Icons.favorite_border_rounded,
                            size: 44,
                            color: accentGreen,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Nenhum favorito ainda',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: titleColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Toque no coração nos produtos para salvar ofertas locais e perguntar na loja quando quiser.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: mutedColor,
                            fontSize: 14,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                      child: Text(
                        '${favorites.length} ${favorites.length == 1 ? 'item salvo' : 'itens salvos'}',
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Expanded(
                      child: GridView.builder(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          8,
                          16,
                          MediaQuery.paddingOf(context).bottom + 24,
                        ),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 220,
                          mainAxisExtent: 340,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: favorites.length,
                        itemBuilder: (context, index) {
                          return ProductCard(product: favorites[index]);
                        },
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}
