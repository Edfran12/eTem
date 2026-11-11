import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:etem/main.dart';

void main() {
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
    expect(find.text('EXPLORE POR CATEGORIA'), findsOneWidget);
    expect(find.text('Produtos perto de você'), findsOneWidget);
    expect(find.text('Tênis casual branco'), findsOneWidget);

    final categoryIcons = find.byType(SvgPicture);
    expect(categoryIcons, findsNWidgets(4));
    final firstIconRect = tester.getRect(categoryIcons.first);
    final lastIconRect = tester.getRect(categoryIcons.last);
    expect(firstIconRect.left, greaterThanOrEqualTo(16));
    expect(lastIconRect.right, lessThanOrEqualTo(344));

    final categoryLabels = [
      'Todos',
      'Moda',
      'Casa',
      'Eletrônicos',
    ].map((label) => tester.getRect(find.text(label))).toList();
    for (final labelRect in categoryLabels) {
      expect(labelRect.top, closeTo(categoryLabels.first.top, 1));
    }
    expect(categoryLabels.first.top, greaterThan(firstIconRect.bottom));

    await tester.tap(find.text('Moda'));
    await tester.pumpAndSettle();
    expect(find.text('Tênis casual branco'), findsOneWidget);
    expect(find.text('Fone Bluetooth'), findsNothing);
    await tester.tap(find.text('Todos'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Tênis');
    expect(find.text('Tênis casual branco'), findsOneWidget);
    expect(find.text('Fone Bluetooth'), findsNothing);

    await tester.tap(find.byTooltip('Filtros de cidade e CEP').first);
    await tester.pumpAndSettle();
    expect(find.text('CEP (opcional)'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), 'São Paulo');
    await tester.tap(find.text('Aplicar filtros'));
    await tester.pumpAndSettle();

    expect(
      find.text('Nenhum produto encontrado. Tente outra busca ou cidade.'),
      findsOneWidget,
    );
    expect(find.text('Fone Bluetooth'), findsNothing);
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
}
