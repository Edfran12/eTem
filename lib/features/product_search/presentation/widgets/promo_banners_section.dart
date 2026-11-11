import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class PromoBannersSection extends StatelessWidget {
  const PromoBannersSection({super.key});

  static const _banners = [
    _BannerItem(
      badge: 'COMÉRCIO LOCAL',
      title: 'Apoie as lojas da sua cidade',
      description: 'Encontre perto e retire no mesmo dia sem esperar frete.',
      icon: Icons.storefront_rounded,
      gradientColors: [Color(0xFF173738), Color(0xFF1B4E48)],
      accentColor: AppColors.primaryGreen,
    ),
    _BannerItem(
      badge: 'OFERTAS DA SEMANA',
      title: 'Até 30% OFF nas lojas do Centro',
      description: 'Calçados, roupas e acessórios com preços especiais.',
      icon: Icons.local_offer_rounded,
      gradientColors: [Color(0xFF0F5A47), Color(0xFF1A8C6E)],
      accentColor: Color(0xFFFFD166),
    ),
    _BannerItem(
      badge: 'PRATICIDADE',
      title: 'Perguntou se tem? eTem!',
      description: 'Conecte-se direto com lojistas locais e tire dúvidas.',
      icon: Icons.chat_rounded,
      gradientColors: [Color(0xFF203A43), Color(0xFF2C5364)],
      accentColor: Color(0xFF4DE0B2),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 130,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: _banners.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final banner = _banners[index];
              return Container(
                width: 290,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: banner.gradientColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14173738),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: banner.accentColor.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              banner.badge,
                              style: TextStyle(
                                color: banner.accentColor,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            banner.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            banner.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 11,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        banner.icon,
                        color: banner.accentColor,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BannerItem {
  const _BannerItem({
    required this.badge,
    required this.title,
    required this.description,
    required this.icon,
    required this.gradientColors,
    required this.accentColor,
  });

  final String badge;
  final String title;
  final String description;
  final IconData icon;
  final List<Color> gradientColors;
  final Color accentColor;
}

