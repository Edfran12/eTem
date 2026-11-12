import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:etem/main.dart';
import 'package:etem/features/profile/presentation/pages/admin_carousel_settings_page.dart';
import 'package:etem/features/product_search/data/datasources/promo_banner_settings_store.dart';
import 'package:etem/features/product_search/domain/entities/product.dart';
import 'package:etem/features/product_search/presentation/widgets/product_card.dart';
import 'package:etem/features/product_search/presentation/widgets/promo_banners_section.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('custom advertisement settings survive serialization', () {
    final settings = PromoBannerSettings.create(
      enabledBannerIds: {'local', 'ad_test'},
      durationsSeconds: {'local': 4, 'ad_test': 8},
      backgroundColorsArgb: {'local': 0xFF173738, 'ad_test': 0xFF2855A6},
      imageData: {
        'ad_test': base64Encode([1, 2, 3]),
      },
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
    await tester.pumpWidget(const ETemApp());

    expect(find.byType(SvgPicture), findsOneWidget);
    final theme = Theme.of(tester.element(find.text('Bem-vindo ao eTem!')));
    expect(theme.textTheme.bodyMedium?.fontFamily, startsWith('Inter'));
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
    expect(find.byType(SvgPicture), findsOneWidget);
  });

  testWidgets('login validates required email and password', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ETemApp());

    await tester.ensureVisible(find.text('Começar agora'));
    await tester.tap(find.text('Começar agora'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Entrar'));
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Informe seu e-mail.'), findsOneWidget);
    expect(find.text('Informe sua senha.'), findsOneWidget);
  });

  testWidgets('valid login opens the main product search screen', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ETemApp());
    await tester.tap(find.text('Começar agora'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'pessoa@exemplo.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'senha123');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Tem perto? eTem!'), findsOneWidget);
    expect(find.text('Lojas da sua região'), findsOneWidget);
    expect(find.text('Tênis casual branco'), findsOneWidget);

    expect(find.byType(TextField), findsNothing);

    final filtersButton = find.byTooltip('Filtros de cidade e CEP').first;
    await tester.ensureVisible(filtersButton);
    await tester.pumpAndSettle();
    await tester.tap(filtersButton);
    await tester.pumpAndSettle();
    expect(find.text('CEP (opcional)'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'São Paulo');
    await tester.tap(find.text('Aplicar filtros'));
    await tester.pumpAndSettle();

    expect(
      find.text('Nenhum produto encontrado. Tente outra busca ou cidade.'),
      findsOneWidget,
    );
    expect(find.text('Fone Bluetooth'), findsNothing);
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

    await tester.pumpWidget(const ETemApp());

    final contentTop = tester.getTopLeft(find.byType(SvgPicture)).dy;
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

    await tester.pumpWidget(const ETemApp());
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
}
