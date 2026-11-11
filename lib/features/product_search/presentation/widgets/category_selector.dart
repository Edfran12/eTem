import 'package:flutter/material.dart';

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
          const SizedBox(height: 10),
          SizedBox(
            height: 38,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              children: [
                _CategoryChip(
                  label: 'Todos',
                  icon: Icons.grid_view_rounded,
                  selected: selected == 'Todos',
                  onTap: () => onSelected('Todos'),
                ),
                _CategoryChip(
                  label: 'Moda',
                  icon: Icons.checkroom_outlined,
                  selected: selected == 'Moda',
                  onTap: () => onSelected('Moda'),
                ),
                _CategoryChip(
                  label: 'Casa',
                  icon: Icons.home_outlined,
                  selected: selected == 'Casa',
                  onTap: () => onSelected('Casa'),
                ),
                _CategoryChip(
                  label: 'Eletrônicos',
                  icon: Icons.headphones_outlined,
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

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => onTap(),
        avatar: Icon(
          icon,
          size: 15,
          color: selected ? const Color(0xFF138B69) : productSearchMuted,
        ),
        label: Text(label),
        labelStyle: TextStyle(
          color: selected ? const Color(0xFF138B69) : AppColors.darkPetrol,
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
        backgroundColor: Colors.white,
        selectedColor: const Color(0xFFE5F8F0),
        side: BorderSide(
          color: selected ? const Color(0xFFBDEBD6) : productSearchBorder,
        ),
        shape: const StadiumBorder(),
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 5),
      ),
    );
  }
}
