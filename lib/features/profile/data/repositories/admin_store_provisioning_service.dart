import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../authentication/data/auth_gateway.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../../sponsors/data/repositories/sponsor_repository.dart';
import '../../../sponsors/domain/entities/sponsor.dart';
import '../../domain/entities/store_account_profile.dart';
import 'store_repository.dart';

/// Modelo de produto pronto para publicação em lote pelo administrador.
class AdminCatalogProductTemplate {
  const AdminCatalogProductTemplate({
    required this.name,
    required this.category,
    required this.description,
    required this.price,
    required this.oldPrice,
    required this.discount,
    required this.imageUrl,
  });

  final String name;
  final String category;
  final String description;
  final String price;
  final String oldPrice;
  final int discount;
  final String imageUrl;

  Product toProduct({
    required String ownerUid,
    required StoreAccountProfile store,
    int sortOrder = 0,
  }) => Product(
    ownerUid: ownerUid,
    name: name,
    store: store.name,
    category: category,
    neighborhood: store.neighborhood,
    distanceInKm: 0,
    hasDistance: store.latitude != null && store.longitude != null,
    oldPrice: oldPrice,
    price: price,
    discount: discount,
    city: store.city.isEmpty ? 'Feira de Santana' : store.city,
    description: description,
    imageUrl: imageUrl,
    storePhone: store.phone,
    storeAddress: store.address,
    storePostalCode: store.postalCode,
    storeLatitude: store.latitude,
    storeLongitude: store.longitude,
    storeDescription: store.description,
    storeStory: store.storeStory,
    storeLogoUrl: store.logoUrl,
    storeCoverPhotoUrl: store.coverPhotoUrl,
    storeImageKind: store.imageKind,
    storePrimaryColorValue: store.primaryColorValue,
    storeSecondaryColorValue: store.secondaryColorValue,
    storeBannerTitle: store.bannerTitle,
    storeBannerDescription: store.bannerDescription,
    storeCategoryOrder: store.categoryOrder,
    storeFeaturedProductIds: store.featuredProductIds,
    storeDirectorName1: store.directorName1,
    storeDirectorRole1: store.directorRole1,
    storeDirectorPhotoUrl1: store.directorPhotoUrl1,
    storeDirectorName2: store.directorName2,
    storeDirectorRole2: store.directorRole2,
    storeDirectorPhotoUrl2: store.directorPhotoUrl2,
    storePromoCardTitle1: store.promoCardTitle1,
    storePromoCardDescription1: store.promoCardDescription1,
    storePromoCardBadge1: store.promoCardBadge1,
    storePromoCardPhotoUrl1: store.promoCardPhotoUrl1,
    storePromoCardTitle2: store.promoCardTitle2,
    storePromoCardDescription2: store.promoCardDescription2,
    storePromoCardBadge2: store.promoCardBadge2,
    storePromoCardPhotoUrl2: store.promoCardPhotoUrl2,
    storeRating: store.rating,
    storeReviewCount: store.reviewCount,
    published: true,
    sortOrder: sortOrder,
  );
}

/// Segmento pré-configurado para criação rápida de catálogo de lojas.
class AdminCatalogSegment {
  const AdminCatalogSegment({
    required this.id,
    required this.label,
    required this.defaultCategoryOrder,
    required this.products,
  });

  final String id;
  final String label;
  final List<String> defaultCategoryOrder;
  final List<AdminCatalogProductTemplate> products;
}

