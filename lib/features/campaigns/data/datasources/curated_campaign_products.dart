import '../../../product_search/domain/entities/product.dart';

/// Resumo educativo de uma personalidade histórica homenageada em um produto.
class HistoricalTribute {
  const HistoricalTribute({
    required this.personName,
    required this.period,
    required this.summary,
  });

  final String personName;
  final String period;
  final String summary;
}

/// Catálogo curado de produtos temáticos organizados por campanha e loja,
/// garantindo alinhamento real entre os itens e a temática de cada coleção.
class CuratedCampaignProducts {
  CuratedCampaignProducts._();

  static const String zumbiTshirtAsset = 'assets/campaigns/camiseta_zumbi.jpg';

  /// Resumos históricos das personalidades homenageadas na campanha
  /// Consciência Negra, associados pelo `product.id` ou nome do produto.
  static const Map<String, HistoricalTribute> tributesByProductId = {
    'cn-camiseta-zumbi': HistoricalTribute(
      personName: 'Zumbi dos Palmares',
      period: '1655–1695',
      summary:
          'Último líder do Quilombo dos Palmares e maior símbolo de resistência contra a escravidão no Brasil. O dia 20 de novembro marca sua memória no Dia da Consciência Negra.',
    ),
    'cn-camiseta-andre-reboucas': HistoricalTribute(
      personName: 'André Rebouças',
      period: '1838–1898',
      summary:
          'Um dos maiores engenheiros do Brasil, responsável por obras históricas de infraestrutura e abolicionista incansável que defendeu a liberdade e o acesso à terra.',
    ),
    'cn-camiseta-dandara': HistoricalTribute(
      personName: 'Dandara dos Palmares',
      period: 'Século XVII',
      summary:
          'Guerreira e estrategista essencial na defesa do Quilombo dos Palmares, referência histórica da coragem e liderança das mulheres negras no Brasil.',
    ),
    'cn-camiseta-carolina-jesus': HistoricalTribute(
      personName: 'Carolina Maria de Jesus',
      period: '1914–1977',
      summary:
          'Escritora brasileira autora de "Quarto de Despejo", traduzido em mais de 13 idiomas, que transformou a literatura nacional ao narrar com lucidez a vida nas periferias.',
    ),
    'cn-turbante-tereza-benguela': HistoricalTribute(
      personName: 'Tereza de Benguela',
      period: 'Século XVIII',
      summary:
          'Líder quilombola que comandou o Quilombo do Quariterê por cerca de 20 anos com organização política e econômica exemplar; inspira o Dia Nacional da Mulher Negra.',
    ),
    'cn-colar-mestre-bimba': HistoricalTribute(
      personName: 'Mestre Bimba',
      period: '1899–1974',
      summary:
          'Baiano criador da Capoeira Regional e grande guardião da cultura afro-brasileira, responsável por levar a capoeira ao reconhecimento nacional e internacional.',
    ),
  };

  static HistoricalTribute? tributeFor(Product product) {
    final direct = tributesByProductId[product.id];
    if (direct != null) return direct;
    final lower = '${product.name} ${product.description}'.toLowerCase();
    if (lower.contains('zumbi')) return tributesByProductId['cn-camiseta-zumbi'];
    if (lower.contains('rebouças') || lower.contains('reboucas')) {
      return tributesByProductId['cn-camiseta-andre-reboucas'];
    }
    if (lower.contains('dandara')) {
      return tributesByProductId['cn-camiseta-dandara'];
    }
    if (lower.contains('carolina')) {
      return tributesByProductId['cn-camiseta-carolina-jesus'];
    }
    if (lower.contains('tereza') || lower.contains('benguela')) {
      return tributesByProductId['cn-turbante-tereza-benguela'];
    }
    if (lower.contains('bimba')) {
      return tributesByProductId['cn-colar-mestre-bimba'];
    }
    return null;
  }

