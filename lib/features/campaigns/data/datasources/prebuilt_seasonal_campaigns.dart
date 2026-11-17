import 'package:flutter/material.dart';

import '../../domain/entities/campaign.dart';

/// Campanhas sazonais e temáticas previamente criadas para o eTem.
/// Prontas para ativação a qualquer momento ou automação por período do ano.
class PrebuiltSeasonalCampaigns {
  static const Campaign verao = Campaign(
    id: 'campaign-verao',
    title: 'Verão',
    subtitle: 'Sol, lazer e estilo',
    description: 'Moda praia, ventiladores, protetores, caixas térmicas e produtos para aproveitar o calor.',
    tag: 'Temporada de Verão',
    headline: 'Verão é tempo de aproveitar!',
    actionLabel: 'Confira as ofertas',
    sectionTitle: 'Ofertas de Verão',
    calloutMessage: 'Chegou o Verão! Aproveite o sol com os melhores preços locais.',
    iconEmoji: '☀️',
    iconData: Icons.wb_sunny_rounded,
    accentColor: Color(0xFFF59E0B),
    backgroundColor: Color(0xFFE8F7F0),
    bannerImageUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=1200&q=80',
    cardImageUrl: 'https://images.unsplash.com/photo-1520250497591-112f2f40a3f4?auto=format&fit=crop&w=600&q=80',
    relatedCategories: ['Moda Praia', 'Lazer', 'Ventilação', 'Beleza'],
    participantStoreNames: ['Vitrine Calçados', 'Moda & Companhia', 'Eletrônicos Feira'],
    displayOrder: 1,
  );

  static const Campaign inverno = Campaign(
    id: 'campaign-inverno',
    title: 'Inverno',
    subtitle: 'Conforto e calor',
    description: 'Casacos, cobertores, aquecedores, calçados e produtos de conforto para os dias frios.',
    tag: 'Temporada de Inverno',
    headline: 'Inverno com mais conforto!',
    actionLabel: 'Confira as ofertas',
    sectionTitle: 'Ofertas de Inverno',
    calloutMessage: 'O frio chegou! Aqueça seu lar com ofertas selecionadas.',
    iconEmoji: '❄️',
    iconData: Icons.ac_unit_rounded,
    accentColor: Color(0xFF0284C7),
    backgroundColor: Color(0xFFEAF2FC),
    bannerImageUrl: 'https://images.unsplash.com/photo-1483921020237-2ff51e8e4b22?auto=format&fit=crop&w=1200&q=80',
    cardImageUrl: 'https://images.unsplash.com/photo-1544816155-12df9643f363?auto=format&fit=crop&w=600&q=80',
    relatedCategories: ['Moda Inverno', 'Aquecimento', 'Casa Conforto', 'Utilidades'],
    participantStoreNames: ['Moda & Companhia', 'Conforto Lar', 'Central Móveis'],
    displayOrder: 2,
  );

  static const Campaign natal = Campaign(
    id: 'campaign-natal',
    title: 'Natal',
    subtitle: 'Presentes especiais',
    description: 'Presentes, brinquedos, decoração natalina, eletrônicos e looks de fim de ano.',
    tag: 'Natal e Fim de Ano',
    headline: 'Natal: presentes que encantam!',
    actionLabel: 'Ver presentes',
    sectionTitle: 'Presentes de Natal',
    calloutMessage: 'Chegou o Natal! Confira os destaques abaixo.',
    iconEmoji: '🎁',
    iconData: Icons.card_giftcard_rounded,
    accentColor: Color(0xFFE11D48),
    backgroundColor: Color(0xFFFDECEE),
    bannerImageUrl: 'https://images.unsplash.com/photo-1543589077-47d81606c1bf?auto=format&fit=crop&w=1200&q=80',
    cardImageUrl: 'https://images.unsplash.com/photo-1512389142860-9c449e58a543?auto=format&fit=crop&w=600&q=80',
    relatedCategories: ['Presentes', 'Decoração', 'Brinquedos', 'Tecnologia'],
    participantStoreNames: ['Eletrônicos Feira', 'Vitrine Calçados', 'Presentes & Cia'],
    displayOrder: 3,
  );

  static const Campaign conscienciaNegra = Campaign(
    id: 'campaign-consciencia-negra',
    title: 'Consciência Negra',
    subtitle: 'Valorize o que é nosso!',
    description: 'Compre de empreendedores locais e celebre a nossa cultura e raízes afro-brasileiras.',
    tag: 'Consciência Negra',
    headline: 'Valorize o que é nosso!',
    actionLabel: 'Explorar a campanha',
    sectionTitle: 'Empreendedores Locais',
    calloutMessage: 'Mês da Consciência Negra: celebre e compre de comerciantes locais.',
    iconEmoji: '✨',
    iconData: Icons.star_rounded,
    accentColor: Color(0xFF00A86B),
    backgroundColor: Color(0xFFE8F7F0),
    bannerImageUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=1200&q=80',
    cardImageUrl: 'https://images.unsplash.com/photo-1531746020798-e6953c6e8e04?auto=format&fit=crop&w=600&q=80',
    relatedCategories: ['Moda & Estilo', 'Beleza Afro', 'Artesanato', 'Cultura'],
    participantStoreNames: ['Vitrine Calçados', 'Moda & Companhia', 'Artesanato Feirense'],
    displayOrder: 0,
  );

  static List<Campaign> get seasonalList => [verao, inverno, natal];

  static List<Campaign> get all => [conscienciaNegra, verao, inverno, natal];
}

