import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:etem/main.dart';
import 'package:etem/core/theme/app_theme.dart';
import 'package:etem/core/widgets/adaptive_logo_box.dart';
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
import 'package:etem/features/product_search/presentation/pages/store_profile_page.dart';
import 'package:etem/features/product_search/presentation/widgets/nearby_stores_carousel.dart';
import 'package:etem/features/product_search/presentation/widgets/nearby_stores_section.dart';
import 'package:etem/features/product_search/presentation/widgets/store_card_visual.dart';
import 'package:etem/features/product_search/presentation/widgets/etem_drawer.dart';
import 'package:etem/features/product_search/presentation/widgets/product_card.dart';
import 'package:etem/features/product_search/presentation/widgets/promo_banners_section.dart';
import 'package:etem/features/campaigns/domain/entities/campaign.dart';
import 'package:etem/features/campaigns/domain/entities/season_submission.dart';
import 'package:etem/features/campaigns/data/datasources/campaigns_store.dart';
import 'package:etem/features/campaigns/data/datasources/prebuilt_seasonal_campaigns.dart';
import 'package:etem/features/campaigns/data/repositories/season_submissions_repository.dart';
import 'package:etem/features/campaigns/presentation/pages/admin_season_review_page.dart';
import 'package:etem/features/campaigns/presentation/pages/merchant_seasons_page.dart';
import 'package:etem/features/campaigns/presentation/widgets/campaign_hero_banner.dart';
import 'package:etem/features/campaigns/presentation/widgets/seasonal_campaigns_section.dart';
import 'package:etem/features/chat/data/repositories/chat_repository.dart';
import 'package:etem/features/chat/domain/entities/chat_conversation.dart';
import 'package:etem/features/chat/domain/entities/chat_message.dart';
import 'package:etem/features/chat/presentation/pages/chat_room_page.dart';
import 'package:etem/features/chat/presentation/pages/conversations_list_page.dart';
import 'package:etem/features/communication/data/repositories/communication_repository.dart';
import 'package:etem/features/communication/domain/entities/admin_announcement.dart';
import 'package:etem/features/communication/domain/entities/app_notification.dart';
import 'package:etem/features/comparisons/data/comparisons_manager.dart';
import 'package:etem/features/sponsors/data/repositories/sponsor_repository.dart';
import 'package:etem/features/sponsors/domain/entities/sponsor.dart';
import 'package:etem/features/sponsors/presentation/pages/admin_sponsors_page.dart';
import 'package:etem/features/sponsors/presentation/pages/sponsor_profile_page.dart';
import 'package:etem/features/suppliers/data/repositories/supplier_repository.dart';
import 'package:etem/features/suppliers/domain/entities/supplier.dart';
import 'package:etem/features/suppliers/presentation/pages/admin_suppliers_page.dart';
import 'package:etem/features/suppliers/presentation/pages/supplier_profile_page.dart';
import 'package:etem/features/suppliers/presentation/pages/suppliers_catalog_page.dart';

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
    expect(find.text('Destaques'), findsOneWidget);
    await tester.tap(find.text('Categorias'));
    await tester.pumpAndSettle();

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

  test(
    'season lifecycle respects 7 states and blocks pre-launch public visibility',
    () {
      final now = DateTime(2026, 6, 10);

      const planned = Campaign(
        id: 's-planned',
        title: 'Dia dos Pais',
        subtitle: 'Em breve no comércio local',
        description: 'Campanha em planejamento',
        tag: 'Temporada',
        headline: 'Em breve',
        actionLabel: 'Ver',
        iconEmoji: '👔',
        iconData: Icons.card_giftcard_rounded,
        accentColor: Color(0xFF073B3A),
        backgroundColor: Color(0xFFEFF6F4),
        bannerImageUrl: '',
        cardImageUrl: '',
        lifecycleStatus: SeasonLifecycleStatus.planned,
      );
      expect(planned.effectiveLifecycleStatus(now), SeasonLifecycleStatus.planned);
      expect(planned.isOpenForRegistrations(now), isFalse);
      expect(planned.isPubliclyVisible(now), isFalse);

      const openReg = Campaign(
        id: 's-open',
        title: 'São João',
        subtitle: 'Moda, decoração e comidas típicas',
        description: 'Inscrições abertas aos lojistas',
        tag: 'Temporada',
        headline: 'São João',
        actionLabel: 'Explorar',
        iconEmoji: '🔥',
        iconData: Icons.local_fire_department_rounded,
        accentColor: Color(0xFFD97706),
        backgroundColor: Color(0xFFFFFBEB),
        bannerImageUrl: '',
        cardImageUrl: '',
        lifecycleStatus: SeasonLifecycleStatus.registrationsOpen,
      );
      expect(
        openReg.effectiveLifecycleStatus(now),
        SeasonLifecycleStatus.registrationsOpen,
      );
      expect(openReg.isOpenForRegistrations(now), isTrue);
      expect(openReg.isPubliclyVisible(now), isFalse);

      final scheduledFuture = Campaign(
        id: 's-sched-future',
        title: 'Natal Futuro',
        subtitle: 'Presentes de fim de ano',
        description: 'Programada para lançamento oficial futuro',
        tag: 'Natal',
        headline: 'Natal',
        actionLabel: 'Ver',
        iconEmoji: '🎄',
        iconData: Icons.card_giftcard_rounded,
        accentColor: const Color(0xFFE11D48),
        backgroundColor: const Color(0xFFFFF1F2),
        bannerImageUrl: '',
        cardImageUrl: '',
        lifecycleStatus: SeasonLifecycleStatus.published,
        launchDate: DateTime(2026, 12, 1),
      );
      expect(
        scheduledFuture.effectiveLifecycleStatus(now),
        SeasonLifecycleStatus.scheduled,
      );
      expect(scheduledFuture.isPubliclyVisible(now), isFalse);

      final launched = scheduledFuture.copyWith(
        launchDate: DateTime(2026, 6, 1),
        endDate: DateTime(2026, 6, 30),
      );
      expect(
        launched.effectiveLifecycleStatus(now),
        SeasonLifecycleStatus.published,
      );
      expect(launched.isPubliclyVisible(now), isTrue);

      final canceled = launched.copyWith(
        lifecycleStatus: SeasonLifecycleStatus.canceled,
      );
      expect(canceled.effectiveLifecycleStatus(now), SeasonLifecycleStatus.canceled);
      expect(canceled.isPubliclyVisible(now), isFalse);
    },
  );

  test(
    'season submissions, sponsors, chat, notifications and comparisons serialize safely',
    () async {
      expect(
        SeasonSubmission.buildId('season-1', 'prod-9'),
        'season-1_prod-9',
      );

      final sub = SeasonSubmission(
        id: SeasonSubmission.buildId('season-1', 'prod-9'),
        seasonId: 'season-1',
        seasonTitle: 'Verão',
        productId: 'prod-9',
        storeOwnerUid: 'merchant-1',
        storeName: 'Loja Centro',
        productName: 'Óculos de Sol',
        productPrice: 'R\$ 89,90',
        status: SubmissionStatus.changesRequested,
        reviewNote: 'Atualizar foto com fundo branco',
        submittedAt: DateTime(2026, 6, 10, 9, 30),
      );
      expect(sub.canMerchantResubmit, isTrue);
      expect(sub.copyWith(status: SubmissionStatus.approved).canMerchantResubmit, isFalse);

      final roundtripSub = SeasonSubmission.fromMap(sub.id, sub.toMap());
      expect(roundtripSub.productId, 'prod-9');
      expect(roundtripSub.storeOwnerUid, 'merchant-1');
      expect(roundtripSub.status, SubmissionStatus.changesRequested);
      expect(roundtripSub.reviewNote, 'Atualizar foto com fundo branco');

      final sponsor = Sponsor(
        id: 'sp-1',
        name: 'Mercado Bom Preço',
        badge: 'PATROCINADOR',
        title: 'Feirão Local',
        offerText: 'Até 30% OFF',
        targetType: SponsorTargetType.category,
        targetValue: 'Casa',
        startDate: DateTime(2026, 6, 1),
        endDate: DateTime(2026, 6, 30),
      );
      expect(sponsor.isVisibleAt(DateTime(2026, 6, 15)), isTrue);
      expect(sponsor.isVisibleAt(DateTime(2026, 7, 1)), isFalse);
      expect(Sponsor.fromMap('sp-1', sponsor.toMap()).targetValue, 'Casa');

      expect(
        ChatConversation.buildConversationId('cust-1', 'merch-2'),
        'cust-1_merch-2',
      );
      final conv = ChatConversation(
        id: 'cust-1_merch-2',
        participants: const ['cust-1', 'merch-2'],
        customerUid: 'cust-1',
        customerName: 'Ana',
        storeOwnerUid: 'merch-2',
        storeName: 'Loja Moda',
        unreadCounts: const {'cust-1': 0, 'merch-2': 2},
      );
      expect(conv.unreadCountFor('merch-2'), 2);
      expect(conv.counterpartyNameFor('cust-1'), 'Loja Moda');
      expect(conv.counterpartyNameFor('merch-2'), 'Ana');

      final msg = ChatMessage(
        id: 'm1',
        senderUid: 'cust-1',
        senderName: 'Ana',
        text: 'Ainda tem no tamanho M?',
        createdAt: DateTime(2026, 6, 10, 14, 0),
        productId: 'prod-1',
        productName: 'Camisa Linho',
      );
      expect(msg.hasProductReference, isTrue);
      expect(ChatMessage.fromMap('m1', msg.toMap()).productName, 'Camisa Linho');

      final announcement = AdminAnnouncement(
        id: 'ann-1',
        title: 'Inscrições Verão',
        body: 'Envie seus produtos até sexta.',
        targetType: AnnouncementTargetType.allAdvertisers,
        topic: AnnouncementTopic.registrationsOpen,
        createdByUid: 'admin-1',
        createdAt: DateTime(2026, 6, 10),
      );
      expect(
        AdminAnnouncement.fromMap('ann-1', announcement.toMap()).topic,
        AnnouncementTopic.registrationsOpen,
      );

      final notification = AppNotification(
        id: 'n-1',
        recipientUid: 'merch-2',
        title: 'Produto aprovado',
        body: 'Seu produto entrou na campanha',
        type: AppNotificationType.productApproved,
        createdAt: DateTime(2026, 6, 10),
      );
      expect(
        AppNotification.fromMap('n-1', notification.toMap()).type,
        AppNotificationType.productApproved,
      );

      ComparisonsManager.instance.clear();
      const prod = Product(
        id: 'cmp-1',
        name: 'Fone Bluetooth',
        store: 'Tech Feira',
        category: 'Eletrônicos',
        neighborhood: 'Centro',
        distanceInKm: 1.0,
        oldPrice: 'R\$ 199,00',
        price: 'R\$ 149,00',
        discount: 25,
        city: 'Feira de Santana',
      );
      expect(ComparisonsManager.instance.toggle(prod), isTrue);
      expect(ComparisonsManager.instance.isCompared(prod), isTrue);
      expect(ComparisonsManager.instance.toggle(prod), isFalse);
      expect(ComparisonsManager.instance.items, isEmpty);
    },
  );

  testWidgets(
    'EtemSideMenu organizes sections by role and displays sponsors carousel',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Sponsor? tappedSponsor;
      final sponsorRepo = _FakeSponsorDataSource([
        const Sponsor(
          id: 'sp-1',
          name: 'Ótica Visão',
          title: 'Ótica Visão',
          segment: 'Ótica & Saúde',
          offerText: 'Armações selecionadas com condição especial',
          description: 'Atendimento especializado em saúde visual desde 2014.',
          instagram: '@oticavisao',
          whatsapp: '75999112233',
          websiteUrl: 'https://oticavisao.com.br',
          targetType: SponsorTargetType.store,
          storeOwnerUid: 'owner-1',
        ),
        const Sponsor(
          id: 'sp-2',
          name: 'Studio Fit',
          title: 'Studio Fit',
          segment: 'Academia',
          offerText: 'Saúde e condicionamento no centro',
          description: 'Espaço completo para treinos funcionais e acompanhamento.',
          instagram: '@studiofit',
          targetType: SponsorTargetType.institutional,
          displayOrder: 1,
        ),
      ]);
      final chatRepo = _FakeChatDataSource();
      final commRepo = _FakeCommunicationDataSource();

      // Consumidor: vê seções padrão, patrocinador (1 por vez), botão Conhecer e Conhecer mais.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EtemSideMenu(
              user: const AuthenticatedUser(
                uid: 'u1',
                email: 'cliente@etem.com',
                displayName: 'Maria Silva',
              ),
              userRole: 'customer',
              sponsorDataSource: sponsorRepo,
              chatDataSource: chatRepo,
              communicationDataSource: commRepo,
              onTapSponsor: (s) => tappedSponsor = s,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Maria Silva'), findsOneWidget);
      expect(find.text('Consumidor'), findsOneWidget);
      expect(find.text('Início'), findsOneWidget);
      expect(find.text('Explorar produtos'), findsOneWidget);
      expect(find.text('Categorias'), findsOneWidget);
      expect(find.text('Lojas próximas'), findsOneWidget);
      expect(find.text('Fornecedores'), findsOneWidget);
      expect(find.text('Temporada em Destaque'), findsOneWidget);
      expect(find.text('Favoritos'), findsOneWidget);
      expect(find.text('Comparações salvas'), findsOneWidget);
      expect(find.text('Mensagens'), findsOneWidget);
      expect(find.text('Notificações'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Minha conta'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Minha conta'), findsOneWidget);
      expect(find.text('ÁREA DO LOJISTA'), findsNothing);
      expect(find.text('ADMINISTRAÇÃO'), findsNothing);
      expect(find.text('Ótica Visão'), findsOneWidget);
      expect(find.text('Conhecer'), findsOneWidget);
      expect(find.text('Conhecer mais'), findsOneWidget);

      await tester.tap(find.text('Ótica Visão'));
      await tester.pump();
      expect(tappedSponsor?.id, 'sp-1');

      // Botão "Conhecer mais" leva para Patrocinadores do eTem
      await tester.tap(find.text('Conhecer mais'));
      await tester.pumpAndSettle();
      expect(find.byType(SponsorProfilePage), findsOneWidget);
      expect(find.text('Patrocinadores do eTem'), findsOneWidget);
      expect(find.text('@oticavisao'), findsOneWidget);
      expect(find.text('Conhecer produtos'), findsOneWidget);
      expect(find.text('Conheça outros parceiros (2)'), findsOneWidget);

      // Seleciona patrocinador institucional puro (sem loja) e valida que "Conhecer produtos" não aparece
      await tester.scrollUntilVisible(
        find.text('Studio Fit').last,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Studio Fit').last);
      await tester.pumpAndSettle();
      expect(find.text('@studiofit'), findsOneWidget);
      expect(find.text('Conhecer produtos'), findsNothing);
      expect(tester.takeException(), isNull);

      Navigator.of(tester.element(find.byType(SponsorProfilePage))).pop();
      await tester.pumpAndSettle();

      // Lojista: vê Área do Lojista, não vê Administração.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EtemSideMenu(
              user: const AuthenticatedUser(
                uid: 'm1',
                email: 'loja@etem.com',
                displayName: 'Loja Central',
              ),
              userRole: 'advertiser',
              sponsorDataSource: sponsorRepo,
              chatDataSource: chatRepo,
              communicationDataSource: commRepo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Participar de temporadas'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('ÁREA DO LOJISTA'), findsOneWidget);
      expect(find.text('Participar de temporadas'), findsOneWidget);
      expect(find.text('ADMINISTRAÇÃO'), findsNothing);

      // Admin: vê Administração.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EtemSideMenu(
              user: const AuthenticatedUser(
                uid: 'a1',
                email: 'admin@etem.com',
                displayName: 'Admin eTem',
              ),
              userRole: 'admin',
              sponsorDataSource: sponsorRepo,
              chatDataSource: chatRepo,
              communicationDataSource: commRepo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Gestão de Temporadas'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('ADMINISTRAÇÃO'), findsOneWidget);
      expect(find.text('Gestão de Temporadas'), findsOneWidget);
      expect(find.text('Avaliar inscrições'), findsOneWidget);
      expect(find.text('Gestão de Fornecedores'), findsOneWidget);
    },
  );

  testWidgets(
    'Merchant participates without self-approval and Admin approves or rejects',
    (WidgetTester tester) async {
      final previousCampaigns = List<Campaign>.from(
        CampaignsStore.campaignsNotifier.value,
      );
      addTearDown(
        () => CampaignsStore.campaignsNotifier.value = previousCampaigns,
      );

      CampaignsStore.campaignsNotifier.value = [
        const Campaign(
          id: 'season-junina',
          title: 'São João Feira',
          subtitle: 'Festival junino nas lojas locais',
          description: 'Temporada com inscrições abertas',
          tag: 'São João',
          headline: 'Arraiá eTem',
          actionLabel: 'Ver',
          iconEmoji: '🔥',
          iconData: Icons.local_fire_department_rounded,
          accentColor: Color(0xFFD97706),
          backgroundColor: Color(0xFFFFFBEB),
          bannerImageUrl: '',
          cardImageUrl: '',
          lifecycleStatus: SeasonLifecycleStatus.registrationsOpen,
        ),
      ];

      final storeRepo = _FakeStoreRepository()
        ..products.add(
          const Product(
            id: 'prod-camisa',
            ownerUid: 'merchant-1',
            name: 'Camisa Xadrez',
            store: 'Moda Local',
            category: 'Moda',
            neighborhood: 'Centro',
            distanceInKm: 1.0,
            oldPrice: 'R\$ 99,00',
            price: 'R\$ 79,00',
            discount: 20,
            city: 'Feira de Santana',
          ),
        );
      final submissionsRepo = _FakeSeasonSubmissionsDataSource();

      // Área do lojista
      await tester.pumpWidget(
        MaterialApp(
          home: MerchantSeasonsPage(
            ownerUid: 'merchant-1',
            storeName: 'Moda Local',
            storeRepository: storeRepo,
            submissionsRepository: submissionsRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('São João Feira'), findsOneWidget);
      expect(find.text('Aprovar'), findsNothing);
      await tester.tap(find.text('Inscrever produtos'));
      await tester.pumpAndSettle();
      expect(find.text('Camisa Xadrez'), findsOneWidget);
      await tester.tap(find.text('Enviar'));
      await tester.pumpAndSettle();

      expect(submissionsRepo.submissions.length, 1);
      expect(submissionsRepo.submissions.first.status, SubmissionStatus.pending);

      // Área de avaliação administrativa
      await tester.pumpWidget(
        MaterialApp(
          home: AdminSeasonReviewPage(
            adminUid: 'admin-1',
            submissionsRepository: submissionsRepo,
            storeRepository: storeRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Camisa Xadrez'), findsOneWidget);
      expect(find.text('Aprovar'), findsOneWidget);
      await tester.tap(find.text('Aprovar'));
      await tester.pumpAndSettle();

      expect(
        submissionsRepo.submissions.first.status,
        SubmissionStatus.approved,
      );
    },
  );

  testWidgets(
    'ConversationsListPage and ChatRoomPage render messages and send new replies',
    (WidgetTester tester) async {
      final chatRepo = _FakeChatDataSource();
      const conv = ChatConversation(
        id: 'cust-1_merch-1',
        participants: ['cust-1', 'merch-1'],
        customerUid: 'cust-1',
        customerName: 'Lucas',
        storeOwnerUid: 'merch-1',
        storeName: 'Casa do Tênis',
        lastMessageText: 'Tem número 41?',
        lastSenderUid: 'cust-1',
        lastProductId: 'p-41',
        lastProductName: 'Tênis Runner',
        unreadCounts: {'cust-1': 0, 'merch-1': 1},
      );
      chatRepo.conversations.add(conv);
      chatRepo.messagesByConv[conv.id] = [
        ChatMessage(
          id: 'm1',
          senderUid: 'cust-1',
          senderName: 'Lucas',
          text: 'Tem número 41?',
          createdAt: DateTime(2026, 6, 10, 15, 10),
          productId: 'p-41',
          productName: 'Tênis Runner',
          productPrice: 'R\$ 229,90',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: ConversationsListPage(
            currentUid: 'merch-1',
            currentUserName: 'Casa do Tênis',
            currentUserRole: 'advertiser',
            repository: chatRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lucas'), findsOneWidget);
      expect(find.textContaining('Tênis Runner'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);

      await tester.tap(find.text('Lucas'));
      await tester.pumpAndSettle();

      expect(find.byType(ChatRoomPage), findsOneWidget);
      expect(find.text('Tem número 41?'), findsOneWidget);
    },
  );

  testWidgets(
    'AdminSponsorsPage 4-step wizard creates institutional sponsor with segment, channels and gallery',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final sponsorRepo = _FakeSponsorDataSource([]);

      await tester.pumpWidget(
        MaterialApp(home: AdminSponsorsPage(repository: sponsorRepo)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Novo patrocinador'));
      await tester.pumpAndSettle();

      // Etapa 1: Identidade & Segmento (marca/profissional de qualquer segmento)
      expect(find.text('Etapa 1 de 4'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'Nome da marca, empresa ou profissional *',
        ),
        'Academia Energia',
      );
      await tester.tap(find.text('Academia'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.widgetWithText(
          TextFormField,
          'Sobre a marca ou profissional (perfil completo)',
        ),
      );
      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'Sobre a marca ou profissional (perfil completo)',
        ),
        'Treinos personalizados e bem-estar na cidade.',
      );
      await tester.ensureVisible(find.text('DESTAQUE'));
      await tester.tap(find.text('DESTAQUE'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Próxima etapa'));
      await tester.pumpAndSettle();

      // Etapa 2: Canais diretos (Instagram, WhatsApp, Site) e prévia ao vivo
      expect(find.text('Etapa 2 de 4'), findsOneWidget);
      expect(find.text('PRÉVIA NO MENU LATERAL'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Instagram (opcional)'),
        '@academiaenergia',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'WhatsApp (opcional)'),
        '75999881122',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Site oficial (opcional)'),
        'energiafit.com.br',
      );

      await tester.tap(find.text('Próxima etapa'));
      await tester.pumpAndSettle();

      // Etapa 3: Fotos & Galeria
      expect(find.text('Etapa 3 de 4'), findsOneWidget);
      expect(find.text('GALERIA DE FOTOS E CAMPANHAS'), findsOneWidget);
      await tester.tap(find.text('Próxima etapa'));
      await tester.pumpAndSettle();

      // Etapa 4: Ordem & Publicação e salvar
      expect(find.text('Etapa 4 de 4'), findsOneWidget);
      await tester.tap(find.text('Salvar patrocinador'));
      await tester.pumpAndSettle();

      expect(sponsorRepo.saved.length, 1);
      final created = sponsorRepo.saved.single;
      expect(created.name, 'Academia Energia');
      expect(created.segment, 'Academia');
      expect(created.badge, 'DESTAQUE');
      expect(created.actionLabel, 'Conhecer');
      expect(
        created.instagramUri.toString(),
        'https://instagram.com/academiaenergia',
      );
      expect(created.whatsappUri.toString(), 'https://wa.me/5575999881122');
      expect(created.websiteUri.toString(), 'https://energiafit.com.br');
      expect(created.hasLinkedStore, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SponsorProfilePage launches Instagram, WhatsApp, Site and optional Conhecer produtos',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final launched = <Uri>[];
      Sponsor? openedStoreSponsor;
      const clinicSponsor = Sponsor(
        id: 'clinic-1',
        name: 'Clínica Vida',
        segment: 'Clínica',
        description: 'Atendimento multidisciplinar humanizado.',
        instagram: '@clinicavida',
        whatsapp: '75988776655',
        websiteUrl: 'https://clinicavida.com.br',
        storeOwnerUid: 'owner-clinic',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: SponsorProfilePage(
            sponsors: const [clinicSponsor],
            initialSponsor: clinicSponsor,
            urlLauncher: (uri) async {
              launched.add(uri);
              return true;
            },
            onOpenStoreProducts: (s) => openedStoreSponsor = s,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('@clinicavida'));
      await tester.pumpAndSettle();
      expect(launched.last.toString(), 'https://instagram.com/clinicavida');

      await tester.tap(find.text('WhatsApp'));
      await tester.pumpAndSettle();
      expect(launched.last.toString(), 'https://wa.me/5575988776655');

      await tester.tap(find.text('Visitar site'));
      await tester.pumpAndSettle();
      expect(launched.last.toString(), 'https://clinicavida.com.br');

      await tester.ensureVisible(find.text('Conhecer produtos'));
      await tester.tap(find.text('Conhecer produtos'));
      await tester.pumpAndSettle();
      expect(openedStoreSponsor?.id, 'clinic-1');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'StoreProfilePage adapts to light/dark themes, opens Maps/Waze links, and filters 3 tabs cleanly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final launchedUris = <Uri>[];
      const store = StoreProfile(
        name: 'Nike',
        ownerUid: 'nike-owner-uid',
        address: 'Av. Getúlio Vargas, 500',
        neighborhood: 'Centro',
        city: 'Feira de Santana',
        latitude: -12.2664,
        longitude: -38.9663,
        distanceInKm: 0.9,
        description:
            'Calçados, Vestuários e Acessórios para Todos os Estilos.',
        featuredProductIds: ['nike-1'],
        products: [
          Product(
            id: 'nike-1',
            ownerUid: 'nike-owner-uid',
            name: 'Tênis Runner Pro',
            store: 'Nike',
            category: 'Calçados',
            neighborhood: 'Centro',
            distanceInKm: 0.9,
            oldPrice: 'R\$ 399,90',
            price: 'R\$ 299,90',
            discount: 25,
            city: 'Feira de Santana',
          ),
          Product(
            id: 'nike-2',
            ownerUid: 'nike-owner-uid',
            name: 'Jaqueta Corta Vento',
            store: 'Nike',
            category: 'Moda',
            neighborhood: 'Centro',
            distanceInKm: 0.9,
            oldPrice: '',
            price: 'R\$ 249,90',
            discount: 0,
            city: 'Feira de Santana',
          ),
        ],
      );

      // Verifica tema escuro (darkTheme) e cabeçalho + Aba 1 Destaques
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: StoreProfilePage(
            store: store,
            urlLauncher: (uri) async {
              launchedUris.add(uri);
              return true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, const Color(0xFF051F20));

      final visualFinder = find.byType(StoreCardVisual);
      expect(visualFinder, findsOneWidget);
      final visualSize = tester.getSize(visualFinder);
      expect(visualSize.height, closeTo(108.0, 2.0));
      expect(visualSize.width, greaterThan(300.0));

      expect(find.text('Nike'), findsOneWidget);
      expect(find.text('Destaques'), findsOneWidget);
      expect(find.text('Categorias'), findsOneWidget);
      expect(find.text('Sobre a Loja'), findsOneWidget);
      expect(find.text('Produtos em destaque'), findsOneWidget);
      // Na Aba 1, apenas o item destacado aparece visível inicialmente antes de ir para Categorias
      expect(find.text('Ver todos os produtos (2)'), findsOneWidget);
      expect(find.text('Conversar'), findsOneWidget);
      expect(find.text('Seguir'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Clicar na localização abre opções de Google Maps e Waze sem API paga
      await tester.tap(find.textContaining('Av. Getúlio Vargas, 500'));
      await tester.pumpAndSettle();
      expect(find.text('Abrir no Google Maps'), findsOneWidget);
      expect(find.text('Abrir no Waze'), findsOneWidget);

      await tester.tap(find.text('Abrir no Google Maps'));
      await tester.pumpAndSettle();
      expect(launchedUris.last.toString(), contains('google.com/maps/search/'));
      expect(launchedUris.last.toString(), contains('-12.2664,-38.9663'));

      // Abre novamente para testar Waze
      await tester.tap(find.textContaining('Av. Getúlio Vargas, 500'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abrir no Waze'));
      await tester.pumpAndSettle();
      expect(launchedUris.last.toString(), contains('waze.com/ul?ll=-12.2664,-38.9663'));

      // Navega para Aba 2 Categorias e filtra por categoria + busca dinâmica
      await tester.ensureVisible(find.text('Categorias'));
      await tester.tap(find.text('Categorias'));
      await tester.pumpAndSettle();
      expect(find.text('Pesquisar categoria ou produto...'), findsOneWidget);

      await tester.ensureVisible(find.text('Moda').first);
      await tester.tap(find.text('Moda').first);
      await tester.pumpAndSettle();
      expect(find.text('1 produto encontrado'), findsOneWidget);
      expect(find.text('Jaqueta Corta Vento'), findsOneWidget);
      expect(find.text('Tênis Runner Pro'), findsNothing);

      // Navega para Aba 3 Sobre a Loja (informações e avaliações)
      await tester.ensureVisible(find.text('Sobre a Loja'));
      await tester.tap(find.text('Sobre a Loja'));
      await tester.pumpAndSettle();
      expect(find.text('Endereço da loja'), findsOneWidget);
      expect(find.text('Avaliações de clientes'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'StoreProfileWizardSheet divides store customization into 5 clean steps on narrow screens',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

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

      await tester.tap(find.text('Personalizar'));
      await tester.pumpAndSettle();

      // Etapa 1: Identidade
      expect(find.text('Personalizar Loja e Perfil'), findsOneWidget);
      expect(find.text('Etapa 1 de 5'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).first,
        'Nova Loja Calçados',
      );
      await tester.tap(find.text('Próxima etapa'));
      await tester.pumpAndSettle();

      // Etapa 2: Localização & CEP
      expect(find.text('Etapa 2 de 5'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Bairro *'),
        'Calumbi',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Cidade *'),
        'Feira de Santana',
      );
      await tester.tap(find.text('Próxima etapa'));
      await tester.pumpAndSettle();

      // Etapa 3: Visual & Marca
      expect(find.text('Etapa 3 de 5'), findsOneWidget);
      expect(find.text('PRÉVIA EM TEMPO REAL'), findsOneWidget);
      expect(find.text('Logotipo da Loja (Marca)'), findsOneWidget);
      await tester.tap(find.text('Próxima etapa'));
      await tester.pumpAndSettle();

      // Etapa 4: História & Equipe
      expect(find.text('Etapa 4 de 5'), findsOneWidget);
      await tester.tap(find.text('Próxima etapa'));
      await tester.pumpAndSettle();

      // Etapa 5: Vitrine & Destaques -> Salvar loja
      expect(find.text('Etapa 5 de 5'), findsOneWidget);
      await tester.tap(find.text('Salvar loja'));
      await tester.pumpAndSettle();

      expect(repository.savedProfiles, hasLength(1));
      expect(repository.savedProfiles.single.name, 'Nova Loja Calçados');
      expect(repository.savedProfiles.single.neighborhood, 'Calumbi');
      expect(repository.savedProfiles.single.city, 'Feira de Santana');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SuppliersCatalogPage opens SupplierProfilePage with videos, story milestones and leaders',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const originalSupplier = Supplier(
        id: 'sup-1',
        name: 'Distribuidora Sol Atacado',
        segment: 'Moda & Calçados',
        foundedYear: '2016',
        headline: 'Reposicao agil no varejo local.',
        institutionalStory:
            'Nascemos no polo regional com entrega expressa para lojistas.',
        address: 'Av. Senhor dos Passos, 200',
        neighborhood: 'Centro',
        city: 'Feira de Santana',
        state: 'BA',
        latitude: -12.2664,
        longitude: -38.9663,
        phone: '(75) 99988-7766',
        whatsapp: '5575999887766',
        videos: [
          SupplierVideo(
            id: 'v1',
            title: 'Tour na Fabrica',
            description: 'Mostrando nosso estoque e separacao.',
            videoUrl: 'https://www.youtube.com/watch?v=abc123XYZ00',
            durationLabel: '02:10',
          ),
        ],
        milestones: [
          SupplierMilestone(
            year: '2016',
            title: 'Inicio das operacoes',
            description: 'Primeiro centro de distribuicao.',
          ),
        ],
        leaders: [
          SupplierLeader(
            name: 'Marcos Almeida',
            role: 'Diretor Comercial',
            department: 'Atacado',
            phone: '(75) 99988-7766',
            email: 'marcos@solatacado.com.br',
          ),
        ],
      );

      final restored = Supplier.fromMap('sup-1', originalSupplier.toMap());
      expect(restored.name, 'Distribuidora Sol Atacado');
      expect(
        restored.videos.single.effectiveThumbnailUrl,
        'https://img.youtube.com/vi/abc123XYZ00/hqdefault.jpg',
      );
      expect(restored.milestones.single.year, '2016');
      expect(restored.leaders.single.name, 'Marcos Almeida');

      final launched = <Uri>[];
      final repo = _FakeSupplierDataSource([restored]);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: SuppliersCatalogPage(
            repository: repo,
            urlLauncher: (uri) async {
              launched.add(uri);
              return true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Distribuidora Sol Atacado'), findsOneWidget);
      expect(find.text('1 vídeo'), findsOneWidget);
      await tester.tap(find.text('Ver perfil →'));
      await tester.pumpAndSettle();

      expect(find.byType(SupplierProfilePage), findsOneWidget);
      expect(find.text('Perfil do fornecedor'), findsOneWidget);
      expect(find.text('Espaço de Vídeo'), findsOneWidget);
      expect(find.text('Tour na Fabrica'), findsOneWidget);

      await tester.ensureVisible(find.text('Assistir vídeo'));
      await tester.tap(find.text('Assistir vídeo'));
      await tester.pumpAndSettle();
      expect(launched.last.toString(), contains('youtube.com/watch?v=abc123XYZ00'));

      // Seções de Histórias & Responsáveis
      await tester.scrollUntilVisible(
        find.text('Inicio das operacoes'),
        260,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Nossa História'), findsOneWidget);
      expect(find.text('Marcos da Trajetória'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Marcos Almeida'),
        260,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Responsáveis & Diretoria'), findsOneWidget);
      expect(find.text('Marcos Almeida'), findsOneWidget);
      expect(find.text('Diretor Comercial · Atacado'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AdminSuppliersPage 5-step wizard creates supplier with video, milestone and leader',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeSupplierDataSource([]);
      await tester.pumpWidget(
        MaterialApp(home: AdminSuppliersPage(repository: repo)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Novo fornecedor'));
      await tester.pumpAndSettle();

      // Etapa 1: Empresa & Local
      expect(find.text('Etapa 1 de 5'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nome do fornecedor *'),
        'Atacado Bahia',
      );
      await tester.ensureVisible(
        find.widgetWithText(TextFormField, 'Cidade *'),
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Cidade *'),
        'Feira de Santana',
      );
      await tester.tap(find.text('Próxima etapa'));
      await tester.pumpAndSettle();

      // Etapa 2: Vídeos
      expect(find.text('Etapa 2 de 5'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Título do vídeo'),
        'Video Galpao',
      );
      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'Link do vídeo (YouTube, Reels ou MP4)',
        ),
        'https://youtu.be/xyz98765432',
      );
      await tester.tap(find.text('Próxima etapa'));
      await tester.pumpAndSettle();

      // Etapa 3: Histórias & Marcos
      expect(find.text('Etapa 3 de 5'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'História completa da empresa'),
        'Atuando no mercado atacadista desde 2019.',
      );
      await tester.ensureVisible(find.widgetWithText(TextFormField, 'Ano'));
      await tester.enterText(find.widgetWithText(TextFormField, 'Ano'), '2019');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Título do marco'),
        'Abertura da sede',
      );
      await tester.tap(find.text('Próxima etapa'));
      await tester.pumpAndSettle();

      // Etapa 4: Responsáveis
      expect(find.text('Etapa 4 de 5'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nome completo'),
        'Ana Paula',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Cargo'),
        'Diretora Geral',
      );
      await tester.tap(find.text('Próxima etapa'));
      await tester.pumpAndSettle();

      // Etapa 5: Publicação & Resumo
      expect(find.text('Etapa 5 de 5'), findsOneWidget);
      expect(find.text('1 vídeo(s)'), findsOneWidget);
      expect(find.text('1 marco(s)'), findsOneWidget);
      expect(find.text('1 responsável(is)'), findsOneWidget);

      await tester.tap(find.text('Salvar fornecedor'));
      await tester.pumpAndSettle();

      expect(repo.saved, hasLength(1));
      final created = repo.saved.single;
      expect(created.name, 'Atacado Bahia');
      expect(created.city, 'Feira de Santana');
      expect(created.videos.single.title, 'Video Galpao');
      expect(
        created.videos.single.effectiveThumbnailUrl,
        'https://img.youtube.com/vi/xyz98765432/hqdefault.jpg',
      );
      expect(created.milestones.single.year, '2019');
      expect(created.milestones.single.title, 'Abertura da sede');
      expect(created.leaders.single.name, 'Ana Paula');
      expect(created.leaders.single.role, 'Diretora Geral');
      expect(tester.takeException(), isNull);
    },
  );

  test('AdaptiveLogoBox eliminates white borders for rectangular and wide dark logos', () {
    // 1. Retângulo escuro centralizado (estilo Nike 32x20) -> preenche toda moldura com BoxFit.cover sem branco.
    const w = 32;
    const h = 20;
    final darkRectBytes = Uint8List(w * h * 4);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y * w + x) * 4;
        final isMark = x >= 10 && x < 22 && y >= 6 && y < 14;
        darkRectBytes[i] = isMark ? 245 : 32;
        darkRectBytes[i + 1] = isMark ? 245 : 34;
        darkRectBytes[i + 2] = isMark ? 245 : 36;
        darkRectBytes[i + 3] = 255;
      }
    }
    final rectAnalysis = StoreImageClassifier.analyzeRgba(
      darkRectBytes,
      w,
      h,
      naturalAspectRatio: 1.6,
    );
    expect(rectAnalysis.hasSafeHorizontalTrim, isTrue);
    expect(rectAnalysis.edgeColor, const Color(0xFF202224));

    final rectPresentation = AdaptiveLogoBox.resolvePresentation(
      analysis: rectAnalysis,
      isDark: true,
      boxSize: 56,
    );
    expect(rectPresentation.fit, BoxFit.cover);
    expect(rectPresentation.padding, EdgeInsets.zero);
    expect(rectPresentation.backdropColor, const Color(0xFF202224));

    // 2. Banner largo com letras próximas às bordas (aspecto 3:1) -> usa BoxFit.contain sem cortar texto, mas com cor da própria borda (zero barras brancas).
    const wideW = 48;
    const wideH = 16;
    final wideWordmarkBytes = Uint8List(wideW * wideH * 4);
    for (var y = 0; y < wideH; y++) {
      for (var x = 0; x < wideW; x++) {
        final i = (y * wideW + x) * 4;
        final isText = x >= 2 && x < 46 && y >= 5 && y < 11;
        wideWordmarkBytes[i] = isText ? 255 : 14;
        wideWordmarkBytes[i + 1] = isText ? 255 : 52;
        wideWordmarkBytes[i + 2] = isText ? 255 : 55;
        wideWordmarkBytes[i + 3] = 255;
      }
    }
    final wideAnalysis = StoreImageClassifier.analyzeRgba(
      wideWordmarkBytes,
      wideW,
      wideH,
      naturalAspectRatio: 3.0,
    );
    expect(wideAnalysis.hasSafeHorizontalTrim, isFalse);
    final widePresentation = AdaptiveLogoBox.resolvePresentation(
      analysis: wideAnalysis,
      isDark: true,
      boxSize: 56,
    );
    expect(widePresentation.fit, BoxFit.contain);
    expect(widePresentation.padding, EdgeInsets.zero);
    expect(widePresentation.backdropColor, const Color(0xFF0E3437));

    // 3. PNG transparente com traço claro -> fundo escuro automático.
    const sq = 16;
    final whiteTransparentBytes = Uint8List(sq * sq * 4);
    for (var y = 4; y < 12; y++) {
      for (var x = 4; x < 12; x++) {
        final i = (y * sq + x) * 4;
        whiteTransparentBytes[i] = 248;
        whiteTransparentBytes[i + 1] = 248;
        whiteTransparentBytes[i + 2] = 248;
        whiteTransparentBytes[i + 3] = 255;
      }
    }
    final whiteIconAnalysis = StoreImageClassifier.analyzeRgba(
      whiteTransparentBytes,
      sq,
      sq,
    );
    final whiteIconPresentation = AdaptiveLogoBox.resolvePresentation(
      analysis: whiteIconAnalysis,
      isDark: false,
      boxSize: 56,
    );
    expect(whiteIconPresentation.fit, BoxFit.contain);
    expect(whiteIconPresentation.backdropColor, const Color(0xFF0E3437));
  });

  testWidgets('StoreProfilePage in dark mode uses AdaptiveLogoBox without white container padding', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _FakeStoreRepository();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        home: StoreProfilePage(
          repository: repo,
          isOwnerMode: true,
          store: const StoreProfile(
            name: 'Nike',
            neighborhood: 'Calumbi',
            city: 'Feira de Santana',
            distanceInKm: 0.9,
            description: 'Calçados, Vestuários e Acessórios.',
            logoUrl: 'https://example.com/nike-dark-logo.png',
            products: [],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(AdaptiveLogoBox), findsOneWidget);
    final adaptiveBox = tester.widget<AdaptiveLogoBox>(
      find.byType(AdaptiveLogoBox),
    );
    expect(adaptiveBox.size, 56);
    expect(adaptiveBox.imageUrl, 'https://example.com/nike-dark-logo.png');

    // Garante que em modo escuro a moldura inicial não força branco (#FFF4F7F6).
    final container = tester.widget<Container>(
      find.descendant(
        of: find.byType(AdaptiveLogoBox),
        matching: find.byType(Container),
      ),
    );
    final decoration = container.decoration as BoxDecoration;
    expect(decoration.color, isNot(const Color(0xFFF4F7F6)));
    expect(tester.takeException(), isNull);
  });
}

class _FakeSupplierDataSource implements SupplierDataSource {
  _FakeSupplierDataSource(this.items);

  final List<Supplier> items;
  final List<Supplier> saved = [];

  @override
  Stream<List<Supplier>> watchSuppliers({bool activeOnly = false}) =>
      Stream.value(items);

  @override
  Future<void> saveSupplier(Supplier supplier) async {
    saved.add(supplier);
  }

  @override
  Future<void> toggleSupplierActive(String supplierId, bool isActive) async {}

  @override
  Future<void> deleteSupplier(String supplierId) async {}
}

class _FakeSponsorDataSource implements SponsorDataSource {
  _FakeSponsorDataSource(this.items);

  final List<Sponsor> items;
  final List<Sponsor> saved = [];

  @override
  Stream<List<Sponsor>> watchSponsors({bool activeOnly = false}) =>
      Stream.value(items);

  @override
  Future<void> saveSponsor(Sponsor sponsor) async {
    saved.add(sponsor);
  }

  @override
  Future<void> toggleSponsorActive(String sponsorId, bool isActive) async {}

  @override
  Future<void> deleteSponsor(String sponsorId) async {}
}

class _FakeChatDataSource implements ChatDataSource {
  final List<ChatConversation> conversations = [];
  final Map<String, List<ChatMessage>> messagesByConv = {};

  @override
  Stream<List<ChatConversation>> watchUserConversations(String uid) =>
      Stream.value(
        conversations.where((c) => c.participants.contains(uid)).toList(),
      );

  @override
  Stream<int> watchUnreadMessagesCount(String uid) => Stream.value(
    conversations.fold<int>(0, (acc, c) => acc + c.unreadCountFor(uid)),
  );

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) =>
      Stream.value(messagesByConv[conversationId] ?? const []);

  @override
  Future<ChatConversation> getOrCreateConversation({
    required String customerUid,
    required String customerName,
    required String storeOwnerUid,
    required String storeName,
    String storeLogoUrl = '',
    Product? initialProduct,
  }) async {
    return conversations.firstWhere(
      (c) =>
          c.id == ChatConversation.buildConversationId(customerUid, storeOwnerUid),
      orElse: () {
        final created = ChatConversation(
          id: ChatConversation.buildConversationId(customerUid, storeOwnerUid),
          participants: [customerUid, storeOwnerUid],
          customerUid: customerUid,
          customerName: customerName,
          storeOwnerUid: storeOwnerUid,
          storeName: storeName,
          storeLogoUrl: storeLogoUrl,
        );
        conversations.add(created);
        return created;
      },
    );
  }

  @override
  Future<void> sendMessage({
    required ChatConversation conversation,
    required String senderUid,
    required String senderName,
    required String text,
    Product? product,
  }) async {
    final list = messagesByConv.putIfAbsent(conversation.id, () => []);
    list.add(
      ChatMessage(
        id: 'm-${list.length + 1}',
        senderUid: senderUid,
        senderName: senderName,
        text: text,
        createdAt: DateTime.now(),
        productId: product?.id ?? '',
        productName: product?.name ?? '',
      ),
    );
  }

  @override
  Future<void> markConversationRead({
    required String conversationId,
    required String uid,
  }) async {}
}

class _FakeCommunicationDataSource implements CommunicationDataSource {
  @override
  Stream<List<AppNotification>> watchUserNotifications(String recipientUid) =>
      Stream.value(const []);

  @override
  Stream<int> watchUnreadNotificationsCount(String recipientUid) =>
      Stream.value(0);

  @override
  Future<void> markNotificationRead(String notificationId) async {}

  @override
  Future<void> markAllNotificationsRead(String recipientUid) async {}

  @override
  Stream<List<AdminAnnouncement>> watchAnnouncements({
    required String userRole,
    String? userUid,
  }) => Stream.value(const []);

  @override
  Future<void> publishAnnouncement(AdminAnnouncement announcement) async {}

  @override
  Future<void> createNotification(AppNotification notification) async {}
}

class _FakeSeasonSubmissionsDataSource implements SeasonSubmissionsDataSource {
  final List<SeasonSubmission> submissions = [];
  final _ctrl = StreamController<List<SeasonSubmission>>.broadcast();

  void _emit() => _ctrl.add(List.unmodifiable(submissions));

  @override
  Stream<List<SeasonSubmission>> watchMerchantSubmissions(String ownerUid) async* {
    yield submissions.where((s) => s.storeOwnerUid == ownerUid).toList();
    yield* _ctrl.stream.map(
      (all) => all.where((s) => s.storeOwnerUid == ownerUid).toList(),
    );
  }

  @override
  Stream<List<SeasonSubmission>> watchAllSubmissions({String? seasonId}) async* {
    yield submissions
        .where((s) => seasonId == null || s.seasonId == seasonId)
        .toList();
    yield* _ctrl.stream.map(
      (all) =>
          all.where((s) => seasonId == null || s.seasonId == seasonId).toList(),
    );
  }

  @override
  Future<void> submitProduct({
    required Campaign season,
    required Product product,
  }) async {
    submissions.add(
      SeasonSubmission(
        id: SeasonSubmission.buildId(season.id, product.id),
        seasonId: season.id,
        seasonTitle: season.title,
        productId: product.id,
        storeOwnerUid: product.ownerUid,
        storeName: product.store,
        productName: product.name,
        productCategory: product.category,
        productPrice: product.price,
        productImageUrl: product.imageUrl,
        submittedAt: DateTime.now(),
      ),
    );
    _emit();
  }

  @override
  Future<void> resubmitProduct({
    required SeasonSubmission submission,
    Product? refreshedProduct,
  }) async {
    final idx = submissions.indexWhere((s) => s.id == submission.id);
    if (idx != -1) {
      submissions[idx] = submission.copyWith(status: SubmissionStatus.pending);
      _emit();
    }
  }

  @override
  Future<void> approveSubmission({
    required SeasonSubmission submission,
    required String adminUid,
  }) async {
    final idx = submissions.indexWhere((s) => s.id == submission.id);
    if (idx != -1) {
      submissions[idx] = submission.copyWith(
        status: SubmissionStatus.approved,
        reviewedByUid: adminUid,
      );
      _emit();
    }
  }

  @override
  Future<void> rejectSubmission({
    required SeasonSubmission submission,
    required String adminUid,
    required String reason,
  }) async {
    final idx = submissions.indexWhere((s) => s.id == submission.id);
    if (idx != -1) {
      submissions[idx] = submission.copyWith(
        status: SubmissionStatus.rejected,
        rejectionReason: reason,
        reviewedByUid: adminUid,
      );
      _emit();
    }
  }

  @override
  Future<void> requestChanges({
    required SeasonSubmission submission,
    required String adminUid,
    required String note,
  }) async {
    final idx = submissions.indexWhere((s) => s.id == submission.id);
    if (idx != -1) {
      submissions[idx] = submission.copyWith(
        status: SubmissionStatus.changesRequested,
        reviewNote: note,
        reviewedByUid: adminUid,
      );
      _emit();
    }
  }

  @override
  Future<void> addProductManuallyByAdmin({
    required Campaign season,
    required Product product,
    required String adminUid,
  }) async {}

  @override
  Future<void> removeProductFromSeason({
    required SeasonSubmission submission,
  }) async {
    submissions.removeWhere((s) => s.id == submission.id);
    _emit();
  }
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
  final List<StoreAccountProfile> savedProfiles = [];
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
  }) async {
    this.profile = profile;
    savedProfiles.add(profile);
  }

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
