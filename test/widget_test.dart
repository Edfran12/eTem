import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:etem/main.dart';
import 'package:etem/firebase_options.dart';
import 'package:etem/features/authentication/data/auth_gateway.dart';
import 'package:etem/features/home/presentation/pages/home_page.dart';
import 'package:etem/features/profile/presentation/pages/admin_carousel_settings_page.dart';
import 'package:etem/features/profile/presentation/pages/store_management_page.dart';
import 'package:etem/features/profile/presentation/pages/storefront_preview_page.dart';
import 'package:etem/features/profile/data/repositories/store_repository.dart';
import 'package:etem/features/profile/data/repositories/store_reviews_store.dart';
import 'package:etem/features/profile/domain/entities/store_account_profile.dart';
import 'package:etem/features/product_search/data/datasources/demo_products.dart';
import 'package:etem/features/product_search/data/datasources/promo_banner_settings_store.dart';
import 'package:etem/features/product_search/data/services/cep_location_service.dart';
import 'package:etem/features/product_search/domain/entities/product.dart';
import 'package:etem/features/product_search/domain/entities/store_profile.dart';
import 'package:etem/features/product_search/presentation/pages/main_page.dart';
import 'package:etem/features/product_search/presentation/widgets/nearby_stores_carousel.dart';
import 'package:etem/features/product_search/presentation/widgets/nearby_stores_section.dart';
import 'package:etem/features/product_search/presentation/widgets/store_card_visual.dart';
import 'package:etem/features/product_search/presentation/widgets/etem_drawer.dart';
import 'package:etem/features/product_search/presentation/widgets/product_card.dart';
import 'package:etem/features/product_search/presentation/widgets/promo_banners_section.dart';
import 'package:etem/features/campaigns/domain/entities/campaign.dart';
import 'package:etem/features/campaigns/data/datasources/campaigns_store.dart';
import 'package:etem/features/campaigns/data/datasources/prebuilt_seasonal_campaigns.dart';
import 'package:etem/features/campaigns/presentation/widgets/campaign_hero_banner.dart';
import 'package:etem/features/campaigns/presentation/widgets/seasonal_campaigns_section.dart';

