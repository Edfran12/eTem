import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/authentication/screens/login_page.dart';

void main() {
  runApp(const ETemApp());
}

class ETemApp extends StatelessWidget {
  const ETemApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'eTem',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const LoginPage(),
    );
  }
}

