import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class EtemTabsAndFilterBar extends StatelessWidget {
  const EtemTabsAndFilterBar({
    super.key,
    required this.selectedTabIndex,
    required this.onTabSelected,
    required this.currentSortLabel,
    required this.onCycleSort,
    required this.onOpenFilters,
  });

  final int selectedTabIndex;
  final ValueChanged<int> onTabSelected;
  final String currentSortLabel;
  final VoidCallback onCycleSort;
  final VoidCallback onOpenFilters;

  static const _tabs = ['Explorar', 'Perto de Mim', 'Lojas'];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Abas com indicador sublinhado arredondado em #15B976
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1.5),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(_tabs.length, (index) {
              final isSelected = selectedTabIndex == index;
              return Expanded(
                child: InkWell(
                  onTap: () => onTabSelected(index),
                  splashColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8, top: 4),
                          child: Text(
                            _tabs[index],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                              color: isSelected ? AppColors.primaryGreen : AppColors.textMuted,
                            ),
                          ),
                        ),
                        Container(
                          height: 3,
                          width: 44,
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.primaryGreen : Colors.transparent,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),

        const SizedBox(height: 12),

        // Barra de Ordenação + Botão de Filtros
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Ordenar
              Flexible(
                child: InkWell(
                  onTap: onCycleSort,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Ordenar: ',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                        Flexible(
                          child: Text(
                            currentSortLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Botão de Filtros
              InkWell(
                onTap: onOpenFilters,
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                  child: Row(
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 16,
                        color: AppColors.darkTeal,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Filtros',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.darkTeal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

