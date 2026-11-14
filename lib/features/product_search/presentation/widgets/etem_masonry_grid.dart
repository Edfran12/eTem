import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class EtemMasonryGrid extends StatelessWidget {
  const EtemMasonryGrid({
    super.key,
    required this.onTapProduct,
  });

  final ValueChanged<String> onTapProduct;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // COLUNA ESQUERDA
          Expanded(
            child: Column(
              children: [
                // 1. Card Flash Oferta Relâmpago / Menor Preço Hoje
                _FlashOfferCard(
                  onTap: () => onTapProduct('Fone TWS Pro ANC'),
                ),
                const SizedBox(height: 14),

                // 2. Card Caixa Som Portátil
                _ProductGridCard(
                  title: 'Caixa Som Portátil Mini Bluetooth',
                  storesInfo: 'Em 4 lojas • 410m',
                  price: 'R\$ 89,90',
                  badgeText: '-30%',
                  badgeColor: AppColors.coral,
                  progressPercent: 0.45,
                  rating: 4.8,
                  reviewsCount: 38,
                  icon: Icons.speaker_rounded,
                  imageBgColor: AppColors.slateLight,
                  onTap: () => onTapProduct('Caixa Som Portátil Mini Bluetooth'),
                ),
              ],
            ),
          ),

          const SizedBox(width: 14),

          // COLUNA DIREITA
          Expanded(
            child: Column(
              children: [
                // 1. Card Mouse Gamer Sem Fio
                _ProductGridCard(
                  title: 'Mouse Gamer Sem Fio 12000 DPI',
                  storesInfo: 'Em 6 lojas • 290m',
                  price: 'R\$ 108,00',
                  badgeText: '-45%',
                  badgeColor: AppColors.coral,
                  progressPercent: 0.62,
                  rating: 4.9,
                  reviewsCount: 54,
                  icon: Icons.mouse_rounded,
                  imageBgColor: AppColors.slateCard,
                  onTap: () => onTapProduct('Mouse Gamer Sem Fio 12000 DPI'),
                ),
                const SizedBox(height: 14),

                // 2. Card Smartwatch Fit Pro
                _ProductGridCard(
                  title: 'Smartwatch Fit Pro AMOLED',
                  storesInfo: 'TechCenter • 450m',
                  storesHighlight: true,
                  price: 'R\$ 260,00',
                  badgeText: 'Só 2 lojas!',
                  badgeColor: AppColors.darkTeal,
                  progressPercent: 0.85,
                  rating: 4.7,
                  reviewsCount: 29,
                  icon: Icons.watch_rounded,
                  imageBgColor: AppColors.softMint,
                  onTap: () => onTapProduct('Smartwatch Fit Pro AMOLED'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FlashOfferCard extends StatelessWidget {
  const _FlashOfferCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: AppColors.diffuseShadow,
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            children: [
              // Cabeçalho Coral -> Laranja
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.coral, AppColors.orange],
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Menor Preço Hoje',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Cronômetro em Caixinhas Brancas
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _timerBox('0'),
                        const SizedBox(width: 2),
                        _timerBox('6'),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 2),
                          child: Text(
                            ':',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        _timerBox('3'),
                        const SizedBox(width: 2),
                        _timerBox('8'),
                      ],
                    ),
                  ],
                ),
              ),

              // Conteúdo do Card
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    // Imagem / Ícone em Fundo Soft Mint
                    Container(
                      height: 86,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.softMint,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.headphones_rounded,
                        color: AppColors.darkTeal,
                        size: 42,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Fone TWS Pro ANC',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Em 5 lojas • 320m',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Barra de Progresso
                    Container(
                      height: 6,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: 0.72,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.primaryGreen,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'R\$ 119,90',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: AppColors.darkTeal,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _timerBox(String char) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        char,
        style: const TextStyle(
          color: AppColors.coral,
          fontWeight: FontWeight.w900,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _ProductGridCard extends StatelessWidget {
  const _ProductGridCard({
    required this.title,
    required this.storesInfo,
    required this.price,
    required this.badgeText,
    required this.badgeColor,
    required this.progressPercent,
    required this.rating,
    required this.reviewsCount,
    required this.icon,
    required this.imageBgColor,
    required this.onTap,
    this.storesHighlight = false,
  });

  final String title;
  final String storesInfo;
  final String price;
  final String badgeText;
  final Color badgeColor;
  final double progressPercent;
  final double rating;
  final int reviewsCount;
  final IconData icon;
  final Color imageBgColor;
  final VoidCallback onTap;
  final bool storesHighlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: AppColors.diffuseShadow,
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Espaço da Imagem com Badge Flutuante
                Stack(
                  children: [
                    Container(
                      height: 104,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: imageBgColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        icon,
                        color: AppColors.darkTeal,
                        size: 42,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badgeText,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Título em até 2 linhas
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),

                // Lojas e Distância
                Text(
                  storesInfo,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: storesHighlight ? FontWeight.w800 : FontWeight.w500,
                    color: storesHighlight ? AppColors.primaryGreen : AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 6),

                // Barra de Progresso
                Container(
                  height: 5,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progressPercent,
                    child: Container(
                      decoration: BoxDecoration(
                        color: storesHighlight ? AppColors.primaryGreen : const Color(0xFF94A3B8),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Preço em destaque
                Text(
                  price,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primaryGreen,
                  ),
                ),
                const SizedBox(height: 4),

                // Avaliação em Estrelas + Contagem
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '★★★★☆',
                      style: TextStyle(
                        color: AppColors.primaryGreen,
                        fontSize: 11,
                        letterSpacing: -1,
                      ),
                    ),
                    Text(
                      '($reviewsCount)',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

