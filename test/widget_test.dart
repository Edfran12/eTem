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
import 'package:etem/features/offers/presentation/pages/offers_page.dart';
import 'package:etem/features/profile/presentation/pages/admin_carousel_settings_page.dart';
import 'package:etem/features/profile/presentation/pages/admin_users_stores_page.dart';
import 'package:etem/features/profile/presentation/pages/profile_page.dart';
import 'package:etem/features/profile/presentation/pages/store_management_page.dart';
import 'package:etem/features/profile/presentation/pages/storefront_preview_page.dart';
import 'package:etem/features/profile/data/repositories/admin_store_provisioning_service.dart';
import 'package:etem/features/profile/data/repositories/store_repository.dart';
import 'package:etem/features/profile/data/repositories/store_reviews_store.dart';
import 'package:etem/features/profile/domain/entities/store_account_profile.dart';
import 'package:etem/features/product_search/data/datasources/demo_products.dart';
import 'package:etem/features/product_search/data/datasources/promo_banner_settings_store.dart';
import 'package:etem/features/product_search/data/services/cep_location_service.dart';
import 'package:etem/features/product_search/domain/entities/product.dart';
import 'package:etem/features/product_search/domain/entities/store_profile.dart';
import 'package:etem/features/product_search/presentation/pages/main_page.dart';
import 'package:etem/features/product_search/presentation/pages/product_detail_page.dart';
import 'package:etem/features/product_search/presentation/pages/search_explore_page.dart';
import 'package:etem/features/product_search/presentation/pages/store_profile_page.dart';
import 'package:etem/features/product_search/presentation/widgets/etem_top_bar.dart';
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
import 'package:etem/features/campaigns/presentation/pages/black_awareness_campaign_layout.dart';
import 'package:etem/features/campaigns/presentation/pages/campaign_page.dart';
import 'package:etem/features/campaigns/presentation/pages/merchant_seasons_page.dart';
import 'package:etem/features/campaigns/presentation/pages/seasonal_campaigns_management_page.dart';
import 'package:etem/features/campaigns/presentation/widgets/campaign_hero_banner.dart';
import 'package:etem/features/campaigns/presentation/widgets/campaign_visual_style.dart';
import 'package:etem/features/campaigns/presentation/widgets/seasonal_campaigns_section.dart';
import 'package:etem/features/cart/data/cart_manager.dart';
import 'package:etem/features/cart/presentation/pages/cart_page.dart';
import 'package:etem/features/orders/data/repositories/orders_repository.dart';
import 'package:etem/features/orders/domain/entities/order.dart';
import 'package:etem/features/orders/presentation/pages/checkout_page.dart';
import 'package:etem/features/orders/presentation/pages/my_orders_page.dart';
import 'package:etem/features/orders/presentation/pages/order_payment_page.dart';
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
import 'package:etem/features/sponsors/presentation/widgets/side_menu_sponsors_carousel.dart';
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
    tester.view.physicalSize = const Size(390, 844);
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

    await tester.tap(find.text('Publicar produto').first);
    await tester.pumpAndSettle();

    // Etapa 1: Produto & Categoria
    expect(find.text('Etapa 1 de 3'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Cafeteira elétrica',
    );
    await tester.ensureVisible(find.text('Casa & Decoração'));
    await tester.tap(find.text('Casa & Decoração'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Próxima etapa'));
    await tester.pumpAndSettle();

    // Etapa 2: Preço & Oferta
    expect(find.text('Etapa 2 de 3'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), '149,90');
    await tester.tap(find.text('Este produto está em promoção?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), '199,90');
    await tester.pumpAndSettle();
    expect(find.text('25% OFF'), findsOneWidget);
    await tester.tap(find.text('Próxima etapa'));
    await tester.pumpAndSettle();

    // Etapa 3: Foto & Pré-visualização
    expect(find.text('Etapa 3 de 3'), findsOneWidget);
    expect(find.text('Cafeteira elétrica'), findsOneWidget);
    await tester.tap(find.text('Publicar produto').last);
    await tester.pumpAndSettle();

    expect(repository.savedProducts, hasLength(1));
    expect(repository.savedProducts.single.name, 'Cafeteira elétrica');
    expect(repository.savedProducts.single.category, 'Casa & Decoração');
    expect(repository.savedProducts.single.discount, 25);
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
    expect(find.textContaining('criada com sucesso'), findsWidgets);
    expect(find.widgetWithText(FilledButton, 'Entrar'), findsOneWidget);

    // Após o direcionamento para o login, o usuário entra e vê o nome escolhido
    await tester.enterText(find.byType(TextFormField).at(1), 'senha123');
    final loginBtn = find.widgetWithText(FilledButton, 'Entrar');
    await tester.ensureVisible(loginBtn);
    await tester.tap(loginBtn);
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Meu Perfil'), findsOneWidget);
    expect(find.text('Loja Exemplo'), findsWidgets);
    expect(find.text('Visitante eTem'), findsNothing);
    expect(find.text('Vitrine'), findsOneWidget);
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
    expect(find.textContaining('criada com sucesso'), findsWidgets);
    expect(find.widgetWithText(FilledButton, 'Entrar'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(1), 'senha123');
    final loginBtn = find.widgetWithText(FilledButton, 'Entrar');
    await tester.ensureVisible(loginBtn);
    await tester.tap(loginBtn);
    await tester.pumpAndSettle();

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
    expect(find.text('Explore coleções'), findsOneWidget);

    final storesY = tester.getTopLeft(find.text('Lojas próximas de você')).dy;
    final seasonsY = tester.getTopLeft(find.text('Explore coleções')).dy;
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
        .getTopLeft(find.text('Explore coleções'))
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
    expect(find.textContaining('coleções disponíveis'), findsOneWidget);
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
      expect(find.text('Usuário comum'), findsOneWidget);
      // 1. Inicia em Explorar: exibe apenas os itens de Explorar (sem Fornecedores para usuário comum)
      expect(find.text('Início'), findsOneWidget);
      expect(find.text('Explorar produtos'), findsOneWidget);
      expect(find.text('Categorias'), findsOneWidget);
      expect(find.text('Lojas próximas'), findsOneWidget);
      expect(find.text('Coleções em Destaque'), findsOneWidget);
      expect(find.text('Fornecedores'), findsNothing);
      // 2. Minha conta & atividade começa recolhida
      expect(find.text('MINHA CONTA & ATIVIDADE'), findsOneWidget);
      expect(find.text('Favoritos'), findsNothing);
      expect(find.text('Minha conta'), findsNothing);
      expect(find.text('ÁREA DO LOJISTA'), findsNothing);
      expect(find.text('ÁREA DO PATROCINADOR'), findsNothing);
      expect(find.text('ADMINISTRAÇÃO'), findsNothing);
      // 4. Patrocinadores permanece visível no rodapé
      expect(find.text('Ótica Visão'), findsOneWidget);
      expect(find.text('Conhecer'), findsWidgets);
      expect(find.text('Conhecer mais'), findsOneWidget);

      // Ao tocar em Minha conta & atividade, recolhe Explorar e abre somente os itens de conta
      await tester.tap(find.text('MINHA CONTA & ATIVIDADE'));
      await tester.pumpAndSettle();
      expect(find.text('Explorar produtos'), findsNothing);
      expect(find.text('Meu carrinho'), findsOneWidget);
      expect(find.text('Favoritos'), findsOneWidget);
      expect(find.text('Comparações salvas'), findsOneWidget);
      expect(find.text('Mensagens'), findsOneWidget);
      expect(find.text('Notificações'), findsOneWidget);
      expect(find.text('Minha conta'), findsOneWidget);
      expect(find.text('Ótica Visão'), findsOneWidget);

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

      // Lojista: vê Fornecedores em Explorar e Área do Lojista recolhida; não vê Administração.
      var merchantPublishTapped = false;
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
              onOpenMerchantPublishProduct: () => merchantPublishTapped = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Lojista'), findsOneWidget);
      expect(find.text('Fornecedores'), findsOneWidget);
      expect(find.text('ÁREA DO LOJISTA'), findsOneWidget);
      expect(find.text('Publicar produto'), findsNothing);
      expect(find.text('Participar de coleções'), findsNothing);
      await tester.tap(find.text('ÁREA DO LOJISTA'));
      await tester.pumpAndSettle();
      expect(find.text('Publicar produto'), findsOneWidget);
      expect(find.text('Participar de coleções'), findsOneWidget);
      expect(find.text('Explorar produtos'), findsNothing);
      expect(find.text('ADMINISTRAÇÃO'), findsNothing);
      expect(find.text('Ótica Visão'), findsOneWidget);
      await tester.tap(find.text('Publicar produto'));
      await tester.pumpAndSettle();
      expect(merchantPublishTapped, isTrue);

      // Admin: vê Administração recolhida e abre somente seus itens ao tocar.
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
      expect(find.text('Administrador'), findsOneWidget);
      expect(find.text('ADMINISTRAÇÃO'), findsOneWidget);
      expect(find.text('Gestão de Coleções'), findsNothing);
      await tester.tap(find.text('ADMINISTRAÇÃO'));
      await tester.pumpAndSettle();
      expect(find.text('Gestão de Coleções'), findsOneWidget);
      expect(find.text('Avaliar inscrições'), findsOneWidget);
      expect(find.text('Gestão de Fornecedores'), findsOneWidget);
      expect(find.text('Explorar produtos'), findsNothing);
      expect(find.text('PATROCINADORES'), findsOneWidget);
    },
  );

  testWidgets(
    'EtemSideMenu redistributes space so sponsors expand side-by-side with arrows when menus collapse',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final sponsorRepo = _FakeSponsorDataSource([
        const Sponsor(
          id: 'sp-1',
          name: 'Ótica Visão',
          segment: 'Ótica',
          offerText: 'Óculos e lentes',
          instagram: '@oticavisao',
          whatsapp: '75999990000',
          actionLabel: 'Conhecer',
          isActive: true,
        ),
        const Sponsor(
          id: 'sp-2',
          name: 'Café Central',
          segment: 'Cafeteria',
          offerText: 'Cafés especiais',
          actionLabel: 'Conhecer',
          isActive: true,
        ),
        const Sponsor(
          id: 'sp-3',
          name: 'Clínica Vida',
          segment: 'Clínica',
          offerText: 'Exames e consultas',
          actionLabel: 'Conhecer',
          isActive: true,
        ),
        const Sponsor(
          id: 'sp-4',
          name: 'Studio Fit',
          segment: 'Academia',
          offerText: 'Treinos funcionais',
          actionLabel: 'Conhecer',
          isActive: true,
        ),
        const Sponsor(
          id: 'sp-5',
          name: 'Padaria Real',
          segment: 'Alimentação',
          offerText: 'Pães artesanais',
          actionLabel: 'Conhecer',
          isActive: true,
        ),
      ]);
      final chatRepo = _FakeChatDataSource();
      final commRepo = _FakeCommunicationDataSource();

      for (final role in ['advertiser', 'admin']) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: EtemSideMenu(
                key: ValueKey('drawer-$role'),
                user: AuthenticatedUser(
                  uid: 'u-$role',
                  email: '$role@etem.com',
                  displayName: 'Conta $role',
                ),
                userRole: role,
                sponsorDataSource: sponsorRepo,
                chatDataSource: chatRepo,
                communicationDataSource: commRepo,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cardHeight = tester
            .getSize(find.byType(SponsorBannerCard))
            .height;
        expect(cardHeight, inInclusiveRange(125.0, 140.0));

        // Exibe 1 patrocinador compacto por vez sem ocupar duas linhas verticais
        expect(find.text('Ótica Visão'), findsOneWidget);
        expect(find.text('Café Central'), findsNothing);
        expect(find.text('Conhecer mais'), findsOneWidget);

        // Setas de navegação avançam para o próximo patrocinador
        expect(find.byTooltip('Próximo patrocinador'), findsOneWidget);
        await tester.tap(find.byTooltip('Próximo patrocinador'));
        await tester.pumpAndSettle();
        expect(find.text('Café Central'), findsOneWidget);
        expect(find.text('Ótica Visão'), findsNothing);
      }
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
      expect(
        find.text(
          'Aguardando validação (leva alguns minutos para aprovação)',
        ),
        findsOneWidget,
      );
      expect(find.text('Camisa Xadrez · Pendente'), findsOneWidget);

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
    'AdminSeasonReviewPage groups by campaign and store, supports search, batch approval and dark mode',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final submissionsRepo = _FakeSeasonSubmissionsDataSource();
      await submissionsRepo.submitProduct(
        season: PrebuiltSeasonalCampaigns.inverno,
        product: const Product(
          id: 'p-1',
          ownerUid: 'nike-uid',
          name: 'Jaqueta Corta Vento',
          store: 'Nike',
          category: 'Moda Inverno',
          neighborhood: 'Centro',
          distanceInKm: 0,
          hasDistance: false,
          oldPrice: '',
          price: 'R\$ 299,90',
          discount: 0,
          city: 'Feira de Santana',
        ),
      );
      await submissionsRepo.submitProduct(
        season: PrebuiltSeasonalCampaigns.inverno,
        product: const Product(
          id: 'p-2',
          ownerUid: 'nike-uid',
          name: 'Moletom Essential',
          store: 'Nike',
          category: 'Moda Inverno',
          neighborhood: 'Centro',
          distanceInKm: 0,
          hasDistance: false,
          oldPrice: '',
          price: 'R\$ 249,90',
          discount: 0,
          city: 'Feira de Santana',
        ),
      );
      await submissionsRepo.submitProduct(
        season: PrebuiltSeasonalCampaigns.verao,
        product: const Product(
          id: 'p-3',
          ownerUid: 'moda-uid',
          name: 'Óculos de Sol',
          store: 'Moda Praia',
          category: 'Acessórios',
          neighborhood: 'Centro',
          distanceInKm: 0,
          hasDistance: false,
          oldPrice: '',
          price: 'R\$ 89,90',
          discount: 0,
          city: 'Feira de Santana',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: AdminSeasonReviewPage(
            adminUid: 'admin-1',
            submissionsRepository: submissionsRepo,
            storeRepository: _FakeStoreRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verifica modo escuro aplicado ao Scaffold
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, const Color(0xFF051F20));

      // Verifica identificação clara de campanha + loja + contagem + botão Aprovar todos
      expect(find.text('Inverno'), findsOneWidget);
      expect(find.text('Nike'), findsOneWidget);
      expect(find.text('2 produtos enviados'), findsOneWidget);
      expect(find.text('2 pendentes'), findsOneWidget);
      expect(find.text('Aprovar todos'), findsOneWidget);

      // Busca por loja filtra imediatamente
      await tester.enterText(find.byType(TextField), 'Moda Praia');
      await tester.pumpAndSettle();
      expect(find.text('Moda Praia'), findsWidgets);
      expect(find.text('Óculos de Sol'), findsOneWidget);
      expect(find.text('Verão'), findsOneWidget);
      expect(find.text('Nike'), findsNothing);

      // Limpa busca e testa Aprovar todos no grupo da Nike
      await tester.tap(find.byTooltip('Limpar busca'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Aprovar todos'));
      await tester.pumpAndSettle();

      final nikeApproved = submissionsRepo.submissions
          .where((s) => s.storeName == 'Nike')
          .every((s) => s.status == SubmissionStatus.approved);
      expect(nikeApproved, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SeasonalCampaignsManagementPage and SeasonalCampaignEditorPage support dark mode, 1-tap templates and 3-step flow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: const SeasonalCampaignsManagementPage(adminUid: 'admin-1'),
        ),
      );
      await tester.pumpAndSettle();

      final mgmtScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(mgmtScaffold.backgroundColor, const Color(0xFF051F20));
      expect(find.text('Criar Nova Coleção'), findsOneWidget);

      await tester.tap(find.text('Criar Nova Coleção'));
      await tester.pumpAndSettle();

      // Verifica estúdio em 3 etapas + modo escuro + prévia ao vivo
      expect(find.text('Nova Coleção'), findsOneWidget);
      expect(find.text('PRÉVIA AO VIVO'), findsOneWidget);
      expect(find.text('MODELOS PRONTOS EM 1 TOQUE'), findsOneWidget);

      // Toca em modelo pronto e confirma preenchimento instantâneo
      await tester.ensureVisible(find.text('⚡ Black Friday'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('⚡ Black Friday'));
      await tester.pumpAndSettle();
      expect(find.text('Black Friday'), findsWidgets);

      // Avança para Etapa 2 (Visual) e Etapa 3 (Publicação)
      await tester.tap(find.text('Próxima etapa'));
      await tester.pumpAndSettle();
      expect(find.text('COR E ESTILO VISUAL'), findsOneWidget);

      await tester.tap(find.text('Próxima etapa'));
      await tester.pumpAndSettle();
      expect(find.text('CATEGORIAS PARTICIPANTES'), findsOneWidget);
      expect(find.text('Publicar coleção'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Home unifies campaigns and seasons into Coleções with hero carousel flag, Explore coleções priority and store participation rule',
    (WidgetTester tester) async {
      final originalCampaigns = List<Campaign>.from(
        CampaignsStore.campaignsNotifier.value,
      );
      addTearDown(() {
        CampaignsStore.campaignsNotifier.value = originalCampaigns;
      });

      const promoHero = Campaign(
        id: 'col-black-friday',
        title: 'Black Friday',
        subtitle: 'Grandes descontos',
        description: 'Ofertas relâmpago no comércio local.',
        tag: 'Ofertas',
        headline: 'Black Friday',
        actionLabel: 'Ver coleção',
        iconEmoji: '⚡',
        iconData: Icons.bolt_rounded,
        accentColor: Color(0xFF111111),
        backgroundColor: Color(0xFFF3F4F6),
        bannerImageUrl: '',
        cardImageUrl: '',
        useBannerImage: false,
        collectionType: CollectionType.promotional,
        showInHeroCarousel: true,
        allowStoreParticipation: true,
        lifecycleStatus: SeasonLifecycleStatus.published,
        displayOrder: 0,
      );

      const thematicExplore = Campaign(
        id: 'col-verao',
        title: 'Verão',
        subtitle: 'Sol e lazer',
        description: 'Moda praia e ventilação.',
        tag: 'Temática',
        headline: 'Verão',
        actionLabel: 'Ver coleção',
        iconEmoji: '☀️',
        iconData: Icons.wb_sunny_rounded,
        accentColor: Color(0xFF0284C7),
        backgroundColor: Color(0xFFEAF2FC),
        bannerImageUrl: '',
        cardImageUrl: '',
        useBannerImage: false,
        collectionType: CollectionType.thematic,
        showInHeroCarousel: false,
        allowStoreParticipation: false,
        lifecycleStatus: SeasonLifecycleStatus.published,
        displayOrder: 1,
      );

      const endedCollection = Campaign(
        id: 'col-encerrada',
        title: 'Coleção Encerrada',
        subtitle: 'Não deve aparecer',
        description: 'Encerrada.',
        tag: 'Encerrada',
        headline: 'Coleção Encerrada',
        actionLabel: 'Ver',
        iconEmoji: '❄️',
        iconData: Icons.ac_unit_rounded,
        accentColor: Color(0xFF0284C7),
        backgroundColor: Color(0xFFEAF2FC),
        bannerImageUrl: '',
        cardImageUrl: '',
        useBannerImage: false,
        collectionType: CollectionType.thematic,
        showInHeroCarousel: true,
        lifecycleStatus: SeasonLifecycleStatus.ended,
        displayOrder: 2,
      );

      // Valida regras de participação e serialização
      expect(promoHero.effectiveCollectionType, CollectionType.promotional);
      expect(promoHero.isOpenForRegistrations(), isTrue);
      expect(thematicExplore.effectiveCollectionType, CollectionType.thematic);
      expect(thematicExplore.isOpenForRegistrations(), isFalse);
      expect(endedCollection.isPubliclyVisible(), isFalse);

      final roundTripped = Campaign.fromMap(thematicExplore.toMap());
      expect(roundTripped.effectiveCollectionType, CollectionType.thematic);
      expect(roundTripped.showInHeroCarousel, isFalse);
      expect(roundTripped.allowStoreParticipation, isFalse);

      CampaignsStore.campaignsNotifier.value = [
        promoHero,
        thematicExplore,
        endedCollection,
      ];

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const MainPage(userRole: 'customer'),
        ),
      );
      await tester.pump();

      // Carrossel exibe apenas Black Friday (destaque), Explore coleções prioriza Verão,
      // e Coleção Encerrada não aparece na Home.
      expect(find.byType(CampaignHeroBannerCard), findsOneWidget);
      expect(find.text('Explore coleções'), findsOneWidget);
      expect(find.text('Verão'), findsOneWidget);
      expect(find.text('Coleção Encerrada'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CampaignPage renders Nossa Senhora Aparecida sacred theme, modern categories and thematic empty state',
    (WidgetTester tester) async {
      const aparecida = Campaign(
        id: 'campaign-aparecida',
        title: 'Nossa Senhora Aparecida',
        subtitle: 'Fé, devoção e presentes especiais',
        description: 'Produtos selecionados nas lojas locais para celebrar o 12 de outubro.',
        tag: 'Temporada Especial',
        headline: 'Nossa Senhora Aparecida',
        actionLabel: 'Ver ofertas',
        sectionTitle: 'Ofertas Especiais',
        iconEmoji: '✨',
        iconData: Icons.auto_awesome_rounded,
        accentColor: Color(0xFF1E2B7A),
        backgroundColor: Color(0xFFF6F7FC),
        bannerImageUrl: '',
        cardImageUrl: '',
        useBannerImage: false,
        relatedCategories: ['Artigos Religiosos', 'Presentes', 'Decoração'],
      );

      // Valida identidade própria azul-marinho/roxo + dourado e ornamento sacro
      expect(aparecida.effectiveVisualShape, CampaignVisualShape.sacredOrnament);
      final lightPalette = CampaignVisualPalette.resolve(
        aparecida,
        Brightness.light,
      );
      final darkPalette = CampaignVisualPalette.resolve(
        aparecida,
        Brightness.dark,
      );
      expect(lightPalette.isSacredTheme, isTrue);
      expect(lightPalette.bannerGradient.first, const Color(0xFF0B1540));
      expect(lightPalette.bannerGradient.last, const Color(0xFF4C1D95));
      expect(lightPalette.headlineAccent, const Color(0xFFF6D365));
      expect(darkPalette.isSacredTheme, isTrue);

      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: mode,
            home: const CampaignPage(campaign: aparecida),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Categorias da Temporada'), findsOneWidget);
        expect(find.text('Artigos Religiosos'), findsOneWidget);
        expect(find.text('Ofertas Especiais'), findsOneWidget);
        expect(find.text('Ofertas especiais chegando em breve'), findsOneWidget);

        // Seleciona categoria e verifica estado vazio filtrado com botão de limpeza
        await tester.tap(find.text('Artigos Religiosos'));
        await tester.pumpAndSettle();
        expect(find.text('Nenhuma oferta neste filtro'), findsOneWidget);
        expect(find.text('Ver todas as ofertas'), findsOneWidget);

        await tester.ensureVisible(find.text('Ver todas as ofertas'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ver todas as ofertas'));
        await tester.pumpAndSettle();
        expect(find.text('Ofertas especiais chegando em breve'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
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

      // Após escolher uma segmentação, as demais opções somem e ficam os botões compactos.
      expect(find.text('Segmento de atuação selecionado'), findsOneWidget);
      expect(find.text('Mudar opção'), findsOneWidget);
      expect(find.text('Escrever manual'), findsOneWidget);
      expect(find.text('Clínica Veterinária'), findsNothing);
      expect(find.text('PRODUTOS VENDIDOS OU SERVIÇOS'), findsNothing);
      expect(find.text('Identificação no banner'), findsNothing);
      expect(find.text('DESTAQUE'), findsNothing);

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
      expect(created.badge, 'PATROCINADOR');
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

  testWidgets(
    'AdminUsersStoresPage creates store with email, password, Feira CEP and auto-catalog',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeGateway = _FakeAdminProvisioningGateway();
      await tester.pumpWidget(
        MaterialApp(
          home: AdminUsersStoresPage(
            provisioningGateway: fakeGateway,
            storeRepository: _FakeStoreRepository(),
            accountsStream: Stream.value(const [
              ManagedAccount(
                uid: 'nike-uid',
                email: 'nike@etem.app',
                displayName: 'Nike',
                role: 'advertiser',
              ),
            ]),
            storeProfilesStream: Stream.value(const {
              'nike-uid': StoreAccountProfile(
                name: 'Nike',
                neighborhood: 'Calumbi',
                city: 'Feira de Santana',
              ),
            }),
            productsStream: Stream.value(const []),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Nova Loja').last);
      await tester.pumpAndSettle();

      // Etapa 1: Login & Senha
      expect(find.text('Etapa 1 de 3'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'E-mail de acesso *'),
        'aguaverde.loja@etem.app',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Senha inicial (mín. 6 caracteres) *'),
        'EtemLoja2026!',
      );
      await tester.tap(find.text('Próxima etapa'));
      await tester.pumpAndSettle();

      // Etapa 2: Loja & CEP
      expect(find.text('Etapa 2 de 3'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nome da loja *'),
        'Água Verde Moda',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'CEP'),
        '44033-160',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Logradouro / Endereço'),
        'Travessa Água Verde',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Bairro'),
        'Campo Limpo',
      );
      await tester.tap(find.text('Próxima etapa'));
      await tester.pumpAndSettle();

      // Etapa 3: Produtos Iniciais automáticos
      expect(find.text('Etapa 3 de 3'), findsOneWidget);
      await tester.tap(find.text('Criar loja'));
      await tester.pumpAndSettle();

      expect(fakeGateway.createdCalls, hasLength(1));
      final call = fakeGateway.createdCalls.single;
      expect(call.email, 'aguaverde.loja@etem.app');
      expect(call.password, 'EtemLoja2026!');
      expect(call.profile.name, 'Água Verde Moda');
      expect(call.profile.postalCode, '44033-160');
      expect(call.profile.address, 'Travessa Água Verde');
      expect(call.profile.city, 'Feira de Santana');
      expect(call.initialProducts, hasLength(5));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AdminUsersStoresPage opens access settings and generates batch products for store',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeGateway = _FakeAdminProvisioningGateway();
      await tester.pumpWidget(
        MaterialApp(
          home: AdminUsersStoresPage(
            provisioningGateway: fakeGateway,
            storeRepository: _FakeStoreRepository(),
            accountsStream: Stream.value(const [
              ManagedAccount(
                uid: 'nike-uid',
                email: 'nike@etem.app',
                displayName: 'Nike',
                role: 'advertiser',
              ),
            ]),
            storeProfilesStream: Stream.value(const {
              'nike-uid': StoreAccountProfile(
                name: 'Nike',
                neighborhood: 'Calumbi',
                city: 'Feira de Santana',
                postalCode: '44017-000',
              ),
            }),
            productsStream: Stream.value(const []),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lojas Cadastradas'));
      await tester.pumpAndSettle();
      expect(find.text('Nike'), findsOneWidget);
      expect(find.text('Login: nike@etem.app'), findsOneWidget);

      // Configurar acesso (enviar link de redefinição)
      await tester.tap(find.text('Acesso (E-mail/Senha)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enviar link de redefinição de senha'));
      await tester.pumpAndSettle();
      expect(fakeGateway.resetEmails, ['nike@etem.app']);

      // Gerar lote de produtos para Nike
      await tester.tap(find.text('Gerar produtos'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Esportes & Calçados'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Esportes & Calçados'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Publicar 5 produto(s)'));
      await tester.pumpAndSettle();

      expect(fakeGateway.publishedBatches, hasLength(1));
      expect(fakeGateway.publishedBatches.single.ownerUid, 'nike-uid');
      expect(fakeGateway.publishedBatches.single.products, hasLength(5));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AdminSponsorsPage batch generates 5 sponsors with logins and default password',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final sponsorRepo = _FakeSponsorDataSource(const []);
      final fakeGateway = _FakeAdminProvisioningGateway();

      await tester.pumpWidget(
        MaterialApp(
          home: AdminSponsorsPage(
            repository: sponsorRepo,
            storeRepository: _FakeStoreRepository(),
            provisioningGateway: fakeGateway,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Gerar 5 padrão'));
      await tester.pumpAndSettle();

      expect(find.text('Gerar 5 Patrocinadores com Login'), findsOneWidget);
      await tester.tap(find.text('Gerar 5 patrocinador(es)'));
      await tester.pumpAndSettle();

      expect(fakeGateway.createdSponsors, hasLength(5));
      expect(
        fakeGateway.createdSponsors.every(
          (c) => c.password == AdminStoreProvisioningGateway.defaultPassword,
        ),
        isTrue,
      );
      expect(
        fakeGateway.createdSponsors.map((c) => c.email).toList(),
        containsAll([
          'energiafit.patrocinador@etem.app',
          'clinicavida.patrocinador@etem.app',
          'sabordosertao.patrocinador@etem.app',
          'bellaforma.patrocinador@etem.app',
          'inovatech.patrocinador@etem.app',
        ]),
      );
      expect(sponsorRepo.saved, hasLength(5));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('EtemSideMenu displays Patrocinador section for sponsor role', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EtemSideMenu(
            user: const AuthenticatedUser(
              uid: 'sp-owner-1',
              email: 'energiafit.patrocinador@etem.app',
              displayName: 'Studio Energia Fit',
            ),
            userRole: 'sponsor',
            sponsorDataSource: _FakeSponsorDataSource(const []),
            chatDataSource: _FakeChatDataSource(),
            communicationDataSource: _FakeCommunicationDataSource(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Patrocinador'), findsOneWidget);
    expect(find.text('ÁREA DO PATROCINADOR'), findsOneWidget);
    expect(find.text('Meu perfil de patrocinador'), findsNothing);
    expect(find.text('Fornecedores'), findsNothing);
    await tester.tap(find.text('ÁREA DO PATROCINADOR'));
    await tester.pumpAndSettle();
    expect(find.text('Meu perfil de patrocinador'), findsOneWidget);
    expect(find.text('ÁREA DO LOJISTA'), findsNothing);
    expect(find.text('ADMINISTRAÇÃO'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'SponsorProfilePage displays activity type, offerings, location and hours',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const lawSponsor = Sponsor(
        id: 'adv-1',
        name: 'Escritório Silva & Rocha',
        segment: 'Advocacia',
        activityType: 'Escritório de advocacia e consultoria jurídica',
        offeringsMode: 'services',
        offerings: [
          'Direito Trabalhista',
          'Direito Civil',
          'Contratos Empresariais',
        ],
        location: 'Rua Barão do Rio Branco, 420 · Centro, Feira de Santana',
        serviceHours: 'Seg a Sex · 08h às 18h',
        description: 'Atuação preventiva e contenciosa para pessoas e empresas.',
      );
      const vetSponsor = Sponsor(
        id: 'vet-1',
        name: 'VetCare Pet Shop & Clínica',
        segment: 'Clínica Veterinária',
        activityType: 'Clínica veterinária, vacinas e loja de produtos pet',
        offeringsMode: 'products',
        offerings: ['Rações Medicamentosas', 'Coleiras e Higiene Pet'],
        location: 'Av. Fraga Maia, 900 · Mangabeira',
        serviceHours: 'Seg a Sáb · 08h às 20h',
        description: 'Cuidado completo para cães e gatos.',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: SponsorProfilePage(
            sponsors: [lawSponsor, vetSponsor],
            initialSponsor: lawSponsor,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tipo de atividade'), findsOneWidget);
      expect(
        find.text('Escritório de advocacia e consultoria jurídica'),
        findsOneWidget,
      );
      expect(find.text('Serviços e áreas de atuação'), findsOneWidget);
      expect(find.text('Direito Trabalhista'), findsOneWidget);
      expect(find.text('Contratos Empresariais'), findsOneWidget);
      expect(
        find.text('Rua Barão do Rio Branco, 420 · Centro, Feira de Santana'),
        findsOneWidget,
      );
      expect(find.text('Seg a Sex · 08h às 18h'), findsOneWidget);

      await tester.ensureVisible(find.text('VetCare Pet Shop & Clínica'));
      await tester.tap(find.text('VetCare Pet Shop & Clínica'));
      await tester.pumpAndSettle();

      expect(
        find.text('Clínica veterinária, vacinas e loja de produtos pet'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Produtos que comercializa'), findsOneWidget);
      expect(find.text('Rações Medicamentosas'), findsOneWidget);
      expect(find.text('Coleiras e Higiene Pet'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AdminSponsorsPage collapses segments after selection, supports manual input and saves simplified sponsor',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final sponsorRepo = _FakeSponsorDataSource(const []);
      final gateway = _FakeAdminProvisioningGateway();

      await tester.pumpWidget(
        MaterialApp(
          home: AdminSponsorsPage(
            repository: sponsorRepo,
            storeRepository: _FakeStoreRepository(),
            provisioningGateway: gateway,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Novo patrocinador'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'Nome da marca, empresa ou profissional *',
        ),
        'Rocha & Dias Advocacia',
      );
      await tester.ensureVisible(find.text('Advocacia'));
      await tester.tap(find.text('Advocacia'));
      await tester.pumpAndSettle();

      expect(
        find.text('Escritório de advocacia e consultoria jurídica'),
        findsAtLeastNWidgets(1),
      );
      // Demais opções desaparecem após seleção, exibindo ações compactas.
      expect(find.text('Clínica Veterinária'), findsNothing);
      expect(find.text('Mudar opção'), findsOneWidget);
      expect(find.text('Escrever manual'), findsOneWidget);

      // Ao escolher "Mudar opção", a lista volta a aparecer.
      await tester.tap(find.text('Mudar opção'));
      await tester.pumpAndSettle();
      expect(find.text('Clínica Veterinária'), findsOneWidget);

      // Ao escolher "Escrever manual", as opções somem e abre apenas o campo manual.
      await tester.tap(find.text('Escrever manual'));
      await tester.pumpAndSettle();
      expect(find.text('Clínica Veterinária'), findsNothing);
      expect(find.text('Escolher opção'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Segmento personalizado'),
        'Consultoria Jurídica Especializada',
      );
      await tester.tap(find.byTooltip('Confirmar segmento'));
      await tester.pumpAndSettle();
      expect(find.text('Consultoria Jurídica Especializada'), findsOneWidget);
      expect(find.text('Mudar opção'), findsOneWidget);

      await tester.tap(find.text('Próxima etapa'));
      await tester.pumpAndSettle();

      await Scrollable.ensureVisible(
        tester.element(
          find.widgetWithText(
            TextFormField,
            'Endereço ou bairro / cidade (opcional)',
          ),
        ),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'Endereço ou bairro / cidade (opcional)',
        ),
        'Rua J.J. Seabra, 210 · Centro',
      );
      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'Horário de atendimento (opcional)',
        ),
        'Seg a Sex · 08h30 às 17h30',
      );

      await tester.tap(find.text('Próxima etapa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Próxima etapa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar patrocinador'));
      await tester.pumpAndSettle();

      expect(sponsorRepo.saved, hasLength(1));
      final saved = sponsorRepo.saved.single;
      expect(saved.segment, 'Consultoria Jurídica Especializada');
      expect(
        saved.activityType,
        'Escritório de advocacia e consultoria jurídica',
      );
      expect(saved.badge, 'PATROCINADOR');
      expect(saved.actionLabel, 'Conhecer');
      expect(saved.location, 'Rua J.J. Seabra, 210 · Centro');
      expect(saved.serviceHours, 'Seg a Sex · 08h30 às 17h30');

      // Ao abrir um patrocinador já cadastrado para editar, os 13 segmentos iniciam recolhidos.
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('edit-existing-sponsor'),
          home: AdminSponsorsPage(
            repository: _FakeSponsorDataSource([saved]),
            storeRepository: _FakeStoreRepository(),
            provisioningGateway: gateway,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Editar patrocinador'));
      await tester.pumpAndSettle();
      expect(find.text('Segmento de atuação selecionado'), findsOneWidget);
      expect(find.text('Consultoria Jurídica Especializada'), findsOneWidget);
      expect(find.text('Clínica Veterinária'), findsNothing);
      expect(find.text('PRODUTOS VENDIDOS OU SERVIÇOS'), findsNothing);
      expect(find.text('Identificação no banner'), findsNothing);

      expect(tester.takeException(), isNull);
    },
  );

  test(
    'CartManager parses BRL prices, groups by store, and updates quantities immediately',
    () {
      SharedPreferences.setMockInitialValues({});
      final cart = CartManager.instance..clear();

      expect(CartManager.parsePriceReais('R\$ 1.299,90'), closeTo(1299.90, 0.01));
      expect(CartManager.formatPriceReais(1299.90), 'R\$ 1.299,90');

      const p1 = Product(
        id: 'nike-1',
        ownerUid: 'nike-uid',
        name: 'Tênis Runner',
        store: 'Nike',
        category: 'Calçados',
        neighborhood: 'Centro',
        distanceInKm: 1.0,
        oldPrice: 'R\$ 399,90',
        price: 'R\$ 299,90',
        discount: 25,
        city: 'Feira de Santana',
      );
      const p2 = Product(
        id: 'modafeira-1',
        ownerUid: 'modafeira-uid',
        name: 'Camisa Linho',
        store: 'Moda Feira',
        category: 'Moda',
        neighborhood: 'Tomba',
        distanceInKm: 2.3,
        oldPrice: '',
        price: 'R\$ 100,10',
        discount: 0,
        city: 'Feira de Santana',
      );

      cart.addProduct(p1);
      cart.addProduct(p1, quantity: 2);
      cart.addProduct(p2);

      expect(cart.totalItemsCount, 4);
      expect(cart.quantityFor(p1), 3);
      expect(cart.storeGroups, hasLength(2));
      expect(cart.totalValue, closeTo(3 * 299.90 + 100.10, 0.01));

      cart.decrement(p2);
      expect(cart.contains(p2), isFalse);
      expect(cart.totalItemsCount, 3);

      cart.clear();
      expect(cart.isEmpty, isTrue);
    },
  );

  testWidgets(
    'ProductDetailPage adds product to cart, updates inline controls and opens CartPage',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      CartManager.instance.clear();
      addTearDown(CartManager.instance.clear);

      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const shoe = Product(
        id: 'nike-air-1',
        ownerUid: 'nike-uid',
        name: 'Tênis Air Zoom Local',
        store: 'Nike',
        category: 'Calçados',
        neighborhood: 'Centro',
        distanceInKm: 0.8,
        oldPrice: 'R\$ 499,90',
        price: 'R\$ 349,90',
        discount: 30,
        city: 'Feira de Santana',
        storePhone: '75999887766',
      );

      await tester.pumpWidget(
        const MaterialApp(home: ProductDetailPage(product: shoe)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Adicionar ao carrinho'));
      await tester.pumpAndSettle();

      expect(CartManager.instance.totalItemsCount, 1);
      expect(find.text('1 unidade no carrinho'), findsOneWidget);
      expect(find.text('Adicionar mais 1'), findsOneWidget);

      await tester.tap(find.text('Adicionar mais 1'));
      await tester.pumpAndSettle();
      expect(CartManager.instance.totalItemsCount, 2);

      await tester.tap(find.text('Ver carrinho').first);
      await tester.pumpAndSettle();

      expect(find.byType(CartPage), findsOneWidget);
      expect(find.text('Meu Carrinho (2)'), findsOneWidget);
      expect(find.text('Tênis Air Zoom Local'), findsOneWidget);
      expect(find.text('Enviar pedido na loja'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      expect(CartManager.instance.totalItemsCount, 3);
      expect(find.text('Meu Carrinho (3)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ProductCard quick-add button adds product and updates EtemTopBar cart badge',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      CartManager.instance.clear();
      addTearDown(CartManager.instance.clear);

      tester.view.physicalSize = const Size(390, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const item = Product(
        id: 'cafe-1',
        ownerUid: 'casa-uid',
        name: 'Cafeteira Expressa',
        store: 'Casa Bela',
        category: 'Casa',
        neighborhood: 'Kalilândia',
        distanceInKm: 1.5,
        oldPrice: '',
        price: 'R\$ 189,90',
        discount: 0,
        city: 'Feira de Santana',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                EtemTopBar(
                  onOpenMenu: () {},
                  locationLabel: 'Feira de Santana - BA',
                  onSelectLocation: () {},
                  compareCount: 0,
                  onTapCompare: () {},
                ),
                const SizedBox(
                  width: 210,
                  height: 330,
                  child: ProductCard(product: item),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Adicionar ao carrinho'));
      await tester.pumpAndSettle();

      expect(CartManager.instance.totalItemsCount, 1);
      expect(find.text('1'), findsAtLeastNWidgets(2));

      await tester.tap(find.byIcon(Icons.shopping_cart_outlined));
      await tester.pumpAndSettle();

      expect(find.byType(CartPage), findsOneWidget);
      expect(find.text('Cafeteira Expressa'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ProductDetailPage adapts scaffold and product cards to dark theme without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const darkShoe = Product(
        id: 'dark-prod-1',
        ownerUid: 'nike-uid',
        name: 'Tênis Noturno Pro',
        store: 'Nike',
        category: 'Moda',
        neighborhood: 'Centro',
        distanceInKm: 1.1,
        oldPrice: 'R\$ 499,90',
        price: 'R\$ 359,90',
        discount: 28,
        city: 'Feira de Santana',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: const ProductDetailPage(product: darkShoe),
        ),
      );
      await tester.pumpAndSettle();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, const Color(0xFF051F20));
      expect(find.text('Tênis Noturno Pro'), findsOneWidget);
      expect(find.text('Adicionar ao carrinho'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SearchExplorePage and ProductCard adapt header, chips and cards to dark theme',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const cafe = Product(
        id: 'cafe-dark',
        ownerUid: 'casa-uid',
        name: 'Cafeteira Dark Edition',
        store: 'Casa Bela',
        category: 'Casa',
        neighborhood: 'Centro',
        distanceInKm: 1.0,
        oldPrice: '',
        price: 'R\$ 220,00',
        discount: 0,
        city: 'Feira de Santana',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: Column(
            children: const [
              Expanded(child: SearchExplorePage(initialCategory: 'Todos')),
              SizedBox(width: 190, height: 260, child: ProductCard(product: cafe)),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scaffolds = tester.widgetList<Scaffold>(find.byType(Scaffold)).toList();
      expect(scaffolds.first.backgroundColor, const Color(0xFF051F20));
      final cardMaterial = tester.widget<Material>(
        find.ancestor(
          of: find.text('Cafeteira Dark Edition'),
          matching: find.byType(Material),
        ).first,
      );
      expect(cardMaterial.color, const Color(0xFF0C2E31));
      expect(find.text('Buscar Produtos'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'EtemSideMenu adapts drawer container and items cleanly to dark theme',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: Scaffold(
            body: EtemSideMenu(
              user: const AuthenticatedUser(
                uid: 'u-dark-1',
                email: 'cliente@etem.app',
                displayName: 'Cliente Noturno',
              ),
              sponsorDataSource: _FakeSponsorDataSource(const []),
              chatDataSource: _FakeChatDataSource(),
              communicationDataSource: _FakeCommunicationDataSource(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final drawerContainers = tester
          .widgetList<Container>(find.byType(Container))
          .where((c) {
            final dec = c.decoration;
            return dec is BoxDecoration && dec.color == const Color(0xFF072527);
          });
      expect(drawerContainers, isNotEmpty);
      expect(find.text('Explorar produtos'), findsOneWidget);
      expect(find.text('Meu carrinho'), findsNothing);
      expect(find.text('Favoritos'), findsNothing);

      await tester.tap(find.text('MINHA CONTA & ATIVIDADE'));
      await tester.pumpAndSettle();
      expect(find.text('Explorar produtos'), findsNothing);
      expect(find.text('Meu carrinho'), findsOneWidget);
      expect(find.text('Favoritos'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ProfilePage adapts scaffold, profile card and menu cards cleanly to dark theme',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(UserProfileSync.clear);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: const ProfilePage(
            user: AuthenticatedUser(
              uid: 'admin-1',
              email: 'admin@gmail.com',
              displayName: 'Usuário eTem',
            ),
            userRole: 'admin',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, const Color(0xFF051F20));
      final darkMaterials = tester
          .widgetList<Material>(find.byType(Material))
          .where((m) => m.color == const Color(0xFF0A2A2D));
      expect(darkMaterials, isNotEmpty);
      expect(find.text('Meu Perfil'), findsOneWidget);
      expect(find.text('Modo escuro'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ProfilePage opens edit sheet and saves display name and profile photo URL',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(UserProfileSync.clear);

      final fakeGateway = _FakeAuthGateway();
      final signedInUser = await fakeGateway.signIn(
        email: 'admin@gmail.com',
        password: 'password',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: ProfilePage(
            authGateway: fakeGateway,
            user: signedInUser,
            userRole: 'admin',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Editar perfil'));
      await tester.pumpAndSettle();

      expect(find.text('Editar perfil'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nome de exibição *'),
        'Édfran Admin',
      );
      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'URL da foto de perfil (opcional)',
        ),
        'https://example.com/avatar.jpg',
      );
      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();

      expect(find.text('Édfran Admin'), findsOneWidget);
      expect(UserProfileSync.notifier.value?.displayName, 'Édfran Admin');
      expect(
        UserProfileSync.notifier.value?.photoUrl,
        'https://example.com/avatar.jpg',
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is NetworkImage &&
              (w.image as NetworkImage).url == 'https://example.com/avatar.jpg',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ProfilePage hides removed legacy campaign and store publish tiles',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Lojista não vê mais "Minhas campanhas" nem "Gerenciar loja e produtos" na aba Perfil.
      await tester.pumpWidget(
        const MaterialApp(
          home: ProfilePage(
            user: AuthenticatedUser(
              uid: 'merchant-1',
              email: 'loja@etem.com',
              displayName: 'Loja Central',
            ),
            userRole: 'advertiser',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();

      expect(find.text('MINHA LOJA'), findsOneWidget);
      expect(find.text('Minhas campanhas'), findsNothing);
      expect(find.text('Gerenciar loja e produtos'), findsNothing);
      expect(find.text('Ver perfil público da loja'), findsOneWidget);

      // Admin não vê mais "Gerenciar campanhas" legado na aba Perfil.
      await tester.pumpWidget(
        const MaterialApp(
          home: ProfilePage(
            key: ValueKey('profile-admin'),
            user: AuthenticatedUser(
              uid: 'admin-1',
              email: 'admin@etem.com',
              displayName: 'Admin eTem',
            ),
            userRole: 'admin',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('ADMINISTRAÇÃO'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('ADMINISTRAÇÃO'), findsOneWidget);
      expect(find.text('Gerenciar campanhas'), findsNothing);
      expect(find.text('Gestão de Coleções'), findsOneWidget);
    },
  );

  testWidgets(
    'StoreManagementPage with openPublishOnStart opens ProductPublishWizardSheet automatically',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: StoreManagementPage(
            ownerUid: 'merchant-uid',
            accountName: 'Loja Exemplo',
            repository: _FakeStoreRepository(),
            openPublishOnStart: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Etapa 1 de 3'), findsOneWidget);
      expect(find.text('DADOS DO PRODUTO'), findsOneWidget);
      expect(find.text('CATEGORIA NA VITRINE'), findsOneWidget);
    },
  );

  testWidgets(
    'StoreManagementPage groups products by category with collapsible accordions and quick category publish',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repository = _FakeStoreRepository()
        ..products.addAll(const [
          Product(
            id: 'p-1',
            ownerUid: 'merchant-uid',
            name: 'Air Force 1',
            store: 'Nike',
            category: 'Calçados',
            neighborhood: 'Centro',
            distanceInKm: 0,
            hasDistance: false,
            oldPrice: '',
            price: 'R\$ 499,90',
            discount: 0,
            city: 'Feira de Santana',
          ),
          Product(
            id: 'p-2',
            ownerUid: 'merchant-uid',
            name: 'Camiseta Dry Fit',
            store: 'Nike',
            category: 'Vestuário',
            neighborhood: 'Centro',
            distanceInKm: 0,
            hasDistance: false,
            oldPrice: '',
            price: 'R\$ 129,90',
            discount: 0,
            city: 'Feira de Santana',
          ),
        ]);

      await tester.pumpWidget(
        MaterialApp(
          home: StoreManagementPage(
            ownerUid: 'merchant-uid',
            accountName: 'Nike',
            repository: repository,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Mostra resumo de produtos e categorias + chips de filtro rápido
      expect(find.text('2 produtos · 2 categorias'), findsOneWidget);
      expect(find.text('Todas (2)'), findsOneWidget);
      expect(find.text('Calçados (1)'), findsOneWidget);
      expect(find.text('Vestuário (1)'), findsOneWidget);

      // Primeira categoria (Calçados) começa aberta; segunda (Vestuário) começa recolhida
      expect(find.text('Air Force 1'), findsOneWidget);
      expect(find.text('Camiseta Dry Fit'), findsNothing);

      // Ao tocar na categoria Vestuário, expande seus produtos e recolhe Calçados
      await tester.ensureVisible(find.text('Vestuário'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vestuário'));
      await tester.pumpAndSettle();
      expect(find.text('Camiseta Dry Fit'), findsOneWidget);
      expect(find.text('Air Force 1'), findsNothing);

      // Ao tocar em "+" de Vestuário, abre o assistente já com "Vestuário" pré-selecionado
      await tester.ensureVisible(find.byTooltip('Publicar em Vestuário'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Publicar em Vestuário'));
      await tester.pumpAndSettle();
      expect(find.text('Etapa 1 de 3'), findsOneWidget);
      expect(find.text('Trocar'), findsOneWidget);
    },
  );

  testWidgets(
    'HomePage for advertiser shows dedicated Merchant Home with open campaigns and Vitrine tab with edit and publish actions',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final previousCampaigns = List<Campaign>.from(
        CampaignsStore.campaignsNotifier.value,
      );
      addTearDown(
        () => CampaignsStore.campaignsNotifier.value = previousCampaigns,
      );

      CampaignsStore.campaignsNotifier.value = [
        Campaign(
          id: 'camp-liberada',
          title: 'Liquida Feira',
          headline: 'Liquida Feira',
          subtitle: 'Campanha especial liberada para lojistas locais',
          description: 'Cadastre ofertas para aparecer no destaque.',
          tag: 'Especial',
          actionLabel: 'Explorar',
          iconEmoji: '✨',
          iconData: Icons.local_offer_rounded,
          accentColor: const Color(0xFF00C48C),
          backgroundColor: const Color(0xFF073B3A),
          bannerImageUrl: 'assets/campaigns/consciencia_negra_banner.jpg',
          cardImageUrl: 'assets/campaigns/consciencia_negra_banner.jpg',
          startDate: DateTime.now().subtract(const Duration(days: 1)),
          endDate: DateTime.now().add(const Duration(days: 15)),
          registrationStartDate: DateTime.now().subtract(
            const Duration(days: 2),
          ),
          registrationEndDate: null,
          lifecycleStatus: SeasonLifecycleStatus.published,
        ),
        PrebuiltSeasonalCampaigns.verao,
      ];

      final repository = _FakeStoreRepository();
      await tester.pumpWidget(
        MaterialApp(
          home: HomePage(
            user: const AuthenticatedUser(
              uid: 'merchant-uid',
              email: 'loja@etem.com',
              displayName: 'Loja Central',
            ),
            userRole: 'advertiser',
            storeRepository: repository,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tela inicial exclusiva do lojista com ações rápidas e campanha liberada
      expect(find.text('PAINEL DO LOJISTA'), findsOneWidget);
      expect(find.text('Olá, Loja Central'), findsOneWidget);
      expect(find.text('Campanhas liberadas'), findsOneWidget);
      expect(find.text('Liquida Feira'), findsOneWidget);
      expect(find.text('Verão'), findsOneWidget);
      expect(find.text('Inscrições abertas'), findsNWidgets(2));
      expect(find.text('Adicionar produto na campanha'), findsNWidgets(2));
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  'assets/campaigns/consciencia_negra_banner.jpg',
        ),
        findsOneWidget,
      );

      // Menu inferior mostra "Vitrine" no lugar de "Favoritos"
      expect(find.text('Vitrine'), findsOneWidget);
      expect(find.text('Favoritos'), findsNothing);

      // Ao tocar na aba Vitrine, abre a vitrine da loja com ações de Editar loja e Publicar direto ali
      await tester.tap(find.text('Vitrine'));
      await tester.pumpAndSettle();
      expect(find.text('Minha vitrine'), findsWidgets);
      expect(find.text('Editar loja'), findsOneWidget);
      expect(find.text('Publicar'), findsOneWidget);
      expect(find.byIcon(Icons.menu_rounded), findsWidgets);
      expect(find.text('eTem'), findsWidgets);

      // Buscar, Carrinho e Perfil também exibem ícone lateral + logo e nome eTem no topo
      for (final tabLabel in ['Buscar', 'Carrinho', 'Perfil']) {
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(tabLabel),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.menu_rounded), findsWidgets);
        expect(find.text('eTem'), findsWidgets);
      }

      // Volta para Vitrine e abre o assistente de publicação de produto direto ali
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Vitrine'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Publicar'));
      await tester.pumpAndSettle();
      expect(find.text('Etapa 1 de 3'), findsOneWidget);
      expect(find.text('DADOS DO PRODUTO'), findsOneWidget);
    },
  );

  testWidgets(
    'BlackAwarenessCampaignLayout renders dark mode and store cards without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final previousThemeMode = AppTheme.themeModeNotifier.value;
      AppTheme.themeModeNotifier.value = ThemeMode.dark;
      addTearDown(() => AppTheme.themeModeNotifier.value = previousThemeMode);

      const jazidasProduct = Product(
        id: 'jazidas-1',
        ownerUid: 'owner-jazidas',
        name: 'Fone Bluetooth Consciência Negra',
        store: 'Jazidas Tech & Celulares',
        category: 'Eletrônicos - Áudio',
        neighborhood: 'Tomba',
        distanceInKm: 0.0,
        oldPrice: 'R\$ 249,90',
        price: 'R\$ 189,90',
        discount: 24,
        city: 'Feira de Santana',
      );
      const nikeProduct = Product(
        id: 'nike-2',
        ownerUid: 'owner-nike',
        name: 'Tênis Nike Heritage',
        store: 'Nike',
        category: 'tenis',
        neighborhood: 'Centro',
        distanceInKm: 1.2,
        oldPrice: 'R\$ 499,90',
        price: 'R\$ 399,90',
        discount: 20,
        city: 'Feira de Santana',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: BlackAwarenessCampaignLayout(
            campaign: PrebuiltSeasonalCampaigns.conscienciaNegra,
            products: const [jazidasProduct, nikeProduct],
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor!.computeLuminance(), lessThan(0.15));
      expect(find.text('Jazidas Tech & Celulares'), findsAtLeastNWidgets(1));
      expect(find.text('Nike'), findsAtLeastNWidgets(1));
      expect(find.byType(CampaignShapesBackdrop), findsAtLeastNWidgets(1));
      expect(find.byType(CampaignStyledHeadline), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CampaignVisualPalette, CampaignPage and CampaignHeroBannerCard differentiate seasons across light and dark modes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const customPurpleCampaign = Campaign(
        id: 'campaign-tech-roxo',
        title: 'Semana Tech',
        subtitle: 'Edição Limitada',
        description: 'Gadgets e acessórios com formas geométricas exclusivas.',
        tag: 'Edição Especial',
        headline: 'Tecnologia com Estilo Exclusivo',
        actionLabel: 'Explorar ofertas',
        iconEmoji: '⚡',
        iconData: Icons.bolt_rounded,
        accentColor: Color(0xFF7C3AED),
        backgroundColor: Color(0xFFF3E8FF),
        calloutMessage: 'Compre de lojas tech locais e apoie o comércio!',
        relatedCategories: ['Eletrônicos'],
        visualShape: CampaignVisualShape.facetedRays,
        useBannerImage: false,
        bannerImageUrl: '',
        cardImageUrl: '',
        isActive: true,
      );

      final roundTripped = Campaign.fromMap(customPurpleCampaign.toMap());
      expect(roundTripped.effectiveVisualShape, CampaignVisualShape.facetedRays);

      final winterLight = CampaignVisualPalette.resolve(
        PrebuiltSeasonalCampaigns.inverno,
        Brightness.light,
      );
      final winterDark = CampaignVisualPalette.resolve(
        PrebuiltSeasonalCampaigns.inverno,
        Brightness.dark,
      );
      final summerDark = CampaignVisualPalette.resolve(
        PrebuiltSeasonalCampaigns.verao,
        Brightness.dark,
      );
      final christmasDark = CampaignVisualPalette.resolve(
        PrebuiltSeasonalCampaigns.natal,
        Brightness.dark,
      );
      final purpleDark = CampaignVisualPalette.resolve(
        customPurpleCampaign,
        Brightness.dark,
      );

      expect(winterLight.scaffoldBg.computeLuminance(), greaterThan(0.70));
      expect(winterDark.scaffoldBg.computeLuminance(), lessThan(0.15));
      expect(winterDark.bannerGradient.first, isNot(summerDark.bannerGradient.first));
      expect(christmasDark.headlineAccent, isNot(winterDark.headlineAccent));
      expect(purpleDark.bannerGradient.first, isNot(christmasDark.bannerGradient.first));
      expect(
        PrebuiltSeasonalCampaigns.inverno.effectiveVisualShape,
        isNot(PrebuiltSeasonalCampaigns.verao.effectiveVisualShape),
      );

      // Inverno em modo escuro no CampaignPage
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('campaign-dark-app'),
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: CampaignPage(
            campaign: PrebuiltSeasonalCampaigns.inverno.copyWith(
              useBannerImage: false,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final darkScaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(darkScaffold.backgroundColor!.computeLuminance(), lessThan(0.15));
      expect(find.byTooltip('Modo claro'), findsOneWidget);
      expect(find.byType(CampaignShapesBackdrop), findsAtLeastNWidgets(1));
      expect(find.byType(CampaignStyledHeadline), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);

      // Campanha customizada em modo claro com banner de relevância
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('campaign-light-app'),
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.light,
          home: const CampaignPage(campaign: customPurpleCampaign),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final lightScaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(
        lightScaffold.backgroundColor!.computeLuminance(),
        greaterThan(0.70),
      );
      expect(
        find.text('Compre de lojas tech locais e apoie o comércio!'),
        findsOneWidget,
      );
      expect(find.byTooltip('Modo escuro'), findsOneWidget);
      expect(find.byType(CampaignShapesBackdrop), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);

      // CampaignHeroBannerCard em modo escuro
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: Scaffold(
            body: Center(
              child: CampaignHeroBannerCard(
                campaign: PrebuiltSeasonalCampaigns.verao.copyWith(
                  useBannerImage: false,
                ),
                onTapExplore: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CampaignShapesBackdrop), findsOneWidget);
      expect(find.byType(CampaignStyledHeadline), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'MainPage hides home search/filter bar and applies emerald dark mode background',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: const HomePage(),
        ),
      );
      await tester.pump();

      expect(
        find.text('Buscar produtos, lojas ou categorias...'),
        findsNothing,
      );
      expect(find.byIcon(Icons.tune_rounded), findsNothing);
      expect(find.byIcon(Icons.nightlight_round), findsOneWidget);
      expect(find.byType(CampaignHeroBannerCard), findsOneWidget);

      final menuIcon = tester.widget<Icon>(find.byIcon(Icons.menu_rounded));
      final nightIcon = tester.widget<Icon>(
        find.byIcon(Icons.nightlight_round),
      );
      final cartIcon = tester.widget<Icon>(
        find.byIcon(Icons.shopping_cart_outlined),
      );
      final brandText = tester.widget<Text>(find.text('eTem'));
      final logoImg = tester.widget<Image>(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName == 'assets/logo/etem-logo.png',
        ),
      );
      expect(menuIcon.size, greaterThanOrEqualTo(28.0));
      expect(nightIcon.size, greaterThanOrEqualTo(23.0));
      expect(cartIcon.size, greaterThanOrEqualTo(27.0));
      expect(brandText.style?.fontSize, greaterThanOrEqualTo(21.0));
      expect(logoImg.width, greaterThanOrEqualTo(36.0));

      final homeScaffold = tester.widget<Scaffold>(
        find.descendant(
          of: find.byType(HomePage),
          matching: find.byType(Scaffold),
        ).first,
      );
      final mainScaffold = tester.widget<Scaffold>(
        find.descendant(
          of: find.byType(MainPage),
          matching: find.byType(Scaffold),
        ).first,
      );
      expect(homeScaffold.backgroundColor, const Color(0xFF02130F));
      expect(mainScaffold.backgroundColor, const Color(0xFF021612));

      final topBarBottom = tester.getBottomLeft(find.byType(EtemTopBar)).dy;
      final bannerTop = tester
          .getTopLeft(find.byType(CampaignHeroBannerCard))
          .dy;
      expect(bannerTop - topBarBottom, greaterThanOrEqualTo(16.0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CampaignHeroBannerCard uses Consciencia Negra curated asset with compact left-side typography',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final legacyDocCampaign = PrebuiltSeasonalCampaigns.conscienciaNegra
          .copyWith(
            bannerImageUrl:
                'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=1200&q=80',
          );
      expect(
        resolveCampaignBannerSource(legacyDocCampaign),
        kConscienciaNegraBannerAsset,
      );

      final legacyFirestoreCampaign = PrebuiltSeasonalCampaigns.conscienciaNegra
          .copyWith(
            tag: 'Temporada',
            description:
                'Produtos e ofertas selecionados para a temporada de Consciência Negra',
            bannerImageUrl: 'https://res.cloudinary.com/demo/old-banner.jpg',
          );
      expect(
        resolveCampaignBannerSource(legacyFirestoreCampaign),
        kConscienciaNegraBannerAsset,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: const Scaffold(
            body: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: CampaignHeroBannerCard(
                  campaign: PrebuiltSeasonalCampaigns.conscienciaNegra,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName == kConscienciaNegraBannerAsset,
        ),
        findsOneWidget,
      );
      expect(find.text('Temporada Especial'), findsOneWidget);
      expect(find.textContaining('Consciência'), findsOneWidget);
      expect(
        find.text('Celebre a cultura, aproveite as ofertas!'),
        findsOneWidget,
      );

      final bannerRect = tester.getRect(find.byType(CampaignHeroBannerCard));
      final titleRect = tester.getRect(find.byType(CampaignStyledHeadline));
      expect(
        titleRect.right,
        lessThanOrEqualTo(bannerRect.left + bannerRect.width * 0.52),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HomePage separates Buscar (SearchExplorePage) and Carrinho (CartPage) tabs',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: const HomePage(),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Buscar'));
      await tester.pumpAndSettle();
      expect(find.text('Buscar Produtos'), findsOneWidget);
      expect(find.text('Explorar por categoria'), findsOneWidget);

      await tester.tap(find.text('Carrinho'));
      await tester.pumpAndSettle();
      expect(find.byType(CartPage), findsOneWidget);
      expect(find.text('Meu Carrinho'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'OffersPage filters discounted products, computes savings, sorts by price/discount and adapts to dark mode',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      UserLocationStore.locationNotifier.value = const UserLocationState();

      const bigDiscount = Product(
        id: 'off-1',
        ownerUid: 'store-1',
        name: 'Fone 40% OFF',
        store: 'Jazidas Tech',
        category: 'Eletrônicos',
        neighborhood: 'Tomba',
        distanceInKm: 3.5,
        oldPrice: 'R\$ 200,00',
        price: 'R\$ 120,00',
        discount: 40,
        city: 'Feira de Santana',
      );
      const midDiscount = Product(
        id: 'off-2',
        ownerUid: 'store-2',
        name: 'Camisa 20% OFF',
        store: 'Moda Feira',
        category: 'Moda',
        neighborhood: 'Centro',
        distanceInKm: 1.0,
        oldPrice: 'R\$ 100,00',
        price: 'R\$ 80,00',
        discount: 20,
        city: 'Feira de Santana',
      );
      const fullPrice = Product(
        id: 'reg-1',
        ownerUid: 'store-3',
        name: 'Produto Sem Desconto',
        store: 'Casa Central',
        category: 'Casa',
        neighborhood: 'Centro',
        distanceInKm: 0.5,
        oldPrice: '',
        price: 'R\$ 50,00',
        discount: 0,
        city: 'Feira de Santana',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: const OffersPage(
            initialProducts: [bigDiscount, midDiscount, fullPrice],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Produto Sem Desconto'), findsNothing);
      expect(find.text('Até 40% OFF perto de você'), findsOneWidget);
      expect(find.text('Economize R\$ 80,00'), findsOneWidget);
      expect(find.text('Fone 40% OFF'), findsAtLeastNWidgets(1));
      expect(find.text('Camisa 20% OFF'), findsAtLeastNWidgets(1));

      await tester.tap(find.text('30%+ OFF'));
      await tester.pumpAndSettle();
      expect(find.text('Fone 40% OFF'), findsAtLeastNWidgets(1));
      expect(find.text('Camisa 20% OFF'), findsNothing);

      await tester.tap(find.text('Todas').first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Menor preço'));
      await tester.tap(find.text('Menor preço'));
      await tester.pumpAndSettle();
      final shirtY = tester.getTopLeft(find.text('Camisa 20% OFF').last).dy;
      final headphoneY = tester.getTopLeft(find.text('Fone 40% OFF').last).dy;
      expect(shirtY, lessThanOrEqualTo(headphoneY));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CheckoutPage creates single-store Pix order, preserves other stores in cart, updates live on webhook and renders in MyOrdersPage',
    (WidgetTester tester) async {
      CartManager.instance.clear();
      addTearDown(CartManager.instance.clear);

      const productA = Product(
        id: 'prod-a1',
        ownerUid: 'store-a',
        name: 'Tênis Runner Pro',
        store: 'Loja A',
        category: 'Calçados',
        neighborhood: 'Centro',
        distanceInKm: 1.0,
        oldPrice: 'R\$ 299,90',
        price: 'R\$ 200,00',
        discount: 33,
        city: 'Feira de Santana',
      );
      const productB = Product(
        id: 'prod-b1',
        ownerUid: 'store-b',
        name: 'Camiseta Básica',
        store: 'Loja B',
        category: 'Moda',
        neighborhood: 'Kalilândia',
        distanceInKm: 2.0,
        oldPrice: 'R\$ 89,90',
        price: 'R\$ 60,00',
        discount: 33,
        city: 'Feira de Santana',
      );

      CartManager.instance.addProduct(productA);
      CartManager.instance.addProduct(productB);
      expect(CartManager.instance.storeGroups.length, 2);

      final fakeOrders = _FakeOrdersRepository();
      final groupA = CartManager.instance.storeGroups.firstWhere(
        (g) => g.ownerUid == 'store-a',
      );

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: CheckoutPage(
            storeGroup: groupA,
            storeProfile: const StoreAccountProfile(
              name: 'Loja A',
              address: 'Av. Getúlio Vargas, 120',
              neighborhood: 'Centro',
              city: 'Feira de Santana',
              allowPickup: true,
              pickupInstructions: 'Retirar no balcão principal.',
              allowDelivery: true,
              deliveryFee: 15.0,
              deliveryConditions: 'Entrega no mesmo dia.',
            ),
            ordersRepository: fakeOrders,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Etapa 1: Retirada e Entrega respeitando configuração da loja
      expect(find.text('Retirar na loja'), findsOneWidget);
      expect(find.text('Receber por entrega'), findsOneWidget);
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      // Etapa 2: Exclusivamente Pix e Boleto bancário
      expect(find.text('Pix'), findsOneWidget);
      expect(find.text('Boleto bancário'), findsOneWidget);
      expect(find.textContaining('Cartão'), findsNothing);

      await tester.enterText(find.byType(TextFormField).at(0), 'Maria Silva');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'maria@exemplo.com',
      );
      await tester.enterText(find.byType(TextFormField).at(2), '12345678901');
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      // Etapa 3: Revisão e confirmação
      expect(find.text('Revisão do pedido'), findsOneWidget);
      expect(find.text('1x Tênis Runner Pro'), findsOneWidget);
      await tester.tap(find.text('Confirmar compra'));
      await tester.pumpAndSettle();

      // Enquanto aguarda pagamento, mantém Loja A e Loja B no carrinho (não some se sair sem pagar)
      expect(find.byType(OrderPaymentPage), findsOneWidget);
      expect(find.text('Aguardando pagamento'), findsOneWidget);
      expect(find.text('Copiar código Pix'), findsOneWidget);
      expect(CartManager.instance.storeGroups.length, 2);

      // Após confirmação do pagamento, tela atualiza e remove apenas os itens pagos da Loja A
      fakeOrders.confirmLatestOrderFromWebhook();
      await tester.pumpAndSettle();
      expect(find.text('Pagamento confirmado'), findsOneWidget);
      expect(CartManager.instance.storeGroups.length, 1);
      expect(CartManager.instance.storeGroups.first.storeName, 'Loja B');

      // Abre Meus Pedidos e valida exibição de status independentes
      await tester.tap(find.text('Ver Meus Pedidos'));
      await tester.pumpAndSettle();
      expect(find.byType(MyOrdersPage), findsOneWidget);
      expect(find.text('Loja A'), findsOneWidget);
      expect(find.text('Pagamento confirmado'), findsOneWidget);
      expect(find.text('Pedido recebido'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'BlackAwarenessCampaignLayout renders Zumbi dos Palmares and Andre Reboucas with historical bios, store badges and desktop responsiveness',
    (WidgetTester tester) async {
      for (final viewport in const [Size(390, 844), Size(1280, 800)]) {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: BlackAwarenessCampaignLayout(
              key: ValueKey(viewport),
              campaign: PrebuiltSeasonalCampaigns.conscienciaNegra,
              products: const [],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Camiseta Zumbi dos Palmares'), findsOneWidget);
        expect(find.text('Camiseta André Rebouças'), findsOneWidget);
        expect(find.text('Raízes Afro Moda'), findsWidgets);
        expect(
          find.textContaining('Quem foi Zumbi dos Palmares'),
          findsAtLeastNWidgets(1),
        );
        expect(
          find.textContaining('Quem foi André Rebouças'),
          findsOneWidget,
        );

        // Garante que o filtro Alimentação não faz falso positivo em "símbolo" ("bolo").
        await tester.tap(find.text('Alimentação'));
        await tester.pumpAndSettle();
        expect(find.text('Camiseta Zumbi dos Palmares'), findsNothing);
        expect(tester.takeException(), isNull);
      }

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );
}

class _FakeOrdersRepository implements OrdersDataSource {
  final List<MarketplaceOrder> _orders = [];
  final _controller = StreamController<List<MarketplaceOrder>>.broadcast();

  void _emit() => _controller.add(List<MarketplaceOrder>.unmodifiable(_orders));

  @override
  Future<MarketplaceOrder> createCheckoutOrder(
    CheckoutOrderRequest request,
  ) async {
    final order = MarketplaceOrder(
      id: 'ord-001',
      orderNumber: '#ORD001',
      customerUid: 'cust-1',
      customerName: request.payerName,
      customerEmail: request.payerEmail,
      storeOwnerUid: request.storeOwnerUid,
      storeName: request.storeName,
      items: const [
        OrderItem(
          productId: 'prod-a1',
          name: 'Tênis Runner Pro',
          unitPriceCents: 20000,
          quantity: 1,
        ),
      ],
      subtotalCents: 20000,
      deliveryFeeCents: 0,
      totalCents: 20000,
      fulfillmentType: request.fulfillmentType,
      paymentMethod: request.paymentMethod,
      paymentStatus: PaymentStatus.awaitingPayment,
      operationalStatus: OrderOperationalStatus.received,
      charge: const OrderPaymentCharge(
        provider: 'mercadopago',
        chargeId: 'mp-123456',
        amountCents: 20000,
        qrCodePayload: '00020126580014BR.GOV.BCB.PIX0136etem-pix-payload',
      ),
      createdAt: DateTime(2026, 12, 2, 11, 0),
    );
    _orders
      ..clear()
      ..add(order);
    _emit();
    return order;
  }

  void confirmLatestOrderFromWebhook() {
    if (_orders.isEmpty) return;
    final current = _orders.first;
    _orders[0] = MarketplaceOrder(
      id: current.id,
      orderNumber: current.orderNumber,
      customerUid: current.customerUid,
      customerName: current.customerName,
      customerEmail: current.customerEmail,
      storeOwnerUid: current.storeOwnerUid,
      storeName: current.storeName,
      items: current.items,
      subtotalCents: current.subtotalCents,
      deliveryFeeCents: current.deliveryFeeCents,
      totalCents: current.totalCents,
      fulfillmentType: current.fulfillmentType,
      paymentMethod: current.paymentMethod,
      paymentStatus: PaymentStatus.confirmed,
      operationalStatus: current.operationalStatus,
      charge: current.charge,
      createdAt: current.createdAt,
    );
    _emit();
  }

  @override
  Stream<List<MarketplaceOrder>> watchCustomerOrders(
    String customerUid,
  ) async* {
    yield List<MarketplaceOrder>.unmodifiable(_orders);
    yield* _controller.stream;
  }

  @override
  Stream<MarketplaceOrder?> watchOrder(String orderId) async* {
    yield _orders.where((o) => o.id == orderId).firstOrNull;
    await for (final list in _controller.stream) {
      yield list.where((o) => o.id == orderId).firstOrNull;
    }
  }

  @override
  Stream<List<MarketplaceOrder>> watchStoreOrders(String storeOwnerUid) =>
      Stream.value(const <MarketplaceOrder>[]);

  @override
  Future<void> updateOperationalStatus({
    required String orderId,
    required OrderOperationalStatus nextStatus,
    String note = '',
  }) async {}

  @override
  Future<MarketplaceOrder?> syncOrderPaymentStatus(String orderId) async =>
      _orders.where((o) => o.id == orderId).firstOrNull;
}

class _FakeAdminProvisioningGateway implements AdminStoreProvisioningGateway {
  final List<
    ({
      String accountName,
      String email,
      String password,
      StoreAccountProfile profile,
      List<Product> initialProducts,
    })
  >
  createdCalls = [];
  final List<({String email, String password, Sponsor sponsor})>
  createdSponsors = [];
  final List<String> resetEmails = [];
  final List<({String ownerUid, List<Product> products})> publishedBatches = [];

  @override
  Future<ManagedAccount> createStoreAccount({
    required String accountName,
    required String email,
    required String password,
    required StoreAccountProfile profile,
    List<Product> initialProducts = const [],
  }) async {
    createdCalls.add((
      accountName: accountName,
      email: email,
      password: password,
      profile: profile,
      initialProducts: initialProducts,
    ));
    return ManagedAccount(
      uid: 'new-store-${createdCalls.length}',
      email: email,
      displayName: accountName,
      role: 'advertiser',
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
    final uid = 'sp-user-${createdSponsors.length + 1}';
    final linked = sponsor.copyWith(ownerUid: uid, ownerEmail: email);
    createdSponsors.add((email: email, password: password, sponsor: linked));
    if (sponsorRepository != null) {
      await sponsorRepository.saveSponsor(linked);
    }
    return (
      account: ManagedAccount(
        uid: uid,
        email: email,
        displayName: accountName,
        role: 'sponsor',
      ),
      sponsor: linked,
    );
  }

  @override
  Future<void> updateStoreCredentials({
    required ManagedAccount account,
    required String currentPassword,
    String? newEmail,
    String? newPassword,
  }) async {}

  @override
  Future<void> updateStoredAccountEmailRecord({
    required String uid,
    required String email,
    String? displayName,
  }) async {}

  @override
  Future<void> sendPasswordReset(String email) async {
    resetEmails.add(email);
  }

  @override
  Future<int> publishProductsBatch({
    required String ownerUid,
    required StoreAccountProfile storeProfile,
    required List<Product> products,
  }) async {
    publishedBatches.add((ownerUid: ownerUid, products: products));
    return products.length;
  }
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
  String? _registeredName;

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
      displayName: _registeredName ?? 'Pessoa Teste',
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
    _registeredName = name.trim();
    // Cadastro cria a conta e direciona para o login sem autenticar automaticamente.
    return AuthenticatedUser(
      uid: 'test-user',
      email: email,
      displayName: _registeredName!,
    );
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
  Future<AuthenticatedUser> updateProfile({
    String? displayName,
    String? photoUrl,
  }) async {
    final current = _user ??
        const AuthenticatedUser(
          uid: 'test-user',
          email: 'teste@etem.app',
          displayName: 'Pessoa Teste',
        );
    _user = current.copyWith(
      displayName: (displayName != null && displayName.trim().isNotEmpty)
          ? displayName.trim()
          : current.displayName,
      photoUrl: photoUrl != null ? photoUrl.trim() : current.photoUrl,
    );
    UserProfileSync.notifier.value = _user;
    _controller.add(_user);
    return _user!;
  }

  @override
  Future<String> profilePhotoUrlFor(String uid) async => _user?.photoUrl ?? '';

  @override
  Future<void> signOut() async {
    UserProfileSync.clear();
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