void main() {
  late _FakeAuthGateway authGateway;

  setUp(() {
    authGateway = _FakeAuthGateway();
    SharedPreferences.setMockInitialValues({});
  });

  test('Firebase options match registered eTem web and Android apps', () {
    expect(DefaultFirebaseOptions.web.projectId, 'etem-f60dc');
    expect(DefaultFirebaseOptions.web.messagingSenderId, '551113057967');
    expect(
      DefaultFirebaseOptions.web.appId,
      '1:551113057967:web:73e3929c86deabb4c2d65a',
    );
    expect(DefaultFirebaseOptions.web.measurementId, 'G-G060X0220Z');
    expect(
      DefaultFirebaseOptions.android.appId,
      '1:551113057967:android:7503ee93a00228c3c2d65a',
    );
    expect(DefaultFirebaseOptions.android.projectId, 'etem-f60dc');
  });

  test('store and product profiles serialize all merchant-managed fields', () {
    const store = StoreAccountProfile(
      name: 'Loja Exemplo',
      description: 'Comércio local',
      phone: '(75) 3333-4444',
      address: 'Rua Central, 10',
      neighborhood: 'Centro',
      city: 'Feira de Santana',
      logoUrl: 'https://example.com/logo.png',
      primaryColorValue: 0xFF3B82F6,
      secondaryColorValue: 0xFF172554,
      bannerTitle: 'Minha vitrine',
      bannerDescription: 'Novidades selecionadas pela loja.',
      categoryOrder: ['Casa', 'Moda'],
    );
    expect(StoreAccountProfile.fromMap(store.toMap()).toMap(), store.toMap());

    const product = Product(
      ownerUid: 'merchant-uid',
      name: 'Cafeteira',
      store: 'Loja Exemplo',
      category: 'Casa',
      neighborhood: 'Centro',
      distanceInKm: 0,
      oldPrice: 'R\$ 299,90',
      price: 'R\$ 249,90',
      discount: 17,
      city: 'Feira de Santana',
      description: 'Cafeteira elétrica',
      imageUrl: 'https://example.com/product.png',
      storePhone: '(75) 3333-4444',
      storeAddress: 'Rua Central, 10',
      storeDescription: 'Comércio local',
      storeLogoUrl: 'https://example.com/logo.png',
      storePrimaryColorValue: 0xFF3B82F6,
      storeSecondaryColorValue: 0xFF172554,
      storeBannerTitle: 'Minha vitrine',
      storeBannerDescription: 'Novidades selecionadas pela loja.',
      storeCategoryOrder: ['Casa', 'Moda'],
      published: false,
      sortOrder: 3,
    );
    final restored = Product.fromMap('product-id', product.toMap());
    expect(restored.id, 'product-id');
    expect(restored.toMap(), product.toMap());
  });

  testWidgets('merchant dialogs keep text controllers alive during dismissal', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StoreManagementPage(
          ownerUid: 'merchant-uid',
          accountName: 'Loja Exemplo',
          repository: _FakeStoreRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Editar perfil da loja'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Publicar produto').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('merchant can publish a product from the store profile', (
    WidgetTester tester,
  ) async {
    final repository = _FakeStoreRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: StoreManagementPage(
          ownerUid: 'merchant-uid',
          accountName: 'Loja Exemplo',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Publicar produto').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Cafeteira elétrica',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Casa');
    await tester.enterText(find.byType(TextFormField).at(3), '149,90');
    await tester.tap(
      find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Publicar produto'),
          )
          .last,
    );
    await tester.pumpAndSettle();

    expect(repository.savedProducts, hasLength(1));
    expect(repository.savedProducts.single.name, 'Cafeteira elétrica');
    expect(repository.savedProductIds.single, isNull);
    expect(find.text('Produto publicado na loja.'), findsOneWidget);
  });

  testWidgets('merchant storefront opens on the Vitrine tab', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StorefrontPreviewPage(
          ownerUid: 'merchant-uid',
          accountName: 'Loja Exemplo',
          repository: _FakeStoreRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Vitrine'), findsOneWidget);
    expect(find.text('DESTAQUE DO BAIRRO'), findsOneWidget);
    expect(find.text('Minha vitrine'), findsOneWidget);
    expect(find.text('Categorias da loja'), findsOneWidget);
  });

  testWidgets('store profile displays institutional story and directors', (
    WidgetTester tester,
  ) async {
    final repository = _FakeStoreRepository()
      ..profile = const StoreAccountProfile(
        name: 'Loja Exemplo',
        storeStory: 'Fundada em 2010 com tradição em atendimento.',
        directorName1: 'Maria Silva',
        directorRole1: 'Fundadora e Diretora',
        directorName2: 'João Santos',
        directorRole2: 'Gerente Geral',
        neighborhood: 'Centro',
        city: 'Feira de Santana',
      );

    await tester.pumpWidget(
      MaterialApp(
        home: StorefrontPreviewPage(
          ownerUid: 'merchant-uid',
          accountName: 'Loja Exemplo',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Navegar para a aba "Sobre a Loja"
    await tester.tap(find.text('Sobre a Loja'));
    await tester.pumpAndSettle();

    expect(find.text('Nossa História'), findsOneWidget);
    expect(
      find.text('Fundada em 2010 com tradição em atendimento.'),
      findsOneWidget,
    );
    expect(find.text('Responsáveis pela Loja'), findsOneWidget);
    expect(find.text('Maria Silva'), findsOneWidget);
    expect(find.text('Fundadora e Diretora'), findsOneWidget);
    expect(find.text('João Santos'), findsOneWidget);
    expect(find.text('Gerente Geral'), findsOneWidget);
  });

  testWidgets(
    'merchant store profile displays in-place edit options and visual non-url upload',
    (WidgetTester tester) async {
      final repository = _FakeStoreRepository()
        ..products.add(
          const Product(
            id: 'prod-1',
            ownerUid: 'merchant-uid',
            name: 'Tênis Esportivo',
            store: 'Loja Exemplo',
            category: 'Calçados',
            neighborhood: 'Centro',
            distanceInKm: 0,
            oldPrice: '',
            price: 'R\$ 99,90',
            discount: 0,
            city: 'Feira de Santana',
          ),
        );

      await tester.pumpWidget(
        MaterialApp(
          home: StorefrontPreviewPage(
            ownerUid: 'merchant-uid',
            accountName: 'Loja Exemplo',
            repository: repository,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verifica exibição do produto na vitrine com botão + Foto direto
      expect(find.text('Tênis Esportivo'), findsOneWidget);
      expect(find.text('+ Foto'), findsOneWidget);
      expect(find.byIcon(Icons.edit_rounded), findsAtLeastNWidgets(1));

      // Ao tocar em + Foto, abre o seletor visual de imagem Cloudinary sem exigir URL
      await tester.tap(find.text('+ Foto'));
      await tester.pumpAndSettle();

      expect(find.text('Foto de Tênis Esportivo'), findsOneWidget);
      expect(find.text('Escolher da Galeria'), findsOneWidget);
      expect(find.text('Tirar Foto com a Câmera'), findsOneWidget);
      expect(find.text('Minhas Fotos no Cloudinary'), findsOneWidget);
    },
  );

  testWidgets(
    'merchant can customize promo cards photo and text without layout overflow',
    (WidgetTester tester) async {
      final repository = _FakeStoreRepository()
        ..products.add(
          const Product(
            id: 'prod-1',
            ownerUid: 'merchant-uid',
            name: 'Tênis',
            store: 'Loja Exemplo',
            category: 'Calçados',
            neighborhood: 'Centro',
            distanceInKm: 0,
            oldPrice: '',
            price: 'R\$ 99,90',
            discount: 0,
            city: 'Feira de Santana',
          ),
        );

      await tester.pumpWidget(
        MaterialApp(
          home: StorefrontPreviewPage(
            ownerUid: 'merchant-uid',
            accountName: 'Loja Exemplo',
            repository: repository,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Navegar para a aba "Produtos"
      await tester.tap(find.text('Produtos'));
      await tester.pumpAndSettle();

      // Verifica exibição dos cards de destaque promocional
      expect(find.text('ÁUDIO & FONES'), findsOneWidget);
      expect(find.text('ACESSÓRIOS'), findsOneWidget);
      expect(find.text('Editar'), findsAtLeastNWidgets(2));

      // Toca em "Editar" do primeiro card de destaque
      await tester.tap(find.text('Editar').first);
      await tester.pumpAndSettle();

      expect(find.text('Editar Destaque 1'), findsOneWidget);
      expect(find.text('Título do Destaque'), findsOneWidget);
      expect(find.text('Foto do Card de Destaque (Cloudinary)'), findsOneWidget);
      expect(find.text('Salvar'), findsOneWidget);

      // Altera o título para "MODA ESPORTIVA"
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Título do Destaque'),
        'MODA ESPORTIVA',
      );
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      expect(find.text('MODA ESPORTIVA'), findsOneWidget);
      expect(find.text('Destaque atualizado com sucesso!'), findsOneWidget);
    },
  );

  testWidgets('merchant can hide a product without deleting it', (
    WidgetTester tester,
  ) async {
    final repository = _FakeStoreRepository()
      ..products.add(
        const Product(
          id: 'coffee-maker',
          ownerUid: 'merchant-uid',
          name: 'Cafeteira',
          store: 'Loja Exemplo',
          category: 'Casa',
          neighborhood: 'Centro',
          distanceInKm: 0,
          oldPrice: '',
          price: 'R\$ 149,90',
          discount: 0,
          city: 'Feira de Santana',
        ),
      );
    await tester.pumpWidget(
      MaterialApp(
        home: StoreManagementPage(
          ownerUid: 'merchant-uid',
          accountName: 'Loja Exemplo',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Ocultar produto'));
    await tester.pumpAndSettle();

    expect(repository.publicationChanges['coffee-maker'], isFalse);
    expect(repository.savedProducts, isEmpty);
  });

  test('custom advertisement settings survive serialization', () {
    final settings = PromoBannerSettings.create(
      enabledBannerIds: {'local', 'ad_test'},
      durationsSeconds: {'local': 4, 'ad_test': 8},
      backgroundColorsArgb: {'local': 0xFF173738, 'ad_test': 0xFF2855A6},
      imageData: {
        'ad_test': base64Encode([1, 2, 3]),
      },
      storeLogoData: {
        'ad_test': base64Encode([4, 5, 6]),
      },
      storeLogoUrls: {'ad_test': 'https://example.com/store-logo.png'},
      imageOnlyBannerIds: {'ad_test'},
      titles: {'ad_test': 'Oferta especial'},
      descriptions: {'ad_test': 'Confira a promoção'},
      badges: {'ad_test': 'PROMOÇÃO'},
      actionLabels: {'ad_test': 'Ver Casa'},
      productCategories: {'ad_test': 'Casa'},
      imageFitModes: {'ad_test': 'cover'},
      clientStoreNames: {'ad_test': 'Loja Central'},
      prioritySlots: {'ad_test': 4},
      startDatesIso: {'ad_test': '2026-11-12T09:30:00.000'},
      endDatesIso: {'ad_test': '2026-11-15T18:00:00.000'},
      targetCities: {'ad_test': 'Feira de Santana'},
      customBanners: const [
        CustomPromoBanner(
          id: 'ad_test',
          title: 'Propaganda',
          description: '',
          badge: 'PROPAGANDA',
        ),
      ],
    );

    final restored = PromoBannerSettings.fromJson(
      jsonDecode(jsonEncode(settings.toJson())),
    );

    expect(restored.isEnabled('ad_test'), isTrue);
    expect(restored.durationFor('ad_test'), 8);
    expect(restored.colorFor('ad_test'), 0xFF2855A6);
    expect(restored.imageFor('ad_test'), base64Encode([1, 2, 3]));
    expect(restored.storeLogoFor('ad_test'), base64Encode([4, 5, 6]));
    expect(
      restored.storeLogoUrlFor('ad_test'),
      'https://example.com/store-logo.png',
    );
    expect(restored.isImageOnly('ad_test'), isTrue);
    expect(restored.titleFor('ad_test', ''), 'Oferta especial');
    expect(restored.actionLabelFor('ad_test'), 'Ver Casa');
    expect(restored.productCategoryFor('ad_test'), 'Casa');
    expect(restored.imageFitFor('ad_test'), 'cover');
    expect(restored.clientStoreNameFor('ad_test'), 'Loja Central');
    expect(restored.prioritySlotFor('ad_test'), 4);
    expect(restored.startDateTimeFor('ad_test'), DateTime(2026, 11, 12, 9, 30));
    expect(restored.endDateTimeFor('ad_test'), DateTime(2026, 11, 15, 18));
    expect(restored.targetCityFor('ad_test'), 'Feira de Santana');
  });

  test('scheduled campaign respects its configured date and time', () {
    final settings = PromoBannerSettings.create(
      enabledBannerIds: {'local'},
      durationsSeconds: {'local': 5},
      startDatesIso: {'local': '2026-11-12T09:30:00.000'},
      endDatesIso: {'local': '2026-11-12T18:00:00.000'},
    );

    expect(
      settings.isScheduledActive('local', now: DateTime(2026, 11, 12, 9, 29)),
      isFalse,
    );
    expect(
      settings.isScheduledActive('local', now: DateTime(2026, 11, 12, 9, 30)),
      isTrue,
    );
    expect(
      settings.isScheduledActive('local', now: DateTime(2026, 11, 12, 18, 1)),
      isFalse,
    );
  });

  testWidgets('welcome screen leads to a separate login screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(ETemApp(authGateway: authGateway));

    expect(
      find.image(const AssetImage('assets/logo/etem-logo.png')),
      findsOneWidget,
    );
    final theme = Theme.of(tester.element(find.text('Bem-vindo ao eTem!')));
    expect(
      theme.textTheme.bodyMedium?.fontFamily,
      anyOf(startsWith('Inter'), startsWith('PlusJakartaSans')),
    );
    expect(find.text('Bem-vindo ao eTem!'), findsOneWidget);
    final richTextContent = tester
        .widgetList<RichText>(find.byType(RichText))
        .map((widget) => widget.text.toPlainText());
    expect(richTextContent, contains('Tem perto? eTem!'));
    expect(find.text('Começar agora'), findsOneWidget);
    expect(find.text('Faça seu login'), findsOneWidget);
    expect(find.text('E-mail'), findsNothing);

    await tester.ensureVisible(find.text('Começar agora'));
    await tester.tap(find.text('Começar agora'));
    await tester.pumpAndSettle();

    expect(find.byType(SvgPicture), findsOneWidget);
    expect(
      tester.widget<SvgPicture>(find.byType(SvgPicture)).semanticsLabel,
      'Google',
    );
    expect(find.text('Acesse sua conta'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
    final loginButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Entrar'),
    );
    expect(loginButton.style!.foregroundColor!.resolve({}), Colors.white);
    expect(find.text('Entrar com Google'), findsOneWidget);
    expect(find.text('Criar conta'), findsOneWidget);
    expect(find.text('Esqueci minha senha'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Voltar'));
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(
      find.image(const AssetImage('assets/logo/etem-logo.png')),
      findsOneWidget,
    );
  });

  testWidgets('login validates required email and password', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(ETemApp(authGateway: authGateway));

    await tester.ensureVisible(find.text('Começar agora'));
    await tester.tap(find.text('Começar agora'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Entrar'));
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Informe seu e-mail.'), findsOneWidget);
    expect(find.text('Informe sua senha.'), findsOneWidget);
  });

  testWidgets('public signup creates a customer or advertiser account', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(ETemApp(authGateway: authGateway));
    await tester.tap(find.text('Começar agora'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Criar conta'));
    await tester.tap(find.text('Criar conta'));
    await tester.pumpAndSettle();

    expect(find.text('Crie sua conta'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'Loja Exemplo');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'loja@exemplo.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'senha123');
    await tester.tap(find.text('Lojista'));
    final createButton = find.widgetWithText(FilledButton, 'Criar conta');
    await tester.ensureVisible(createButton);
    await tester.tap(createButton);
    await tester.pumpAndSettle();

    expect(authGateway.registeredAccountType, AccountType.advertiser);
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Meu Perfil'), findsOneWidget);
    final storeManagementTile = find.text('Gerenciar loja e produtos');
    await tester.scrollUntilVisible(storeManagementTile, 300);
    expect(storeManagementTile, findsOneWidget);
  });

  testWidgets('public signup defaults to a customer account', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(ETemApp(authGateway: authGateway));
    await tester.tap(find.text('Começar agora'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Criar conta'));
    await tester.tap(find.text('Criar conta'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Cliente Exemplo');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'cliente@exemplo.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'senha123');
    final createButton = find.widgetWithText(FilledButton, 'Criar conta');
    await tester.ensureVisible(createButton);
    await tester.tap(createButton);
    await tester.pumpAndSettle();

    expect(authGateway.registeredAccountType, AccountType.customer);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('valid login opens Home without search, categories, or banner', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(ETemApp(authGateway: authGateway));
    await tester.tap(find.text('Começar agora'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'pessoa@exemplo.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'senha123');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Início'), findsOneWidget);
    expect(find.text('Explorar'), findsOneWidget);
    expect(find.text('Perto de Mim'), findsOneWidget);
    expect(find.text('Lojas'), findsOneWidget);
    expect(find.text('Fone TWS Pro ANC'), findsOneWidget);
  });

  testWidgets('search remains available from the bottom navigation', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(ETemApp(authGateway: authGateway));
    await tester.tap(find.text('Começar agora'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'pessoa@exemplo.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'senha123');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Categorias').last);
    await tester.pumpAndSettle();

    expect(find.text('Buscar Produtos'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('nearby store opens a profile with its registered products', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: NearbyStoresSection(
            products: demoProducts,
            city: 'Feira de Santana',
          ),
        ),
      ),
    );

    expect(find.text('Lojas perto de você'), findsOneWidget);
    expect(find.text('Vitrine Calçados'), findsOneWidget);
    expect(find.textContaining('1,2 km'), findsOneWidget);

    await tester.tap(find.text('Vitrine Calçados'));
    await tester.pumpAndSettle();

    expect(find.text('Perfil da loja'), findsOneWidget);
    expect(find.text('Produtos de Vitrine Calçados'), findsOneWidget);
    expect(find.text('Tênis casual branco'), findsOneWidget);
    expect(find.text('Tênis urbano branco'), findsOneWidget);
  });

  testWidgets('menu promotion invokes its store-profile action', (
    WidgetTester tester,
  ) async {
    var openedStoreProfile = false;
    await tester.pumpWidget(
      MaterialApp(
        home: EtemSideMenu(
          sponsoredAd: EtemSponsoredAd(
            initials: 'VC',
            storeName: 'Vitrine Calçados',
            distance: '1,2 km',
            title: 'Semana de ofertas',
            offerText: 'Produtos selecionados com desconto.',
            actionLabel: 'Ver loja',
            onTap: () => openedStoreProfile = true,
          ),
        ),
      ),
    );

    expect(find.text('Semana de ofertas'), findsOneWidget);
    expect(find.text('Produtos selecionados com desconto.'), findsOneWidget);
    await tester.ensureVisible(find.text('Ver loja'));
    await tester.tap(find.text('Ver loja'));
    expect(openedStoreProfile, isTrue);
  });

  testWidgets('campaign can choose the store linked from the menu', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    PromoBannerSettingsStore.settings.value = PromoBannerSettings.defaults();
    await tester.pumpWidget(
      const MaterialApp(home: AdminCarouselSettingsPage()),
    );
    await tester.pumpAndSettle();

    final storeDropdown = find.byType(DropdownButtonFormField<String>).at(1);
    await tester.ensureVisible(storeDropdown);
    await tester.tap(storeDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conecta Eletrônicos').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar alterações'));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    final savedSettings = jsonDecode(
      preferences.getString('promo_banner_settings_v1')!,
    ) as Map<String, dynamic>;
    expect(
      (savedSettings['clientStoreNames'] as Map<String, dynamic>)['local'],
      'Conecta Eletrônicos',
    );
  });

  testWidgets('admin saves carousel visibility and per-card duration', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: AdminCarouselSettingsPage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Exibir por 5 segundos'), findsOneWidget);

    tester.widget<Slider>(find.byType(Slider).first).onChanged!(10);
    await tester.pump();
    expect(find.text('Exibir por 10 segundos'), findsOneWidget);

    await tester.tap(find.byType(Switch).first);
    await tester.pump();
    await tester.tap(find.text('Salvar alterações'));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    final savedSettings = preferences.getString('promo_banner_settings_v1');
    expect(savedSettings, contains('"local":10'));
    expect(savedSettings, contains('"enabledBannerIds":["offers","chat"]'));
  });

  testWidgets('admin can search campaigns by client', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: AdminCarouselSettingsPage()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Switch), findsAtLeastNWidgets(1));
    await tester.enterText(find.byType(TextField).first, 'Parceiros eTem');
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('client-chat')), findsOneWidget);
    expect(find.byKey(const ValueKey('client-local')), findsNothing);
  });

  testWidgets('carousel advances automatically after its configured duration', (
    WidgetTester tester,
  ) async {
    await PromoBannerSettingsStore.save(
      PromoBannerSettings.create(
        enabledBannerIds: PromoBannerSettings.bannerIds,
        durationsSeconds: {
          for (final id in PromoBannerSettings.bannerIds) id: 1,
        },
      ),
    );
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: PromoBannersSection())),
    );
    await tester.pump();
    await tester.pump();

    final dots = find.byType(AnimatedContainer);
    expect(tester.getSize(dots.at(0)).width, 26);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(tester.getSize(dots.at(0)).width, 12);
    expect(tester.getSize(dots.at(1)).width, 26);
  });

  testWidgets('carousel call to action opens the selected product category', (
    WidgetTester tester,
  ) async {
    await PromoBannerSettingsStore.save(
      PromoBannerSettings.create(
        enabledBannerIds: {'local'},
        durationsSeconds: {'local': 5},
        actionLabels: {'local': 'Ver casa'},
        productCategories: {'local': 'Casa'},
      ),
    );
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: PromoBannersSection())),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ver casa'));
    await tester.pumpAndSettle();

    expect(find.text('Buscar Produtos'), findsOneWidget);
    expect(find.text('Cafeteira elétrica'), findsOneWidget);
    expect(find.text('Tênis casual branco'), findsNothing);
  });

  testWidgets('welcome content is vertically centered on taller screens', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(ETemApp(authGateway: authGateway));

    final contentTop = tester
        .getTopLeft(find.image(const AssetImage('assets/logo/etem-logo.png')))
        .dy;
    final contentBottom = tester.getBottomRight(find.text('Faça seu login')).dy;
    expect(
      (contentTop + contentBottom) / 2,
      closeTo(tester.view.physicalSize.height / 2, 20),
    );
  });

  testWidgets('login form is vertically centered on taller screens', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(ETemApp(authGateway: authGateway));
    await tester.tap(find.text('Começar agora'));
    await tester.pumpAndSettle();

    final card = find
        .ancestor(
          of: find.text('Acesse sua conta'),
          matching: find.byType(Container),
        )
        .first;
    final contentTop = tester.getTopLeft(find.byTooltip('Voltar')).dy;
    final contentBottom = tester.getBottomRight(card).dy;
    expect(
      (contentTop + contentBottom) / 2,
      closeTo(tester.view.physicalSize.height / 2, 25),
    );
  });

  testWidgets('product card highlights store and proximity', (
    WidgetTester tester,
  ) async {
    const product = Product(
      name: 'Tênis urbano',
      store: 'Loja Centro',
      category: 'Moda',
      neighborhood: 'Centro',
      distanceInKm: 1.2,
      oldPrice: 'R\$ 299',
      price: 'R\$ 199',
      discount: 33,
      city: 'Feira de Santana',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 214,
            height: 348,
            child: ProductCard(product: product),
          ),
        ),
      ),
    );

    expect(find.text('Loja Centro'), findsOneWidget);
    expect(find.textContaining('Centro · 1.2 km'), findsOneWidget);
    expect(find.text('Perguntar na loja'), findsOneWidget);
  });

  test('admin can create, toggle active state, configure banner and categories for seasonal campaign', () async {
    await CampaignsStore.init();
    expect(CampaignsStore.campaignsNotifier.value.isNotEmpty, isTrue);

    // Criação de temporada com opção de NÃO usar imagem e categorias definidas
    const newSeason = Campaign(
      id: 'campaign-primavera',
      title: 'Primavera',
      subtitle: 'Flores e moda',
      description: 'Ofertas da estação das flores',
      tag: 'Temporada de Primavera',
      headline: 'A Primavera chegou no eTem!',
      actionLabel: 'Ver flores',
      iconEmoji: '🌸',
      iconData: Icons.local_florist_rounded,
      accentColor: Color(0xFFEC4899),
      backgroundColor: Color(0xFFFDECEE),
      useBannerImage: false, // Não usar imagem (usa gradiente temático)
      bannerImageUrl: '',
      cardImageUrl: '',
      relatedCategories: ['Moda & Estilo', 'Beleza & Cuidados'],
      isActive: true,
    );

    await CampaignsStore.addCampaign(newSeason);
    expect(CampaignsStore.campaignsNotifier.value.any((c) => c.id == 'campaign-primavera'), isTrue);

    // Teste de desativação rápida pelo admin
    await CampaignsStore.toggleActive('campaign-primavera', false);
    final deactivated = CampaignsStore.campaignsNotifier.value.firstWhere((c) => c.id == 'campaign-primavera');
    expect(deactivated.isActive, isFalse);
    expect(CampaignsStore.activeCampaigns.any((c) => c.id == 'campaign-primavera'), isFalse);

    // Teste de reativação rápida pelo admin
    await CampaignsStore.toggleActive('campaign-primavera', true);
    final reactivated = CampaignsStore.campaignsNotifier.value.firstWhere((c) => c.id == 'campaign-primavera');
    expect(reactivated.isActive, isTrue);
    expect(reactivated.useBannerImage, isFalse);
    expect(reactivated.relatedCategories, contains('Moda & Estilo'));

    // Limpeza
    await CampaignsStore.deleteCampaign('campaign-primavera');
  });

  test('CEP lookup resolves address, coordinates, and distance in km', () async {
    final client = _FakeCepHttpClient(
      jsonEncode({
        'cep': '44077240',
        'state': 'BA',
        'city': 'Feira de Santana',
        'neighborhood': 'Santa Mônica',
        'street': 'Avenida João Durval Carneiro',
        'location': {
          'coordinates': {'latitude': '-12.2518', 'longitude': '-38.9438'},
        },
      }),
    );

    final result = await CepLocationService.lookupCep('44077240', client: client);
    expect(result, isNotNull);
    expect(result!.cep, '44077-240');
    expect(result.city, 'Feira de Santana');
    expect(result.neighborhood, 'Santa Mônica');

    final km = CepLocationService.haversineKm(
      result.coordinates.latitude,
      result.coordinates.longitude,
      -12.2640,
      -38.9650,
    );
    expect(km, greaterThan(2.0));
    expect(km, lessThan(3.5));
  });

  testWidgets('MainPage hides Ofertas em Destaque and orders Lojas before Temporadas', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    UserLocationStore.locationNotifier.value = const UserLocationState();

    await tester.pumpWidget(const MaterialApp(home: MainPage()));
    await tester.pump();

    expect(find.text('Ofertas em Destaque'), findsNothing);
    expect(find.text('Temporadas especiais'), findsNothing);
    expect(find.text('Lojas próximas de você'), findsOneWidget);
    expect(find.text('Temporadas em destaque'), findsOneWidget);

    final storesY = tester.getTopLeft(find.text('Lojas próximas de você')).dy;
    final seasonsY = tester.getTopLeft(find.text('Temporadas em destaque')).dy;
    expect(storesY, lessThan(seasonsY));
  });

  testWidgets('NearbyStoresCarousel recalculates store km and sorts by user CEP coordinates', (
    WidgetTester tester,
  ) async {
    const santaMonicaLocation = UserLocationState(
      postalCode: '44077-240',
      city: 'Feira de Santana',
      state: 'BA',
      neighborhood: 'Santa Mônica',
      latitude: -12.2518,
      longitude: -38.9438,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: NearbyStoresCarousel(
            products: [],
            city: 'Feira de Santana - BA',
            userLocation: santaMonicaLocation,
          ),
        ),
      ),
    );
    await tester.pump();

    // Casa & Conforto (-12.2578, -38.9585) fica mais próxima de Santa Mônica do que Moda & Estilo (-12.2640, -38.9650)
    final casaX = tester.getTopLeft(find.text('Casa & Conforto')).dx;
    final modaX = tester.getTopLeft(find.text('Moda & Estilo')).dx;
    expect(casaX, lessThan(modaX));
    expect(find.textContaining(' km'), findsAtLeastNWidgets(1));
  });

  testWidgets('Temporadas em destaque Ver todas opens list modal and fits cleanly above nav bar', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(414, 896);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    UserLocationStore.locationNotifier.value = const UserLocationState();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          extendBody: true,
          body: const MainPage(),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Container(
              height: 68,
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final seasonsBottom = tester
        .getBottomRight(find.byType(SeasonalCampaignsSection))
        .dy;
    final navBarTop = tester
        .getTopLeft(find.byType(SafeArea).last)
        .dy;
    expect(seasonsBottom, lessThan(navBarTop));

    // Verifica o espaçamento entre seções (20-24 px)
    final nearbyTop = tester.getTopLeft(find.byType(NearbyStoresCarousel)).dy;
    final seasonsTop = tester.getTopLeft(find.byType(SeasonalCampaignsSection)).dy;
    final nearbyBottom = tester.getBottomRight(find.byType(NearbyStoresCarousel)).dy;
    expect(nearbyTop, greaterThan(0));
    expect(seasonsTop - nearbyBottom, inInclusiveRange(20.0, 26.0));

    final seasonsHeaderY = tester
        .getTopLeft(find.text('Temporadas em destaque'))
        .dy;
    final viewAllButtons = find.text('Ver todas');
    expect(viewAllButtons, findsNWidgets(2));

    final seasonViewAll = viewAllButtons.last;
    expect(tester.getTopLeft(seasonViewAll).dy, closeTo(seasonsHeaderY, 24));

    // Garante que os cards de Temporadas em destaque estão maiores (>= 164 px)
    expect(
      tester.getSize(find.byType(SeasonCard).first).height,
      greaterThanOrEqualTo(164),
    );

    await tester.tap(seasonViewAll);
    await tester.pumpAndSettle();

    expect(find.byType(DraggableScrollableSheet), findsOneWidget);
    expect(find.textContaining('campanhas sazonais disponíveis'), findsOneWidget);
    expect(find.text('Verão'), findsAtLeastNWidgets(2));
  });

  testWidgets('NearbyStoresCarousel displays customer star ratings and sorts best-rated when Top is toggled', (
    WidgetTester tester,
  ) async {
    const santaMonicaLocation = UserLocationState(
      postalCode: '44077-240',
      city: 'Feira de Santana',
      state: 'BA',
      neighborhood: 'Santa Mônica',
      latitude: -12.2518,
      longitude: -38.9438,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: NearbyStoresCarousel(
            products: [],
            city: 'Feira de Santana - BA',
            userLocation: santaMonicaLocation,
          ),
        ),
      ),
    );
    await tester.pump();

    // Avaliações com estrelinha visíveis nos cards
    expect(find.byIcon(Icons.star_rounded), findsAtLeastNWidgets(1));
    expect(find.textContaining('4.9'), findsOneWidget);
    expect(find.textContaining('4.8'), findsOneWidget);

    // Por distância de Santa Mônica, Casa & Conforto (4.8) vem antes de Moda & Estilo (4.9)
    expect(
      tester.getTopLeft(find.text('Casa & Conforto')).dx,
      lessThan(tester.getTopLeft(find.text('Moda & Estilo')).dx),
    );

    // Ao ativar o filtro de mais bem avaliadas ("Top"), Moda & Estilo (4.9 ★) assume a liderança
    await tester.tap(find.text('Top').first);
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('Moda & Estilo')).dx,
      lessThan(tester.getTopLeft(find.text('Casa & Conforto')).dx),
    );

    // Submeter uma nova avaliação atualiza imediatamente a média da loja
    const customStore = StoreProfile(
      name: 'Loja Teste Estrela',
      products: [],
      neighborhood: 'Centro',
      city: 'Feira de Santana',
      distanceInKm: 0.5,
      ownerUid: 'test-rating-uid',
    );
    final updated = await StoreReviewsStore.submitReview(
      store: customStore,
      stars: 5,
      comment: 'Ótimo atendimento',
    );
    expect(updated.rating, 5.0);
    expect(updated.reviewCount, 1);
  });

  testWidgets('NearbyStoresCarousel uses store profile photo instead of product image', (
    WidgetTester tester,
  ) async {
    const storePhotoUrl = 'https://example.com/nike-store-profile.png';
    const productPhotoUrl = 'https://example.com/nike-sneaker-product.png';

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: NearbyStoresCarousel(
            products: [
              Product(
                id: 'p-nike-1',
                ownerUid: 'nike-owner',
                name: 'Tênis Runner',
                store: 'Nike',
                category: 'Esportes',
                neighborhood: 'Centro',
                distanceInKm: 0.9,
                oldPrice: 'R\$ 499,90',
                price: 'R\$ 399,90',
                discount: 20,
                city: 'Feira de Santana',
                imageUrl: productPhotoUrl,
                storeLogoUrl: storePhotoUrl,
              ),
              Product(
                id: 'p-sem-logo',
                ownerUid: 'sem-logo-owner',
                name: 'Camisa Polo',
                store: 'Alpha Modas',
                category: 'Moda',
                neighborhood: 'Centro',
                distanceInKm: 1.5,
                oldPrice: 'R\$ 129,90',
                price: 'R\$ 99,90',
                discount: 23,
                city: 'Feira de Santana',
                imageUrl: 'https://example.com/polo-product.png',
                storeLogoUrl: '',
              ),
            ],
            city: 'Feira de Santana - BA',
          ),
        ),
      ),
    );
    await tester.pump();

    final networkImages = tester
        .widgetList<Image>(find.byType(Image))
        .map((img) => img.image)
        .whereType<NetworkImage>()
        .map((ni) => ni.url)
        .toList();

    expect(networkImages, contains(storePhotoUrl));
    expect(networkImages, isNot(contains(productPhotoUrl)));
    expect(networkImages, isNot(contains('https://example.com/polo-product.png')));
    // Loja sem foto ou logo exibe placeholder elegante com ícone de loja.
    final alphaCard = find.ancestor(
      of: find.text('Alpha Modas'),
      matching: find.byType(InkWell),
    );
    expect(
      find.descendant(
        of: alphaCard,
        matching: find.byType(StorePlaceholderVisual),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: alphaCard,
        matching: find.byIcon(Icons.storefront_rounded),
      ),
      findsOneWidget,
    );
  });

  test('StoreImageClassifier differentiates company logos from storefront photos', () {
    const w = 16;
    const h = 16;

    // 1. Imagem PNG com fundo transparente e marca central escura -> logo.
    final transparentLogoBytes = Uint8List(w * h * 4);
    for (var y = 4; y < 12; y++) {
      for (var x = 4; x < 12; x++) {
        final i = (y * w + x) * 4;
        transparentLogoBytes[i] = 20;
        transparentLogoBytes[i + 1] = 20;
        transparentLogoBytes[i + 2] = 20;
        transparentLogoBytes[i + 3] = 255;
      }
    }
    final transparentResult = StoreImageClassifier.analyzeRgba(
      transparentLogoBytes,
      w,
      h,
    );
    expect(transparentResult.kind, StoreVisualKind.logo);
    expect(transparentResult.preferDarkBackdrop, isFalse);

    // 2. Imagem opaca com fundo branco uniforme nas bordas -> logo com fundo branco.
    final whiteBackdropLogoBytes = Uint8List(w * h * 4);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y * w + x) * 4;
        final isCenterMark = x >= 4 && x < 12 && y >= 4 && y < 12;
        whiteBackdropLogoBytes[i] = isCenterMark ? 12 : 255;
        whiteBackdropLogoBytes[i + 1] = isCenterMark ? 24 : 255;
        whiteBackdropLogoBytes[i + 2] = isCenterMark ? 28 : 255;
        whiteBackdropLogoBytes[i + 3] = 255;
      }
    }
    final whiteResult = StoreImageClassifier.analyzeRgba(
      whiteBackdropLogoBytes,
      w,
      h,
    );
    expect(whiteResult.kind, StoreVisualKind.logo);
    expect(whiteResult.backdropColor, Colors.white);

    // 3. Fotografia natural com bordas variadas e riqueza cromática -> photo.
    final photoBytes = Uint8List(w * h * 4);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y * w + x) * 4;
        photoBytes[i] = (x * 16 + y * 5) % 256;
        photoBytes[i + 1] = (y * 17 + x * 3) % 256;
        photoBytes[i + 2] = (x * 11 + y * 13 + 40) % 256;
        photoBytes[i + 3] = 255;
      }
    }
    final photoResult = StoreImageClassifier.analyzeRgba(photoBytes, w, h);
    expect(photoResult.kind, StoreVisualKind.photo);
  });

  testWidgets('NearbyStoresCarousel renders logos centered with contain and storefront photos with cover', (
    WidgetTester tester,
  ) async {
    const nikeLogoUrl = 'https://example.com/nike-logo.png';
    const facadePhotoUrl = 'https://images.unsplash.com/photo-1441986300917-64674bd600d8';

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: NearbyStoresCarousel(
            products: [
              Product(
                id: 'p-logo',
                ownerUid: 'owner-nike',
                name: 'Tênis Runner',
                store: 'Nike',
                category: 'Esportes',
                neighborhood: 'Centro',
                distanceInKm: 0.9,
                oldPrice: 'R\$ 499,90',
                price: 'R\$ 399,90',
                discount: 20,
                city: 'Feira de Santana',
                storeLogoUrl: nikeLogoUrl,
              ),
              Product(
                id: 'p-cover',
                ownerUid: 'owner-boutique',
                name: 'Jaqueta Jeans',
                store: 'Boutique Centro',
                category: 'Moda',
                neighborhood: 'Centro',
                distanceInKm: 1.4,
                oldPrice: 'R\$ 229,90',
                price: 'R\$ 179,90',
                discount: 21,
                city: 'Feira de Santana',
                storeLogoUrl: 'https://example.com/boutique-logo.png',
                storeCoverPhotoUrl: facadePhotoUrl,
              ),
            ],
            city: 'Feira de Santana - BA',
          ),
        ),
      ),
    );
    await tester.pump();

    final images = tester.widgetList<Image>(find.byType(Image)).toList();
    final logoImage = images.firstWhere(
      (img) => (img.image as NetworkImage).url == nikeLogoUrl,
    );
    final coverImage = images.firstWhere(
      (img) => (img.image as NetworkImage).url == facadePhotoUrl,
    );

    // Logo usa BoxFit.contain em área centralizada limitada, e fachada usa BoxFit.cover.
    expect(logoImage.fit, BoxFit.contain);
    expect(coverImage.fit, BoxFit.cover);
  });

  testWidgets('NearbyStoresCarousel fills width for single store and peeks next store when scrollable', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // 1. Apenas uma loja -> ocupa toda a largura disponível eliminando espaço vazio à direita.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: NearbyStoresCarousel(
            products: [
              Product(
                id: 'single-1',
                ownerUid: 'single-owner',
                name: 'Tênis',
                store: 'Loja Única',
                category: 'Esportes',
                neighborhood: 'Centro',
                distanceInKm: 0.9,
                oldPrice: 'R\$ 299,90',
                price: 'R\$ 249,90',
                discount: 17,
                city: 'Feira de Santana',
              ),
            ],
            city: 'Feira de Santana - BA',
          ),
        ),
      ),
    );
    await tester.pump();

    final singleCard = find.ancestor(
      of: find.text('Loja Única'),
      matching: find.byType(InkWell),
    ).first;
    expect(tester.getSize(singleCard).width, greaterThanOrEqualTo(340));

    // 2. Várias lojas -> exibe uma loja inteira e parte da próxima no carrossel horizontal.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: NearbyStoresCarousel(
            products: [],
            city: 'Feira de Santana - BA',
          ),
        ),
      ),
    );
    await tester.pump();

    final firstCard = find.ancestor(
      of: find.text('Moda & Estilo'),
      matching: find.byType(InkWell),
    ).first;
    final secondCard = find.ancestor(
      of: find.text('Eletrônicos FSA'),
      matching: find.byType(InkWell),
    ).first;
    expect(tester.getSize(firstCard).width, inInclusiveRange(200.0, 232.0));
    expect(tester.getTopLeft(secondCard).dx, lessThan(390.0));
    expect(tester.getBottomRight(secondCard).dx, greaterThan(390.0));
  });

  testWidgets('HomePage and MainPage adapt across iPhone XR, recent iPhones, and Samsung Galaxy without covering scrolled content', (
    WidgetTester tester,
  ) async {
    const viewports = <Size>[
      Size(414, 896), // iPhone XR / 11
      Size(390, 844), // iPhone 14 / 15 / 16
      Size(430, 932), // iPhone Pro Max
      Size(360, 800), // Samsung Galaxy compact
      Size(412, 915), // Samsung Galaxy S series
    ];

    UserLocationStore.locationNotifier.value = const UserLocationState();

    for (final viewport in viewports) {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(const MaterialApp(home: HomePage()));
      await tester.pump();

      expect(
        tester.takeException(),
        isNull,
        reason: 'Unexpected layout error on $viewport',
      );

      final homeScaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(homeScaffold.extendBody, isFalse);

      // O corpo visível do HomePage termina acima da barra de navegação flutuante.
      final mainPageRect = tester.getRect(find.byType(MainPage));
      final navBarRect = tester.getRect(find.byType(NavigationBar));
      expect(mainPageRect.bottom, lessThanOrEqualTo(navBarRect.top));

      // Banner hero permite até 3 linhas de descrição sem cortes prematuros.
      final natalCard = find.byType(CampaignHeroBannerCard);
      expect(natalCard, findsOneWidget);
    }

    // Verifica descrição completa do banner de Natal sem corte de 2 linhas.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 390,
            child: CampaignHeroBannerCard(
              campaign: PrebuiltSeasonalCampaigns.natal,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final descText = tester.widget<Text>(
      find.text(PrebuiltSeasonalCampaigns.natal.description),
    );
    expect(descText.maxLines, greaterThanOrEqualTo(3));

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

class _FakeCepHttpClient extends http.BaseClient {
  _FakeCepHttpClient(this.body);

  final String body;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }
}

class _FakeAuthGateway implements AuthGateway {
  final _controller = StreamController<AuthenticatedUser?>.broadcast();
  AuthenticatedUser? _user;
  AccountType? registeredAccountType;

  @override
  Stream<AuthenticatedUser?> get authStateChanges async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  Future<AuthenticatedUser> signIn({
    required String email,
    required String password,
  }) async {
    _user = AuthenticatedUser(
      uid: 'test-user',
      email: email,
      displayName: 'Pessoa Teste',
    );
    _controller.add(_user);
    return _user!;
  }

  @override
  Future<AuthenticatedUser> register({
    required String name,
    required String email,
    required String password,
    required AccountType accountType,
  }) async {
    registeredAccountType = accountType;
    _user = AuthenticatedUser(
      uid: 'test-user',
      email: email,
      displayName: name,
    );
    _controller.add(_user);
    return _user!;
  }

  @override
  Future<String> roleFor(String uid) async =>
      registeredAccountType?.role ?? 'customer';

  @override
  String? get currentUid => _user?.uid;

  @override
  Future<List<ManagedAccount>> listAdvertisers() async => const [];

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async {
    _user = null;
    _controller.add(null);
  }
}

class _FakeStoreRepository implements StoreManagementRepository {
  StoreAccountProfile profile = const StoreAccountProfile(
    name: 'Loja Exemplo',
    neighborhood: 'Centro',
    city: 'Feira de Santana',
    primaryColorValue: 0xFF3B82F6,
    secondaryColorValue: 0xFF172554,
    bannerTitle: 'Minha vitrine',
    bannerDescription: 'Novidades selecionadas pela loja.',
    categoryOrder: ['Casa', 'Moda'],
  );

  final List<Product> products = [];
  final List<Product> savedProducts = [];
  final List<String?> savedProductIds = [];
  final List<List<Product>> savedProductOrders = [];
  final Map<String, bool> publicationChanges = {};

  @override
  Future<StoreAccountProfile?> getProfile(String ownerUid) async => profile;

  @override
  Stream<StoreAccountProfile?> watchProfile(String ownerUid) =>
      Stream.value(profile);

  @override
  Stream<List<Product>> watchProductsForOwner(String ownerUid) =>
      Stream.value(List<Product>.unmodifiable(products));

  @override
  Stream<List<Product>> watchPublishedProductsForOwner(String ownerUid) =>
      Stream.value(
        List<Product>.unmodifiable(
          products.where((product) => product.published),
        ),
      );

  @override
  Stream<List<Product>> watchPublishedProducts() =>
      Stream.value(const <Product>[]);

  @override
  Future<void> saveProfile({
    required String ownerUid,
    required StoreAccountProfile profile,
  }) async {}

  @override
  Future<void> saveProduct(Product product, {String? productId}) async {
    savedProducts.add(product);
    savedProductIds.add(productId);
  }

  @override
  Future<void> saveProductOrder(List<Product> products) async {
    savedProductOrders.add(List<Product>.from(products));
  }

  @override
  Future<void> setProductPublished(String productId, bool published) async {
    publicationChanges[productId] = published;
  }

  @override
  Future<void> deleteProduct(String productId) async {}
}