  static const List<Product> conscienciaNegraProducts = [
    Product(
      id: 'cn-camiseta-zumbi',
      ownerUid: 'curated-raizes-afro',
      name: 'Camiseta Zumbi dos Palmares',
      store: 'Raízes Afro Moda',
      category: 'Moda e Estilo',
      neighborhood: 'Centro',
      distanceInKm: 1.1,
      oldPrice: 'R\$ 99,90',
      price: 'R\$ 74,90',
      discount: 25,
      city: 'Feira de Santana',
      imageUrl: zumbiTshirtAsset,
      description:
          'Camiseta 100% algodão com estampa autoral em homenagem a Zumbi dos Palmares (1655–1695), líder do Quilombo dos Palmares e maior símbolo da resistência negra no Brasil.',
    ),
    Product(
      id: 'cn-camiseta-andre-reboucas',
      ownerUid: 'curated-raizes-afro',
      name: 'Camiseta André Rebouças',
      store: 'Raízes Afro Moda',
      category: 'Moda e Estilo',
      neighborhood: 'Centro',
      distanceInKm: 1.1,
      oldPrice: 'R\$ 99,90',
      price: 'R\$ 79,90',
      discount: 20,
      city: 'Feira de Santana',
      imageUrl:
          'https://images.unsplash.com/photo-1521572163474-6864f9cf17ab?auto=format&fit=crop&w=600&q=80',
      description:
          'Camiseta edição especial em homenagem a André Rebouças (1838–1898), engenheiro pioneiro do Brasil e abolicionista que lutou pela liberdade e justiça social.',
    ),
    Product(
      id: 'cn-camiseta-dandara',
      ownerUid: 'curated-quilombo-urbano',
      name: 'Camiseta Dandara dos Palmares',
      store: 'Ateliê Quilombo Urbano',
      category: 'Moda e Estilo',
      neighborhood: 'Kalilândia',
      distanceInKm: 1.7,
      oldPrice: 'R\$ 109,90',
      price: 'R\$ 84,90',
      discount: 23,
      city: 'Feira de Santana',
      imageUrl:
          'https://images.unsplash.com/photo-1503342217505-b0a15ec3261c?auto=format&fit=crop&w=600&q=80',
      description:
          'Peça em malha premium homenageando Dandara dos Palmares, guerreira e estrategista fundamental na defesa do Quilombo dos Palmares.',
    ),
    Product(
      id: 'cn-camiseta-carolina-jesus',
      ownerUid: 'curated-quilombo-urbano',
      name: 'Camiseta Carolina Maria de Jesus',
      store: 'Ateliê Quilombo Urbano',
      category: 'Moda e Estilo',
      neighborhood: 'Kalilândia',
      distanceInKm: 1.7,
      oldPrice: 'R\$ 104,90',
      price: 'R\$ 79,90',
      discount: 24,
      city: 'Feira de Santana',
      imageUrl:
          'https://images.unsplash.com/photo-1576566588028-4147f3842f27?auto=format&fit=crop&w=600&q=80',
      description:
          'Homenagem à escritora Carolina Maria de Jesus (1914–1977), autora de "Quarto de Despejo" e referência da literatura brasileira.',
    ),
    Product(
      id: 'cn-turbante-tereza-benguela',
      ownerUid: 'curated-beleza-ancestral',
      name: 'Turbante Estampa Africana Tereza',
      store: 'Beleza Ancestral Studio',
      category: 'Beleza Afro',
      neighborhood: 'Santa Mônica',
      distanceInKm: 2.3,
      oldPrice: 'R\$ 69,90',
      price: 'R\$ 52,90',
      discount: 24,
      city: 'Feira de Santana',
      imageUrl:
          'https://images.unsplash.com/photo-1589156229687-496a31ad1d1f?auto=format&fit=crop&w=600&q=80',
      description:
          'Turbante em tecido wax de alta qualidade inspirado na liderança de Tereza de Benguela, rainha do Quilombo do Quariterê.',
    ),
    Product(
      id: 'cn-colar-mestre-bimba',
      ownerUid: 'curated-artesanato-feirense',
      name: 'Colar Artesanal Ancestralidade',
      store: 'Artesanato Feirense',
      category: 'Artesanato',
      neighborhood: 'Centro',
      distanceInKm: 1.4,
      oldPrice: 'R\$ 79,90',
      price: 'R\$ 59,90',
      discount: 25,
      city: 'Feira de Santana',
      imageUrl:
          'https://images.unsplash.com/photo-1535632066927-ab7c9ab60908?auto=format&fit=crop&w=600&q=80',
      description:
          'Colar artesanal feito à mão com contas naturais e búzios, celebrando o legado cultural baiano de Mestre Bimba (1899–1974).',
    ),
  ];