/// Catálogos prontos por segmento para evitar cadastro manual item a item.
abstract final class AdminCatalogTemplates {
  static const List<AdminCatalogSegment> segments = [
    AdminCatalogSegment(
      id: 'moda',
      label: 'Moda & Calçados',
      defaultCategoryOrder: ['Moda', 'Calçados', 'Acessórios'],
      products: [
        AdminCatalogProductTemplate(
          name: 'Vestido Midi Linho Floral',
          category: 'Moda',
          description:
              'Modelagem leve em linho respirável para uso diário e eventos em Feira de Santana.',
          oldPrice: 'R\$ 189,90',
          price: 'R\$ 139,90',
          discount: 26,
          imageUrl:
              'https://images.unsplash.com/photo-1595777457583-95e059d581b8?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Camisa Social Slim Algodão',
          category: 'Moda',
          description:
              'Corte moderno com tecido macio de fácil passadoria e acabamento reforçado.',
          oldPrice: 'R\$ 149,90',
          price: 'R\$ 109,90',
          discount: 27,
          imageUrl:
              'https://images.unsplash.com/photo-1602810318383-e386cc2a3ccf?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Jaqueta Jeans Clássica Indigo',
          category: 'Moda',
          description:
              'Brim encorpado com lavagem média e bolsos funcionais frontais.',
          oldPrice: 'R\$ 229,90',
          price: 'R\$ 179,90',
          discount: 22,
          imageUrl:
              'https://images.unsplash.com/photo-1551537482-f2075a1d41f2?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Bolsa Tiracolo Estruturada',
          category: 'Acessórios',
          description:
              'Alça regulável, divisória interna com zíper e acabamento resistente.',
          oldPrice: 'R\$ 169,90',
          price: 'R\$ 124,90',
          discount: 26,
          imageUrl:
              'https://images.unsplash.com/photo-1584917865442-de89df76afd3?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Sandália Conforto Salto Bloco',
          category: 'Calçados',
          description:
              'Palmilha acolchoada e solado antiderrapante para o dia inteiro.',
          oldPrice: 'R\$ 159,90',
          price: 'R\$ 119,90',
          discount: 25,
          imageUrl:
              'https://images.unsplash.com/photo-1543163521-1bf539c55dd2?auto=format&fit=crop&w=600&q=80',
        ),
      ],
    ),
    AdminCatalogSegment(
      id: 'eletronicos',
      label: 'Eletrônicos & Tech',
      defaultCategoryOrder: ['Eletrônicos', 'Áudio', 'Acessórios'],
      products: [
        AdminCatalogProductTemplate(
          name: 'Fone Bluetooth TWS Pro',
          category: 'Eletrônicos',
          description:
              'Cancelamento de ruído ativo, estojo USB-C e até 24h de autonomia total.',
          oldPrice: 'R\$ 199,90',
          price: 'R\$ 139,90',
          discount: 30,
          imageUrl:
              'https://images.unsplash.com/photo-1590658268037-6bf12165a8df?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Smartwatch Amoled Fit',
          category: 'Eletrônicos',
          description:
              'Monitor cardíaco, notificações no pulso e resistência à água IP68.',
          oldPrice: 'R\$ 349,90',
          price: 'R\$ 259,90',
          discount: 26,
          imageUrl:
              'https://images.unsplash.com/photo-1523275335684-37898b6baf30?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Caixa de Som Portátil 20W',
          category: 'Áudio',
          description:
              'Graves reforçados, Bluetooth 5.3 e alça para levar em qualquer lugar.',
          oldPrice: 'R\$ 229,90',
          price: 'R\$ 169,90',
          discount: 26,
          imageUrl:
              'https://images.unsplash.com/photo-1608043152269-423dbba4e7e1?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Carregador Turbo USB-C 30W',
          category: 'Acessórios',
          description:
              'Carregamento rápido Power Delivery compatível com Android e iPhone.',
          oldPrice: 'R\$ 89,90',
          price: 'R\$ 59,90',
          discount: 33,
          imageUrl:
              'https://images.unsplash.com/photo-1583863788434-e58a36330cf0?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Mouse Sem Fio Ergonômico',
          category: 'Eletrônicos',
          description:
              'Sensor óptico silencioso, DPI ajustável e bateria de longa duração.',
          oldPrice: 'R\$ 99,90',
          price: 'R\$ 69,90',
          discount: 30,
          imageUrl:
              'https://images.unsplash.com/photo-1527864550417-7fd91fc51a46?auto=format&fit=crop&w=600&q=80',
        ),
      ],
    ),
    AdminCatalogSegment(
      id: 'casa',
      label: 'Casa & Cozinha',
      defaultCategoryOrder: ['Casa', 'Cozinha', 'Iluminação'],
      products: [
        AdminCatalogProductTemplate(
          name: 'Cafeteira Elétrica Inox 18 Xícaras',
          category: 'Casa',
          description:
              'Jarra resistente, filtro permanente lavável e placa aquecedora.',
          oldPrice: 'R\$ 219,00',
          price: 'R\$ 159,90',
          discount: 27,
          imageUrl:
              'https://images.unsplash.com/photo-1517668808822-9ebb02f2a0e6?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Jogo de Panelas Antiaderente 5 Peças',
          category: 'Cozinha',
          description:
              'Revestimento cerâmico que não gruda, tampas de vidro e cabos antitérmicos.',
          oldPrice: 'R\$ 399,00',
          price: 'R\$ 299,90',
          discount: 25,
          imageUrl:
              'https://images.unsplash.com/photo-1556909114-f6e7ad7d3136?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Liquidificador Turbo 900W Copo 2,2L',
          category: 'Cozinha',
          description:
              'Lâminas em aço inox serrilhadas e 4 velocidades mais função pulsar.',
          oldPrice: 'R\$ 199,90',
          price: 'R\$ 149,90',
          discount: 25,
          imageUrl:
              'https://images.unsplash.com/photo-1585515320310-259814833e62?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Jogo de Cama Casal Percal 4 Peças',
          category: 'Casa',
          description:
              'Toque macio 200 fios com elástico no lençol de baixo e duas fronhas.',
          oldPrice: 'R\$ 189,90',
          price: 'R\$ 139,90',
          discount: 26,
          imageUrl:
              'https://images.unsplash.com/photo-1616627561839-074385245ff6?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Luminária de Mesa LED Touch',
          category: 'Iluminação',
          description:
              'Haste articulada com 3 temperaturas de cor para estudo ou escritório.',
          oldPrice: 'R\$ 119,90',
          price: 'R\$ 84,90',
          discount: 29,
          imageUrl:
              'https://images.unsplash.com/photo-1507473885765-e6ed057f782c?auto=format&fit=crop&w=600&q=80',
        ),
      ],
    ),
    AdminCatalogSegment(
      id: 'farmacia',
      label: 'Farmácia & Beleza',
      defaultCategoryOrder: ['Farmácia', 'Skincare', 'Perfumaria'],
      products: [
        AdminCatalogProductTemplate(
          name: 'Protetor Solar Facial FPS 70 Toque Seco',
          category: 'Farmácia',
          description:
              'Controle de oleosidade 12h com proteção UVA/UVB e rápida absorção.',
          oldPrice: 'R\$ 89,90',
          price: 'R\$ 64,90',
          discount: 28,
          imageUrl:
              'https://images.unsplash.com/photo-1556228720-195a672e8a03?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Sérum Facial Vitamina C + Ácido Hialurônico',
          category: 'Skincare',
          description:
              'Ilumina, hidrata profundamente e ajuda a uniformizar o tom da pele.',
          oldPrice: 'R\$ 109,90',
          price: 'R\$ 79,90',
          discount: 27,
          imageUrl:
              'https://images.unsplash.com/photo-1620916566398-39f1143ab7be?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Deo Colônia Fresh Cítrico 100ml',
          category: 'Perfumaria',
          description:
              'Fragrância marcante e refrescante com fixação prolongada.',
          oldPrice: 'R\$ 149,90',
          price: 'R\$ 109,90',
          discount: 27,
          imageUrl:
              'https://images.unsplash.com/photo-1594035910387-fea47794261f?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Multivitamínico Imunidade 60 Cápsulas',
          category: 'Farmácia',
          description:
              'Complexo com vitaminas C, D3, Zinco e Selênio para energia diária.',
          oldPrice: 'R\$ 69,90',
          price: 'R\$ 49,90',
          discount: 29,
          imageUrl:
              'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Kit Hidratante Corporal + Sabonete Líquido',
          category: 'Skincare',
          description:
              'Nutrição intensiva com manteiga de karité e fragrância suave.',
          oldPrice: 'R\$ 79,90',
          price: 'R\$ 54,90',
          discount: 31,
          imageUrl:
              'https://images.unsplash.com/photo-1576602976047-174e57a47881?auto=format&fit=crop&w=800&q=80',
        ),
      ],
    ),
    AdminCatalogSegment(
      id: 'mercado',
      label: 'Mercado & Alimentos',
      defaultCategoryOrder: ['Mercado', 'Bebidas', 'Mercearia'],
      products: [
        AdminCatalogProductTemplate(
          name: 'Café Gourmet Torrado e Moído 500g',
          category: 'Mercado',
          description:
              'Grãos 100% arábica com torra média equilibrada e aroma intenso.',
          oldPrice: 'R\$ 34,90',
          price: 'R\$ 26,90',
          discount: 23,
          imageUrl:
              'https://images.unsplash.com/photo-1559056199-641a0ac8b55e?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Azeite Extra Virgem Português 500ml',
          category: 'Mercearia',
          description:
              'Primeira prensagem a frio com acidez máxima de 0,3% em vidro escuro.',
          oldPrice: 'R\$ 54,90',
          price: 'R\$ 42,90',
          discount: 22,
          imageUrl:
              'https://images.unsplash.com/photo-1474979266404-7eaacbcd87c5?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Chá Verde e Hortelã Natural Caixa 30 Sachês',
          category: 'Bebidas',
          description:
              'Seleção aromática sem conservantes para infusão quente ou gelada.',
          oldPrice: 'R\$ 22,90',
          price: 'R\$ 16,90',
          discount: 26,
          imageUrl:
              'https://images.unsplash.com/photo-1564890369478-c89ca6d9cde9?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Arroz Integral Tipo 1 Pacote 5kg',
          category: 'Mercado',
          description:
              'Grãos soltinhos ricos em fibras e vitaminas para a rotina da família.',
          oldPrice: 'R\$ 38,90',
          price: 'R\$ 29,90',
          discount: 23,
          imageUrl:
              'https://images.unsplash.com/photo-1586201375761-83865001e31c?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Kit Pães Artesanais Fermentação Natural',
          category: 'Mercado',
          description:
              'Fornada fresca com casca crocante e miolo macio sem aditivos.',
          oldPrice: 'R\$ 29,90',
          price: 'R\$ 21,90',
          discount: 27,
          imageUrl:
              'https://images.unsplash.com/photo-1517686469429-8bdb88b9f907?auto=format&fit=crop&w=600&q=80',
        ),
      ],
    ),
    AdminCatalogSegment(
      id: 'esportes',
      label: 'Esportes & Calçados',
      defaultCategoryOrder: ['tenis', 'Esportes', 'Moda'],
      products: [
        AdminCatalogProductTemplate(
          name: 'Tênis Runner Performance Amortecimento',
          category: 'tenis',
          description:
              'Cabedal respirável e entressola em espuma responsiva para corrida ou dia a dia.',
          oldPrice: 'R\$ 449,90',
          price: 'R\$ 329,90',
          discount: 27,
          imageUrl:
              'https://images.unsplash.com/photo-1542291026-7eec264c27ff?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Camiseta Dry-Fit Treino Essencial',
          category: 'Esportes',
          description:
              'Tecido leve com secagem rápida e proteção UV para treinos ao ar livre.',
          oldPrice: 'R\$ 119,90',
          price: 'R\$ 89,90',
          discount: 25,
          imageUrl:
              'https://images.unsplash.com/photo-1521572163474-6864f9cf17ab?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Mochila Esportiva Impermeável 24L',
          category: 'Esportes',
          description:
              'Compartimento ventilado para tênis, alças acolchoadas e bolsos laterais.',
          oldPrice: 'R\$ 219,90',
          price: 'R\$ 159,90',
          discount: 27,
          imageUrl:
              'https://images.unsplash.com/photo-1553062407-98eeb64c6a62?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Boné Esportivo Aba Curva Respirável',
          category: 'Esportes',
          description:
              'Painéis perfurados a laser e fecho traseiro com ajuste preciso.',
          oldPrice: 'R\$ 99,90',
          price: 'R\$ 69,90',
          discount: 30,
          imageUrl:
              'https://images.unsplash.com/photo-1588850561407-ed78c282e89b?auto=format&fit=crop&w=600&q=80',
        ),
        AdminCatalogProductTemplate(
          name: 'Tênis Casual Street Confort',
          category: 'tenis',
          description:
              'Design urbano versátil com solado vulcanizado de alta aderência.',
          oldPrice: 'R\$ 369,90',
          price: 'R\$ 279,90',
          discount: 24,
          imageUrl:
              'https://images.unsplash.com/photo-1556906781-9a412961c28c?auto=format&fit=crop&w=600&q=80',
        ),
      ],
    ),
  ];

