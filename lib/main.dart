import 'package:flutter/material.dart';

const _green = Color(0xFF2AD08B);
const _darkGreen = Color(0xFF173738);
const _white = Color(0xFFFFFFFF);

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
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _white,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _green,
          primary: _green,
          onPrimary: _darkGreen,
          secondary: _darkGreen,
          surface: _white,
        ),
        textTheme: const TextTheme(
          headlineMedium: TextStyle(
            color: _darkGreen,
            fontSize: 28,
            fontWeight: FontWeight.w700,
          ),
          bodyMedium: TextStyle(color: _darkGreen),
        ),
      ),
      home: const LoginPage(),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isPasswordVisible = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showComingSoon(String action) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$action ainda não está conectado.')),
    );
  }

  void _submitLogin() {
    if (_formKey.currentState!.validate()) {
      _showComingSoon('A autenticação');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 56,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _BrandHeader(),
                          const SizedBox(height: 40),
                          Text(
                            'Bem-vindo de volta!',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Entre para encontrar o que tem perto de você.',
                            style: TextStyle(color: Color(0xFF607475)),
                          ),
                          const SizedBox(height: 28),
                          const _FieldLabel('E-mail'),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: _inputDecoration(
                              hint: 'seuemail@exemplo.com',
                              icon: Icons.mail_outline,
                            ),
                            validator: (value) {
                              final email = value?.trim() ?? '';
                              if (email.isEmpty) return 'Informe seu e-mail.';
                              if (!email.contains('@') ||
                                  !email.contains('.')) {
                                return 'Informe um e-mail válido.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),
                          const _FieldLabel('Senha'),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: !_isPasswordVisible,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            onFieldSubmitted: (_) => _submitLogin(),
                            decoration: _inputDecoration(
                              hint: 'Digite sua senha',
                              icon: Icons.lock_outline,
                            ).copyWith(
                              suffixIcon: IconButton(
                                tooltip: _isPasswordVisible
                                    ? 'Ocultar senha'
                                    : 'Mostrar senha',
                                onPressed: () {
                                  setState(() {
                                    _isPasswordVisible = !_isPasswordVisible;
                                  });
                                },
                                icon: Icon(
                                  _isPasswordVisible
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: const Color(0xFF607475),
                                ),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Informe sua senha.';
                              }
                              return null;
                            },
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () =>
                                  _showComingSoon('A recuperação de senha'),
                              style: TextButton.styleFrom(
                                foregroundColor: _darkGreen,
                              ),
                              child: const Text('Esqueci minha senha'),
                            ),
                          ),
                          const SizedBox(height: 8),
                          FilledButton(
                            onPressed: _submitLogin,
                            style: FilledButton.styleFrom(
                              backgroundColor: _green,
                              foregroundColor: _darkGreen,
                              minimumSize: const Size.fromHeight(54),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            child: const Text('Entrar'),
                          ),
                          const SizedBox(height: 20),
                          const Row(
                            children: [
                              Expanded(child: Divider()),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 14),
                                child: Text(
                                  'ou continue com',
                                  style: TextStyle(color: Color(0xFF607475)),
                                ),
                              ),
                              Expanded(child: Divider()),
                            ],
                          ),
                          const SizedBox(height: 20),
                          OutlinedButton.icon(
                            onPressed: () => _showComingSoon('O login com Google'),
                            icon: const Icon(Icons.g_mobiledata, size: 28),
                            label: const Text('Entrar com Google'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _darkGreen,
                              minimumSize: const Size.fromHeight(52),
                              side: const BorderSide(color: Color(0xFFDCE6E3)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text(
                                'Ainda não tem uma conta? ',
                                style: TextStyle(color: Color(0xFF607475)),
                              ),
                              TextButton(
                                onPressed: () =>
                                    _showComingSoon('A criação de conta'),
                                style: TextButton.styleFrom(
                                  foregroundColor: _darkGreen,
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(0, 40),
                                ),
                                child: const Text(
                                  'Criar conta',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 76,
          height: 76,
          decoration: const BoxDecoration(
            color: _green,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.storefront_outlined,
            color: _darkGreen,
            size: 38,
          ),
        ),
        const SizedBox(height: 12),
        RichText(
          text: const TextSpan(
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.5,
            ),
            children: [
              TextSpan(text: 'e', style: TextStyle(color: _darkGreen)),
              TextSpan(text: 'Tem', style: TextStyle(color: _green)),
            ],
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        color: _darkGreen,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

InputDecoration _inputDecoration({required String hint, required IconData icon}) {
  return InputDecoration(
    hintText: hint,
    prefixIcon: Icon(icon, color: const Color(0xFF607475)),
    filled: true,
    fillColor: const Color(0xFFF7FAF8),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFDCE6E3)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFDCE6E3)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _green, width: 2),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Colors.redAccent),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Colors.redAccent, width: 2),
    ),
  );
}