  static const List<Product> veraoProducts = [
    Product(
      id: 'verao-ventilador-turbo',
      ownerUid: 'curated-eletronicos-feira',
      name: 'Ventilador Turbo Silencioso 40cm',
      store: 'Eletrônicos Feira',
      category: 'Ventilação',
      neighborhood: 'Centro',
      distanceInKm: 1.2,
      oldPrice: 'R\$ 249,90',
      price: 'R\$ 189,90',
      discount: 24,
      city: 'Feira de Santana',
      imageUrl:
          'https://images.unsplash.com/photo-1585338107529-13afc5f02586?auto=format&fit=crop&w=600&q=80',
      description: '6 pás, 3 velocidades e baixo consumo para refrescar os dias quentes.',
    ),
    Product(
      id: 'verao-sandalia-praia',
      ownerUid: 'curated-vitrine-calcados',
      name: 'Sandália Conforto Verão',
      store: 'Vitrine Calçados',
      category: 'Moda Praia',
      neighborhood: 'Centro',
      distanceInKm: 1.0,
      oldPrice: 'R\$ 119,90',
      price: 'R\$ 89,90',
      discount: 25,
      city: 'Feira de Santana',
      imageUrl:
          'https://images.unsplash.com/photo-1562273138-f46be4ebdf33?auto=format&fit=crop&w=600&q=80',
      description: 'Leve, resistente à água e ideal para passeios e praia.',
    ),
  ];

  static const List<Product> invernoProducts = [
    Product(
      id: 'inverno-casaco-soft',
      ownerUid: 'curated-moda-companhia',
      name: 'Jaqueta Acolchoada Térmica',
      store: 'Moda & Companhia',
      category: 'Moda Inverno',
      neighborhood: 'Kalilândia',
      distanceInKm: 1.8,
      oldPrice: 'R\$ 289,90',
      price: 'R\$ 219,90',
      discount: 24,
      city: 'Feira de Santana',
      imageUrl:
          'https://images.unsplash.com/photo-1551028719-00167b16eac5?auto=format&fit=crop&w=600&q=80',
      description: 'Forro macio e proteção contra vento para noites frias.',
    ),
    Product(
      id: 'inverno-cobertor-microfibra',
      ownerUid: 'curated-conforto-lar',
      name: 'Cobertor Microfibra Casal Plush',
      store: 'Conforto Lar',
      category: 'Casa & Conforto',
      neighborhood: 'Santa Mônica',
      distanceInKm: 2.6,
      oldPrice: 'R\$ 159,90',
      price: 'R\$ 119,90',
      discount: 25,
      city: 'Feira de Santana',
      imageUrl:
          'https://images.unsplash.com/photo-1580301762395-21ce84d00bc6?auto=format&fit=crop&w=600&q=80',
      description: 'Toque aveludado, leve e super quentinho para toda a família.',
    ),
  ];

  static const List<Product> natalProducts = [
    Product(
      id: 'natal-kit-presente',
      ownerUid: 'curated-presentes-cia',
      name: 'Kit Presente Natalino Premium',
      store: 'Presentes & Cia',
      category: 'Presentes',
      neighborhood: 'Centro',
      distanceInKm: 1.3,
      oldPrice: 'R\$ 149,90',
      price: 'R\$ 109,90',
      discount: 27,
      city: 'Feira de Santana',
      imageUrl:
          'https://images.unsplash.com/photo-1513885535751-8b9238bd345a?auto=format&fit=crop&w=600&q=80',
      description: 'Embalagem festiva pronta para presentear quem você ama.',
    ),
    Product(
      id: 'natal-fone-presente',
      ownerUid: 'curated-eletronicos-feira',
      name: 'Fone Bluetooth Edição Presente',
      store: 'Eletrônicos Feira',
      category: 'Eletrônicos',
      neighborhood: 'Centro',
      distanceInKm: 1.2,
      oldPrice: 'R\$ 199,90',
      price: 'R\$ 149,90',
      discount: 25,
      city: 'Feira de Santana',
      imageUrl:
          'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?auto=format&fit=crop&w=600&q=80',
      description: 'Bateria de longa duração e som cristalino para presente de fim de ano.',
    ),
  ];

  static List<Product> forCampaign(String campaignId) {
    switch (campaignId) {
      case 'campaign-consciencia-negra':
        return conscienciaNegraProducts;
      case 'campaign-verao':
        return veraoProducts;
      case 'campaign-inverno':
        return invernoProducts;
      case 'campaign-natal':
        return natalProducts;
      default:
        return const [];
    }
  }
}