  static AdminCatalogSegment byId(String id) =>
      segments.firstWhere((s) => s.id == id, orElse: () => segments.first);
}

/// Modelo pronto de patrocinador institucional com login e senha padrão.
class AdminSponsorSeedTemplate {
  const AdminSponsorSeedTemplate({
    required this.email,
    required this.sponsor,
  });

  final String email;
  final Sponsor sponsor;
}

/// Patrocinadores pré-configurados de Feira de Santana para criação em lote.
abstract final class AdminSponsorTemplates {
  static const List<AdminSponsorSeedTemplate> presets = [
    AdminSponsorSeedTemplate(
      email: 'energiafit.patrocinador@etem.app',
      sponsor: Sponsor(
        id: '',
        name: 'Studio Energia Fit',
        segment: 'Academia',
        activityType: 'Academia, musculação, treinamento funcional e avaliação física',
        offeringsMode: 'services',
        offerings: [
          'Musculação',
          'Treinamento Funcional',
          'Avaliação Física',
          'Acompanhamento Personalizado',
          'Aulas Coletivas',
        ],
        location: 'Av. Maria Quitéria, 1420 · Brasília, Feira de Santana - BA',
        serviceHours: 'Seg a Sáb · 05h30 às 22h',
        badge: 'PATROCINADOR',
        offerText: 'Musculação, funcional e acompanhamento personalizado no bairro.',
        description:
            'Centro de treinamento em Feira de Santana focado em saúde, bem-estar e performance com avaliação física inclusa.',
        actionLabel: 'Conhecer',
        instagram: '@studioenergiafit.fsa',
        whatsapp: '75998611100',
        websiteUrl: 'https://energiafitfsa.com.br',
        logoUrl:
            'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?auto=format&fit=crop&w=800&q=80',
        bannerUrl:
            'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?auto=format&fit=crop&w=800&q=80',
        galleryUrls: [
          'https://images.unsplash.com/photo-1571019614242-c5c5dee9f50b?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?auto=format&fit=crop&w=800&q=80',
        ],
        targetType: SponsorTargetType.institutional,
        displayOrder: 1,
      ),
    ),
    AdminSponsorSeedTemplate(
      email: 'clinicavida.patrocinador@etem.app',
      sponsor: Sponsor(
        id: '',
        name: 'Clínica Vida & Saúde',
        segment: 'Clínica',
        activityType: 'Clínica médica multidisciplinar, consultas e exames laboratoriais',
        offeringsMode: 'services',
        offerings: [
          'Clínica Médica',
          'Pediatria',
          'Cardiologia',
          'Psicologia',
          'Exames Rápidos',
        ],
        location: 'Rua São Domingos, 488 · Capuchinhos, Feira de Santana - BA',
        serviceHours: 'Seg a Sex · 07h às 19h | Sáb · 07h às 12h',
        badge: 'PARCEIRO',
        offerText: 'Consultas médicas, exames e atendimento humanizado para sua família.',
        description:
            'Clínica multidisciplinar em Feira de Santana com clínica médica, pediatria, cardiologia, psicologia e exames rápidos.',
        actionLabel: 'Conhecer',
        instagram: '@clinicavidafsa',
        whatsapp: '75998622200',
        websiteUrl: 'https://clinicavidafsa.com.br',
        logoUrl:
            'https://images.unsplash.com/photo-1519494026892-80bbd2d6fd0d?auto=format&fit=crop&w=800&q=80',
        bannerUrl:
            'https://images.unsplash.com/photo-1519494026892-80bbd2d6fd0d?auto=format&fit=crop&w=800&q=80',
        galleryUrls: [
          'https://images.unsplash.com/photo-1579684385127-1ef15d508118?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1519494026892-80bbd2d6fd0d?auto=format&fit=crop&w=800&q=80',
        ],
        targetType: SponsorTargetType.institutional,
        displayOrder: 2,
      ),
    ),
    AdminSponsorSeedTemplate(
      email: 'sabordosertao.patrocinador@etem.app',
      sponsor: Sponsor(
        id: '',
        name: 'Sabor do Sertão Bistrô',
        segment: 'Restaurante',
        activityType: 'Restaurante de culinária baiana, carnes na brasa e delivery local',
        offeringsMode: 'products',
        offerings: [
          'Almoço Executivo',
          'Pratos Típicos Baianos',
          'Carnes na Brasa',
          'Marmitas e Delivery',
          'Sobremesas Artesanais',
        ],
        location: 'Av. João Durval Carneiro, 890 · Ponto Central, Feira de Santana - BA',
        serviceHours: 'Ter a Dom · 11h às 22h30',
        badge: 'PATROCINADOR',
        offerText: 'Gastronomia regional contemporânea e almoço executivo todos os dias.',
        description:
            'Restaurante parceiro do comércio local servindo pratos típicos baianos, carnes na brasa e opções artesanais em ambiente climatizado.',
        actionLabel: 'Conhecer',
        instagram: '@sabordosertaobistro',
        whatsapp: '75998633300',
        websiteUrl: 'https://sabordosertaofsa.com.br',
        logoUrl:
            'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=800&q=80',
        bannerUrl:
            'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=800&q=80',
        galleryUrls: [
          'https://images.unsplash.com/photo-1555396273-367ea4eb4db5?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=800&q=80',
        ],
        targetType: SponsorTargetType.institutional,
        displayOrder: 3,
      ),
    ),
    AdminSponsorSeedTemplate(
      email: 'bellaforma.patrocinador@etem.app',
      sponsor: Sponsor(
        id: '',
        name: 'Espaço Bella Forma',
        segment: 'Salão de Beleza',
        activityType: 'Salão de beleza, visagismo, estética facial e manicure',
        offeringsMode: 'services',
        offerings: [
          'Corte e Escova',
          'Mechas e Coloração',
          'Hidratação Profunda',
          'Design de Sobrancelhas',
          'Manicure e Pedicure',
        ],
        location: 'Rua Sabino Silva, 215 · Kalilândia, Feira de Santana - BA',
        serviceHours: 'Ter a Sáb · 08h30 às 19h',
        badge: 'DESTAQUE',
        offerText: 'Cabelo, estética facial, manicure e produções completas com hora marcada.',
        description:
            'Salão de beleza e estética em Feira de Santana especializado em mechas, hidratação profunda e design de sobrancelhas.',
        actionLabel: 'Conhecer',
        instagram: '@espacobellaformafsa',
        whatsapp: '75998644400',
        logoUrl:
            'https://images.unsplash.com/photo-1560066984-138dadb4c035?auto=format&fit=crop&w=800&q=80',
        bannerUrl:
            'https://images.unsplash.com/photo-1560066984-138dadb4c035?auto=format&fit=crop&w=800&q=80',
        galleryUrls: [
          'https://images.unsplash.com/photo-1522337360788-8b13dee7a37e?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1560066984-138dadb4c035?auto=format&fit=crop&w=800&q=80',
        ],
        targetType: SponsorTargetType.institutional,
        displayOrder: 4,
      ),
    ),
    AdminSponsorSeedTemplate(
      email: 'inovatech.patrocinador@etem.app',
      sponsor: Sponsor(
        id: '',
        name: 'InovaTech Feira Sistemas',
        segment: 'Empresa de Tecnologia',
        activityType: 'Sistemas de gestão comercial (ERP/PDV), automação e suporte TI',
        offeringsMode: 'both',
        offerings: [
          'Sistema PDV e Estoque',
          'Emissão de NF-e e NFC-e',
          'Sites e E-commerce',
          'Suporte Técnico Empresarial',
          'Automação Comercial',
        ],
        location: 'Av. Getúlio Vargas, 1140, Sala 304 · Centro, Feira de Santana - BA',
        serviceHours: 'Seg a Sex · 08h às 18h',
        badge: 'APOIO',
        offerText: 'Soluções digitais, automação comercial e suporte para empresas locais.',
        description:
            'Empresa feirense de tecnologia especializada em sistemas de gestão, nota fiscal eletrônica e presença digital para negócios locais.',
        actionLabel: 'Conhecer',
        instagram: '@inovatechfeira',
        whatsapp: '75998655500',
        websiteUrl: 'https://inovatechfeira.com.br',
        logoUrl:
            'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=800&q=80',
        bannerUrl:
            'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=800&q=80',
        galleryUrls: [
          'https://images.unsplash.com/photo-1498050108023-c5249f4df085?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=800&q=80',
        ],
        targetType: SponsorTargetType.institutional,
        displayOrder: 5,
      ),
    ),
  ];
}

