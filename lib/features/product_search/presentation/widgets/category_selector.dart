import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_colors.dart';
import '../product_search_styles.dart';

class CategorySelector extends StatelessWidget {
  const CategorySelector({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: const BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: Color(0xFFDCE6E2)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'EXPLORE POR CATEGORIA',
              style: TextStyle(
                color: productSearchMuted,
                fontSize: 9,
                letterSpacing: 1,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CategoryItem(
                  label: 'Todos',
                  asset: 'assets/categories/all.svg',
                  selected: selected == 'Todos',
                  onTap: () => onSelected('Todos'),
                ),
                _CategoryItem(
                  label: 'Moda',
                  asset: 'assets/categories/fashion.svg',
                  selected: selected == 'Moda',
                  onTap: () => onSelected('Moda'),
                ),
                _CategoryItem(
                  label: 'Casa',
                  asset: 'assets/categories/home.svg',
                  selected: selected == 'Casa',
                  onTap: () => onSelected('Casa'),
                ),
                _CategoryItem(
                  label: 'Eletrônicos',
                  asset: 'assets/categories/electronics.svg',
                  selected: selected == 'Eletrônicos',
                  onTap: () => onSelected('Eletrônicos'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryItem extends StatelessWidget {
  const _CategoryItem({
    required this.label,
    required this.asset,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String asset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (label) {
      'Todos' => const Color(0xFF25A879),
      'Moda' => const Color(0xFFE58B4B),
      'Casa' => const Color(0xFFE0B34D),
      _ => const Color(0xFF7771C8),
    };

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected
                        ? color.withValues(alpha: 0.08)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: selected ? color : productSearchBorder,
                    ),
                  ),
                  child: SvgPicture.asset(
                    asset,
                    width: 27,
                    height: 27,
                    semanticsLabel: '$label, categoria',
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? color : AppColors.darkPetrol,
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
