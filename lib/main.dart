import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/authentication/data/auth_gateway.dart';
import 'features/authentication/screens/login_page.dart';
import 'features/campaigns/data/datasources/campaigns_store.dart';
import 'features/cart/data/cart_manager.dart';
import 'features/home/presentation/pages/home_page.dart';
import 'features/product_search/data/services/cep_location_service.dart';
import 'features/profile/data/repositories/store_reviews_store.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Tratamento contra o bug de insets negativos transitórios no Flutter Web
  FlutterError.onError = (FlutterErrorDetails details) {
    final msg = details.exceptionAsString();
    if (msg.contains('_viewInsets.isNonNegative') ||
        msg.contains('ViewInsets cannot be negative')) {
      return;
    }
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    final msg = error.toString();
    if (msg.contains('_viewInsets.isNonNegative') ||
        msg.contains('ViewInsets cannot be negative')) {
      return true;
    }
    return false;
  };

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);

  // Carrega o cache local e sincroniza as temporadas, localização e avaliações.
  await CampaignsStore.init();
  await UserLocationStore.init();
  await StoreReviewsStore.init();
  await CartManager.instance.init();

  runApp(const ETemApp());
}

class ETemApp extends StatelessWidget {
  const ETemApp({super.key, this.authGateway});

  final AuthGateway? authGateway;

  @override
  Widget build(BuildContext context) {
    final gateway = authGateway ?? FirebaseAuthGateway.instance;
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.themeModeNotifier,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: 'eTem',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          home: StreamBuilder<AuthenticatedUser?>(
            stream: gateway.authStateChanges,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _StartupError(
                  message: snapshot.error.toString(),
                  authGateway: gateway,
                );
              }
              if (!snapshot.hasData) {
                return LoginPage(authGateway: gateway);
              }
              return FutureBuilder<String>(
                future: gateway.roleFor(snapshot.data!.uid),
                builder: (context, roleSnapshot) {
                  if (roleSnapshot.hasError) {
                    return _StartupError(
                      message: roleSnapshot.error.toString(),
                      authGateway: gateway,
                      user: snapshot.data,
                    );
                  }
                  if (!roleSnapshot.hasData) {
                    return const Scaffold(
                      body: Center(child: CircularProgressIndicator()),
                    );
                  }
                  return HomePage(
                    authGateway: gateway,
                    user: snapshot.data!,
                    userRole: roleSnapshot.data!,
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError({
    required this.message,
    required this.authGateway,
    this.user,
  });

  final String message;
  final AuthGateway authGateway;
  final AuthenticatedUser? user;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Não foi possível carregar sua conta.\n$message',
                textAlign: TextAlign.center,
              ),
              if (user != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Projeto: ${Firebase.app().options.projectId}\n'
                  'Conta: ${user!.email}\n'
                  'UID usado nesta sessão:',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                SelectableText(user!.uid, textAlign: TextAlign.center),
              ],
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () async {
                  try {
                    await authGateway.signOut();
                  } on Object catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Não foi possível sair: $error'),
                        ),
                      );
                    }
                  }
                },
                child: const Text('Sair e voltar ao login'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