/// Contrato para que o Administrador provisione lojas, patrocinadores, configure
/// acessos (e-mail/senha) e publique catálogos sem deslogar da conta admin.
abstract interface class AdminStoreProvisioningGateway {
  static const String defaultPassword = 'EtemLoja2026!';

  Future<ManagedAccount> createStoreAccount({
    required String accountName,
    required String email,
    required String password,
    required StoreAccountProfile profile,
    List<Product> initialProducts = const [],
  });

  Future<({ManagedAccount account, Sponsor sponsor})> createSponsorAccount({
    required String accountName,
    required String email,
    required String password,
    required Sponsor sponsor,
    SponsorDataSource? sponsorRepository,
  });

  Future<void> updateStoreCredentials({
    required ManagedAccount account,
    required String currentPassword,
    String? newEmail,
    String? newPassword,
  });

  Future<void> updateStoredAccountEmailRecord({
    required String uid,
    required String email,
    String? displayName,
  });

  Future<void> sendPasswordReset(String email);

  Future<int> publishProductsBatch({
    required String ownerUid,
    required StoreAccountProfile storeProfile,
    required List<Product> products,
  });
}

class FirebaseAdminStoreProvisioningService
    implements AdminStoreProvisioningGateway {
  FirebaseAdminStoreProvisioningService({
    FirebaseAuth? primaryAuth,
    FirebaseFirestore? firestore,
  }) : _primaryAuth = primaryAuth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  static const String _provisionerAppName = 'etem_admin_provisioner';

  final FirebaseAuth _primaryAuth;
  final FirebaseFirestore _firestore;

  Future<FirebaseApp> _ensureSecondaryApp() async {
    for (final app in Firebase.apps) {
      if (app.name == _provisionerAppName) return app;
    }
    final defaultApp = Firebase.app();
    return Firebase.initializeApp(
      name: _provisionerAppName,
      options: defaultApp.options,
    );
  }

  Future<ManagedAccount> _createIsolatedAuthAccount({
    required String accountName,
    required String email,
    required String password,
    required String role,
    required Future<void> Function(String uid) onCreatedProfile,
  }) async {
    final trimmedEmail = email.trim();
    final trimmedName = accountName.trim();
    final secondaryApp = await _ensureSecondaryApp();
    final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);

    User? createdUser;
    try {
      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );
      createdUser = credential.user;
      if (createdUser == null) {
        throw StateError('O Firebase não retornou a conta criada.');
      }

      await createdUser.updateDisplayName(trimmedName);
      final uid = createdUser.uid;

      await _firestore.collection('users').doc(uid).set({
        'uid': uid,
        'email': trimmedEmail,
        'displayName': trimmedName,
        'role': role,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await onCreatedProfile(uid);

      return ManagedAccount(
        uid: uid,
        email: trimmedEmail,
        displayName: trimmedName,
        role: role,
      );
    } on Object {
      // Se falhar antes de finalizar, tenta limpar o usuário recém-criado no Auth.
      try {
        await createdUser?.delete();
      } catch (_) {}
      rethrow;
    } finally {
      try {
        await secondaryAuth.signOut();
      } catch (_) {}
    }
  }

  @override
  Future<ManagedAccount> createStoreAccount({
    required String accountName,
    required String email,
    required String password,
    required StoreAccountProfile profile,
    List<Product> initialProducts = const [],
  }) {
    final resolvedName = accountName.trim().isEmpty
        ? profile.name.trim()
        : accountName.trim();
    return _createIsolatedAuthAccount(
      accountName: resolvedName,
      email: email,
      password: password,
      role: AccountType.advertiser.role,
      onCreatedProfile: (uid) async {
        final repo = StoreRepository(firestore: _firestore);
        await repo.saveProfile(ownerUid: uid, profile: profile);
        if (initialProducts.isNotEmpty) {
          await publishProductsBatch(
            ownerUid: uid,
            storeProfile: profile,
            products: initialProducts,
          );
        }
      },
    );
  }

  @override
  Future<({ManagedAccount account, Sponsor sponsor})> createSponsorAccount({
    required String accountName,
    required String email,
    required String password,
    required Sponsor sponsor,
    SponsorDataSource? sponsorRepository,
  }) async {
    final resolvedName = accountName.trim().isEmpty
        ? sponsor.name.trim()
        : accountName.trim();
    late Sponsor savedSponsor;
    final account = await _createIsolatedAuthAccount(
      accountName: resolvedName,
      email: email,
      password: password,
      role: 'sponsor',
      onCreatedProfile: (uid) async {
        final repo = sponsorRepository ?? SponsorRepository(firestore: _firestore);
        savedSponsor = sponsor.copyWith(
          ownerUid: uid,
          ownerEmail: email.trim(),
        );
        await repo.saveSponsor(savedSponsor);
      },
    );
    return (account: account, sponsor: savedSponsor);
  }

  @override
  Future<void> updateStoreCredentials({
    required ManagedAccount account,
    required String currentPassword,
    String? newEmail,
    String? newPassword,
  }) async {
    final secondaryApp = await _ensureSecondaryApp();
    final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);

    try {
      final cred = await secondaryAuth.signInWithEmailAndPassword(
        email: account.email.trim(),
        password: currentPassword,
      );
      final user = cred.user;
      if (user == null) {
        throw StateError('Não foi possível autenticar a conta da loja.');
      }

      final cleanPassword = newPassword?.trim() ?? '';
      if (cleanPassword.isNotEmpty) {
        await user.updatePassword(cleanPassword);
      }

      final cleanEmail = newEmail?.trim() ?? '';
      if (cleanEmail.isNotEmpty &&
          cleanEmail.toLowerCase() != account.email.trim().toLowerCase()) {
        await user.verifyBeforeUpdateEmail(cleanEmail);
        await _firestore.collection('users').doc(account.uid).update({
          'email': cleanEmail,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } finally {
      try {
        await secondaryAuth.signOut();
      } catch (_) {}
    }
  }

  @override
  Future<void> updateStoredAccountEmailRecord({
    required String uid,
    required String email,
    String? displayName,
  }) async {
    final data = <String, dynamic>{
      'email': email.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
      if (displayName != null && displayName.trim().isNotEmpty)
        'displayName': displayName.trim(),
    };
    await _firestore.collection('users').doc(uid).set(data, SetOptions(merge: true));
  }

  @override
  Future<void> sendPasswordReset(String email) =>
      _primaryAuth.sendPasswordResetEmail(email: email.trim());

  @override
  Future<int> publishProductsBatch({
    required String ownerUid,
    required StoreAccountProfile storeProfile,
    required List<Product> products,
  }) async {
    if (products.isEmpty) return 0;

    final col = _firestore.collection('storeProducts');
    final synced = products.asMap().entries.map((entry) {
      final p = entry.value;
      return Product(
        id: p.id,
        ownerUid: ownerUid,
        name: p.name,
        store: storeProfile.name,
        category: p.category,
        neighborhood: storeProfile.neighborhood,
        distanceInKm: p.distanceInKm,
        hasDistance:
            storeProfile.latitude != null && storeProfile.longitude != null,
        oldPrice: p.oldPrice,
        price: p.price,
        discount: p.discount,
        city: storeProfile.city.isEmpty ? 'Feira de Santana' : storeProfile.city,
        description: p.description,
        imageUrl: p.imageUrl,
        storePhone: storeProfile.phone,
        storeAddress: storeProfile.address,
        storePostalCode: storeProfile.postalCode,
        storeLatitude: storeProfile.latitude,
        storeLongitude: storeProfile.longitude,
        storeDescription: storeProfile.description,
        storeStory: storeProfile.storeStory,
        storeLogoUrl: storeProfile.logoUrl,
        storeCoverPhotoUrl: storeProfile.coverPhotoUrl,
        storeImageKind: storeProfile.imageKind,
        storePrimaryColorValue: storeProfile.primaryColorValue,
        storeSecondaryColorValue: storeProfile.secondaryColorValue,
        storeBannerTitle: storeProfile.bannerTitle,
        storeBannerDescription: storeProfile.bannerDescription,
        storeCategoryOrder: storeProfile.categoryOrder,
        storeFeaturedProductIds: storeProfile.featuredProductIds,
        storeDirectorName1: storeProfile.directorName1,
        storeDirectorRole1: storeProfile.directorRole1,
        storeDirectorPhotoUrl1: storeProfile.directorPhotoUrl1,
        storeDirectorName2: storeProfile.directorName2,
        storeDirectorRole2: storeProfile.directorRole2,
        storeDirectorPhotoUrl2: storeProfile.directorPhotoUrl2,
        storePromoCardTitle1: storeProfile.promoCardTitle1,
        storePromoCardDescription1: storeProfile.promoCardDescription1,
        storePromoCardBadge1: storeProfile.promoCardBadge1,
        storePromoCardPhotoUrl1: storeProfile.promoCardPhotoUrl1,
        storePromoCardTitle2: storeProfile.promoCardTitle2,
        storePromoCardDescription2: storeProfile.promoCardDescription2,
        storePromoCardBadge2: storeProfile.promoCardBadge2,
        storePromoCardPhotoUrl2: storeProfile.promoCardPhotoUrl2,
        storeRating: storeProfile.rating,
        storeReviewCount: storeProfile.reviewCount,
        published: p.published,
        sortOrder: p.sortOrder == 0 ? entry.key : p.sortOrder,
      );
    }).toList();

    for (var start = 0; start < synced.length; start += 450) {
      final batch = _firestore.batch();
      for (final product in synced.skip(start).take(450)) {
        final ref = col.doc();
        batch.set(ref, {
          ...product.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
    return synced.length;
  }
}
