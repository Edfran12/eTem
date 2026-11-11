import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class PromoBannerItem {
  const PromoBannerItem({
    required this.id,
    required this.badge,
    required this.title,
    required this.description,
    required this.icon,
    required this.gradientColors,
    required this.accentColor,
  });

  final String id;
  final String badge;
  final String title;
  final String description;
  final IconData icon;
  final List<Color> gradientColors;
  final Color accentColor;

  PromoBannerItem copyWith({
    String? badge,
    String? title,
    String? description,
    List<Color>? gradientColors,
    Color? accentColor,
  }) {
    return PromoBannerItem(
      id: id,
      badge: badge ?? this.badge,
      title: title ?? this.title,
      description: description ?? this.description,
      icon: icon,
      gradientColors: gradientColors ?? this.gradientColors,
      accentColor: accentColor ?? this.accentColor,
    );
  }
}

const promoBannerItems = [
  PromoBannerItem(
    id: 'local',
    badge: 'COMÉRCIO LOCAL',
    title: 'Apoie as lojas da sua cidade',
    description: 'Encontre perto e retire no mesmo dia sem esperar frete.',
    icon: Icons.storefront_rounded,
    gradientColors: [Color(0xFF173738), Color(0xFF1B4E48)],
    accentColor: AppColors.primaryGreen,
  ),
  PromoBannerItem(
    id: 'offers',
    badge: 'OFERTAS DA SEMANA',
    title: 'Até 30% OFF nas lojas do Centro',
    description: 'Calçados, roupas e acessórios com preços especiais.',
    icon: Icons.local_offer_rounded,
    gradientColors: [Color(0xFF0F5A47), Color(0xFF1A8C6E)],
    accentColor: Color(0xFFFFD166),
  ),
  PromoBannerItem(
    id: 'chat',
    badge: 'PRATICIDADE',
    title: 'Perguntou se tem? eTem!',
    description: 'Conecte-se direto com lojistas locais e tire dúvidas.',
    icon: Icons.chat_rounded,
    gradientColors: [Color(0xFF203A43), Color(0xFF2C5364)],
    accentColor: Color(0xFF4DE0B2),
  ),
];
