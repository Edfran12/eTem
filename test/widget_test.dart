import 'package:flutter_test/flutter_test.dart';

import 'package:etem/main.dart';

void main() {
  testWidgets('login screen shows the available sign-in options', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ETemApp());

    expect(find.text('Bem-vindo de volta!'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Entrar com Google'), findsOneWidget);
    expect(find.text('Criar conta'), findsOneWidget);
    expect(find.text('Esqueci minha senha'), findsOneWidget);
  });

  testWidgets('login validates required email and password', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ETemApp());

    await tester.ensureVisible(find.text('Entrar'));
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Informe seu e-mail.'), findsOneWidget);
    expect(find.text('Informe sua senha.'), findsOneWidget);
  });
}
