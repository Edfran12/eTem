import 'package:flutter/material.dart';

import '../../domain/entities/campaign.dart';

/// Campanhas sazonais e temáticas previamente criadas para o eTem.
/// Prontas para ativação a qualquer momento ou automação por período do ano.
class PrebuiltSeasonalCampaigns {
  static const Campaign verao = Campaign(
    id: 'campaign-verao',
    title: 'Verão',
    subtitle: 'Sol, lazer e estilo',
    description: 'Moda praia, ventiladores, protetores solares, caixas térmicas, bebidas e lazer para os dias quentes.',
    tag: 'Temporada de Verão',
    headline: 'Verão é tempo de aproveitar!',
    actionLabel: 'Explorar campanha',
    sectionTitle: 'Ofertas de Verão',
    calloutMessage:
        'Chegou o Verão! Aproveite o sol com os melhores preços locais.',
    iconEmoji: '☀️',
    iconData: Icons.wb_sunny_rounded,
    accentColor: Color(0xFF0284C7),
    backgroundColor: Color(0xFFEAF2FC),
    bannerImageUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=1200&q=80',
    cardImageUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=600&q=80',
    bannerImageLayout: CampaignImageLayout.full,
    cardImageLayout: CampaignImageLayout.full,
    relatedCategories: [
      'Moda Praia',
      'Lazer',
      'Ventilação',
      'Beleza',
      'Bebidas & Lazer',
    ],
    participantStoreNames: [
      'Vitrine Calçados',
      'Moda & Companhia',
      'Eletrônicos Feira',
    ],
    collectionType: CollectionType.thematic,
    showInHeroCarousel: false,
    displayOrder: 2,
  );

  static const Campaign inverno = Campaign(
    id: 'campaign-inverno',
    title: 'Inverno',
    subtitle: 'Conforto em cada detalhe',
    description: 'Casacos, cobertores, aquecedores, calçados e produtos de aconchego para os dias frios.',
    tag: 'Temporada de Inverno',
    headline: 'Inverno com mais conforto!',
    actionLabel: 'Explorar campanha',
    sectionTitle: 'Ofertas de Inverno',
    calloutMessage: 'O frio chegou! Aqueça seu lar com ofertas selecionadas.',
    iconEmoji: '❄️',
    iconData: Icons.ac_unit_rounded,
    accentColor: Color(0xFF0284C7),
    backgroundColor: Color(0xFFEAF2FC),
    bannerImageUrl: 'https://images.unsplash.com/photo-1483921020237-2ff51e8e4b22?auto=format&fit=crop&w=1200&q=80',
    cardImageUrl: 'https://images.unsplash.com/photo-1576871337632-b9aef4c17ab9?auto=format&fit=crop&w=600&q=80',
    bannerImageLayout: CampaignImageLayout.full,
    cardImageLayout: CampaignImageLayout.full,
    relatedCategories: [
      'Moda Inverno',
      'Aquecimento',
      'Casa & Conforto',
      'Utilidades',
      'Calçados',
    ],
    participantStoreNames: [
      'Moda & Companhia',
      'Conforto Lar',
      'Central Móveis',
    ],
    collectionType: CollectionType.thematic,
    showInHeroCarousel: false,
    displayOrder: 3,
  );

  static const Campaign natal = Campaign(
    id: 'campaign-natal',
    title: 'Natal',
    subtitle: 'Presentes especiais',
    description: 'Presentes, brinquedos, decoração natalina, eletrônicos e produtos especiais de fim de ano.',
    tag: 'Temporada de Natal',
    headline: 'Natal: presentes que encantam!',
    actionLabel: 'Explorar campanha',
    sectionTitle: 'Presentes de Natal',
    calloutMessage: 'Chegou o Natal! Confira os destaques abaixo.',
    iconEmoji: '🎁',
    iconData: Icons.card_giftcard_rounded,
    accentColor: Color(0xFFE11D48),
    backgroundColor: Color(0xFFFFF4D6),
    bannerImageUrl: 'https://images.unsplash.com/photo-1543589077-47d81606c1bf?auto=format&fit=crop&w=1200&q=80',
    cardImageUrl: 'https://images.unsplash.com/photo-1512389142860-9c449e58a543?auto=format&fit=crop&w=600&q=80',
    bannerImageLayout: CampaignImageLayout.full,
    cardImageLayout: CampaignImageLayout.full,
    relatedCategories: [
      'Presentes',
      'Decoração',
      'Brinquedos',
      'Tecnologia',
      'Eletrônicos',
    ],
    participantStoreNames: [
      'Eletrônicos Feira',
      'Vitrine Calçados',
      'Presentes & Cia',
    ],
    collectionType: CollectionType.thematic,
    showInHeroCarousel: true,
    displayOrder: 1,
  );

  static const Campaign conscienciaNegra = Campaign(
    id: 'campaign-consciencia-negra',
    title: 'Consciência Negra',
    subtitle: 'Celebre a cultura, aproveite as ofertas!',
    description: 'Celebre a cultura, aproveite as ofertas!',
    tag: 'Temporada Especial',
    headline: 'Consciência Negra',
    actionLabel: 'Explorar campanha',
    sectionTitle: 'Empreendedores Locais',
    calloutMessage: 'Consciência Negra é resistência, cultura e fortalecimento do nosso povo.',
    iconEmoji: '✨',
    iconData: Icons.star_rounded,
    accentColor: Color(0xFF00E68A),
    backgroundColor: Color(0xFFFFF1D6),
    bannerImageUrl: 'assets/campaigns/consciencia_negra_banner.jpg',
    cardImageUrl: 'assets/campaigns/consciencia_negra_banner.jpg',
    bannerImageLayout: CampaignImageLayout.full,
    cardImageLayout: CampaignImageLayout.full,
    relatedCategories: [
      'Moda & Estilo',
      'Beleza Afro',
      'Artesanato',
      'Cultura',
    ],
    participantStoreNames: [
      'Raízes Afro Moda',
      'Ateliê Quilombo Urbano',
      'Beleza Ancestral Studio',
      'Artesanato Feirense',
    ],
    collectionType: CollectionType.thematic,
    showInHeroCarousel: true,
    displayOrder: 0,
  );

  static List<Campaign> get seasonalList => [verao, inverno, natal];

  static List<Campaign> get all => [conscienciaNegra, verao, inverno, natal];
}
