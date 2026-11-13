import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../data/auth_gateway.dart';

const _green = AppColors.primaryGreen;
const _darkGreen = AppColors.darkPetrol;
const _white = AppColors.white;

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.authGateway});

  final AuthGateway? authGateway;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _showLoginForm = false;
  bool _isRegistering = false;
  bool _isSubmitting = false;
  AccountType _accountType = AccountType.customer;

  AuthGateway get _authGateway =>
      widget.authGateway ?? FirebaseAuthGateway.instance;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submitLogin() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    try {
      await _authGateway.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
    } on Object catch (error) {
      if (mounted) _showMessage(authenticationErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _submitRegistration() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    try {
      await _authGateway.register(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        accountType: _accountType,
      );
    } on Object catch (error) {
      if (mounted) _showMessage(authenticationErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _sendPasswordReset() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      _showMessage('Informe um e-mail válido para recuperar sua senha.');
      return;
    }
    try {
      await _authGateway.sendPasswordReset(email);
      if (mounted) {
        _showMessage('Enviamos um link de recuperação para seu e-mail.');
      }
    } on Object catch (error) {
      if (mounted) _showMessage(authenticationErrorMessage(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const CustomPaint(painter: _LoginBackgroundPainter()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 460,
                    minHeight:
                        (MediaQuery.sizeOf(context).height -
                                MediaQuery.paddingOf(context).vertical -
                                MediaQuery.viewInsetsOf(context).bottom -
                                40)
                            .clamp(0.0, double.infinity)
                            .toDouble(),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _showLoginForm || _isRegistering
                          ? [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: IconButton(
                                  onPressed: () {
                                    setState(() {
                                      if (_isRegistering) {
                                        _isRegistering = false;
                                        _showLoginForm = true;
                                      } else {
                                        _showLoginForm = false;
                                      }
                                    });
                                  },
                                  tooltip: 'Voltar',
                                  icon: const Icon(
                                    Icons.arrow_back_rounded,
                                    color: _darkGreen,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.fromLTRB(
                                  24,
                                  26,
                                  24,
                                  24,
                                ),
                                decoration: BoxDecoration(
                                  color: _white,
                                  borderRadius: BorderRadius.circular(32),
                                  border: Border.all(
                                    color: const Color(0xFFE5F3EC),
                                    width: 1,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x14173738),
                                      blurRadius: 34,
                                      offset: Offset(0, 16),
                                    ),
                                    BoxShadow(
                                      color: Color(0x0A2AD08B),
                                      blurRadius: 10,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      _isRegistering
                                          ? 'Crie sua conta'
                                          : 'Acesse sua conta',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _isRegistering
                                          ? 'Cadastre-se para aproveitar o comércio local.'
                                          : 'Entre para encontrar o que tem perto de você.',
                                      style: TextStyle(
                                        color: Color(0xFF607475),
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    if (_isRegistering) ...[
                                      const _FieldLabel('Nome'),
                                      const SizedBox(height: 8),
                                      TextFormField(
                                        controller: _nameController,
                                        textCapitalization:
                                            TextCapitalization.words,
                                        textInputAction: TextInputAction.next,
                                        autofillHints: const [
                                          AutofillHints.name,
                                        ],
                                        decoration: _inputDecoration(
                                          hint: 'Seu nome completo',
                                          icon: Icons.person_outline,
                                        ),
                                        validator: (value) {
                                          if (!_isRegistering) return null;
                                          if ((value?.trim().length ?? 0) < 2) {
                                            return 'Informe seu nome.';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 18),
                                      const _FieldLabel('Tipo de conta'),
                                      const SizedBox(height: 8),
                                      SegmentedButton<AccountType>(
                                        segments: const [
                                          ButtonSegment(
                                            value: AccountType.customer,
                                            label: Text('Cliente'),
                                            icon: Icon(Icons.person_outline),
                                          ),
                                          ButtonSegment(
                                            value: AccountType.advertiser,
                                            label: Text('Lojista'),
                                            icon: Icon(Icons.storefront),
                                          ),
                                        ],
                                        selected: {_accountType},
                                        onSelectionChanged: _isSubmitting
                                            ? null
                                            : (selection) => setState(
                                                () => _accountType =
                                                    selection.first,
                                              ),
                                      ),
                                      const SizedBox(height: 18),
                                    ],
                                    const _FieldLabel('E-mail'),
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: _emailController,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      autofillHints: const [
                                        AutofillHints.email,
                                      ],
                                      decoration: _inputDecoration(
                                        hint: 'seuemail@exemplo.com',
                                        icon: Icons.mail_outline,
                                      ),
                                      validator: (value) {
                                        final email = value?.trim() ?? '';
                                        if (email.isEmpty) {
                                          return 'Informe seu e-mail.';
                                        }
                                        if (!email.contains('@') ||
                                            !email.contains('.')) {
                                          return 'Informe um e-mail válido.';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 24),
                                    const _FieldLabel('Senha'),
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: _passwordController,
                                      obscureText: !_isPasswordVisible,
                                      textInputAction: TextInputAction.done,
                                      autofillHints: const [
                                        AutofillHints.password,
                                      ],
                                      onFieldSubmitted: (_) => _isRegistering
                                          ? _submitRegistration()
                                          : _submitLogin(),
                                      decoration:
                                          _inputDecoration(
                                            hint: 'Digite sua senha',
                                            icon: Icons.lock_outline,
                                          ).copyWith(
                                            suffixIcon: IconButton(
                                              tooltip: _isPasswordVisible
                                                  ? 'Ocultar senha'
                                                  : 'Mostrar senha',
                                              onPressed: () {
                                                setState(() {
                                                  _isPasswordVisible =
                                                      !_isPasswordVisible;
                                                });
                                              },
                                              icon: Icon(
                                                _isPasswordVisible
                                                    ? Icons
                                                          .visibility_off_outlined
                                                    : Icons.visibility_outlined,
                                                color: const Color(0xFF607475),
                                              ),
                                            ),
                                          ),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Informe sua senha.';
                                        }
                                        if (_isRegistering &&
                                            value.length < 6) {
                                          return 'Use pelo menos 6 caracteres.';
                                        }
                                        return null;
                                      },
                                    ),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: _isSubmitting
                                            ? null
                                            : _sendPasswordReset,
                                        style: TextButton.styleFrom(
                                          foregroundColor: _darkGreen,
                                        ),
                                        child: const Text(
                                          'Esqueci minha senha',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    FilledButton(
                                      onPressed: _isSubmitting
                                          ? null
                                          : _isRegistering
                                          ? _submitRegistration
                                          : _submitLogin,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: _green,
                                        foregroundColor: _white,
                                        minimumSize: const Size.fromHeight(54),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                        textStyle: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      child: _isSubmitting
                                          ? const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Text(
                                                  _isRegistering
                                                      ? 'Criar conta'
                                                      : 'Entrar',
                                                ),
                                                const SizedBox(width: 14),
                                                const Icon(
                                                  Icons.arrow_forward,
                                                  size: 22,
                                                ),
                                              ],
                                            ),
                                    ),
                                    const SizedBox(height: 26),
                                    const Row(
                                      children: [
                                        Expanded(child: Divider()),
                                        Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 14,
                                          ),
                                          child: Text(
                                            'ou continue com',
                                            style: TextStyle(
                                              color: Color(0xFF758589),
                                            ),
                                          ),
                                        ),
                                        Expanded(child: Divider()),
                                      ],
                                    ),
                                    const SizedBox(height: 22),
                                    OutlinedButton.icon(
                                      onPressed: () => _showMessage(
                                        'O login com Google ainda não está conectado.',
                                      ),
                                      icon: SvgPicture.asset(
                                        'assets/google.svg',
                                        width: 20,
                                        height: 20,
                                        semanticsLabel: 'Google',
                                      ),
                                      label: const Text('Entrar com Google'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: _darkGreen,
                                        minimumSize: const Size.fromHeight(52),
                                        side: const BorderSide(
                                          color: Color(0xFFDCE6E3),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 22),
                                    Wrap(
                                      alignment: WrapAlignment.center,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          _isRegistering
                                              ? 'Já tem uma conta? '
                                              : 'Ainda não tem uma conta? ',
                                          style: TextStyle(
                                            color: Color(0xFF758589),
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () => setState(() {
                                            _isRegistering = !_isRegistering;
                                            _showLoginForm = true;
                                          }),
                                          style: TextButton.styleFrom(
                                            foregroundColor: _green,
                                            padding: EdgeInsets.zero,
                                            minimumSize: const Size(0, 40),
                                          ),
                                          child: Text(
                                            _isRegistering
                                                ? 'Entrar'
                                                : 'Criar conta',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ]
                          : [
                              const SizedBox(height: 36),
                              const _BrandHeader(),
                              const SizedBox(height: 36),
                              const Text(
                                'Bem-vindo ao eTem!',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _darkGreen,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              const _WelcomeMessage(),
                              const SizedBox(height: 28),
                              const _WelcomeIllustration(),
                              const SizedBox(height: 36),
                              FilledButton(
                                onPressed: () {
                                  setState(() {
                                    _showLoginForm = true;
                                  });
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: _green,
                                  foregroundColor: _white,
                                  minimumSize: const Size.fromHeight(56),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                child: const Text('Começar agora'),
                              ),
                              const SizedBox(height: 18),
                              Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  const Text(
                                    'Já tem uma conta? ',
                                    style: TextStyle(color: Color(0xFF607475)),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      setState(() {
                                        _showLoginForm = true;
                                      });
                                    },
                                    style: TextButton.styleFrom(
                                      foregroundColor: _darkGreen,
                                      padding: EdgeInsets.zero,
                                      minimumSize: const Size(0, 40),
                                    ),
                                    child: const Text(
                                      'Faça seu login',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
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
          ),
        ],
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/etem-logo.svg',
      height: 112,
      fit: BoxFit.contain,
      semanticsLabel: 'eTem! Perguntou se tem? eTem!',
    );
  }
}

class _WelcomeMessage extends StatelessWidget {
  const _WelcomeMessage();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        RichText(
          textAlign: TextAlign.center,
          text: const TextSpan(
            style: TextStyle(
              color: _darkGreen,
              fontSize: 25,
              height: 1.2,
              fontWeight: FontWeight.w700,
            ),
            children: [
              TextSpan(text: 'Tem perto? '),
              TextSpan(
                text: 'eTem!',
                style: TextStyle(color: _green),
              ),
            ],
          ),
        ),
        const SizedBox(height: 7),
        const Text(
          'Encontre o que procura na sua cidade.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF607475), fontSize: 14),
        ),
      ],
    );
  }
}

class _WelcomeIllustration extends StatelessWidget {
  const _WelcomeIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 148,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 176,
            height: 132,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(48),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFB8F0D8), Color(0xFFEAF9F2)],
              ),
            ),
          ),
          Positioned(
            top: 12,
            left: 42,
            child: _IllustrationBadge(
              icon: Icons.shopping_bag_rounded,
              color: _darkGreen,
            ),
          ),
          Positioned(
            bottom: 12,
            right: 42,
            child: _IllustrationBadge(
              icon: Icons.location_on_rounded,
              color: _darkGreen,
            ),
          ),
          Container(
            width: 96,
            height: 82,
            decoration: BoxDecoration(
              color: _white,
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: _darkGreen.withValues(alpha: 0.14),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(
              Icons.storefront_rounded,
              color: _darkGreen,
              size: 52,
            ),
          ),
        ],
      ),
    );
  }
}

class _IllustrationBadge extends StatelessWidget {
  const _IllustrationBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: _darkGreen.withValues(alpha: 0.10),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}

class _LoginBackgroundPainter extends CustomPainter {
  const _LoginBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE7FBF3), Color(0xFFF7FCFA), _white],
          stops: [0, 0.46, 1],
        ).createShader(bounds),
    );

    final topWave = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.62, 0)
      ..cubicTo(
        size.width * 0.52,
        size.height * 0.055,
        size.width * 0.35,
        size.height * 0.06,
        size.width * 0.22,
        size.height * 0.085,
      )
      ..cubicTo(
        size.width * 0.11,
        size.height * 0.105,
        size.width * 0.06,
        size.height * 0.13,
        0,
        size.height * 0.17,
      )
      ..close();
    canvas.drawPath(topWave, Paint()..color = const Color(0x552AD08B));

    final topHighlight = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.43, 0)
      ..cubicTo(
        size.width * 0.37,
        size.height * 0.035,
        size.width * 0.20,
        size.height * 0.05,
        0,
        size.height * 0.105,
      )
      ..close();
    canvas.drawPath(topHighlight, Paint()..color = const Color(0x332AD08B));

    final lowerWave = Path()
      ..moveTo(0, size.height * 0.92)
      ..cubicTo(
        size.width * 0.22,
        size.height * 0.85,
        size.width * 0.45,
        size.height * 0.94,
        size.width * 0.67,
        size.height * 0.89,
      )
      ..cubicTo(
        size.width * 0.82,
        size.height * 0.87,
        size.width * 0.91,
        size.height * 0.81,
        size.width,
        size.height * 0.78,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      lowerWave,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x993FE0AC), Color(0xCC0B6258)],
        ).createShader(bounds),
    );

    final lowerHighlight = Path()
      ..moveTo(0, size.height * 0.96)
      ..cubicTo(
        size.width * 0.23,
        size.height * 0.90,
        size.width * 0.43,
        size.height * 0.96,
        size.width * 0.61,
        size.height * 0.96,
      )
      ..cubicTo(
        size.width * 0.38,
        size.height * 0.99,
        size.width * 0.18,
        size.height * 0.995,
        0,
        size.height,
      )
      ..close();
    canvas.drawPath(lowerHighlight, Paint()..color = const Color(0x774DE0B2));
  }

  @override
  bool shouldRepaint(covariant _LoginBackgroundPainter oldDelegate) => false;
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(color: _darkGreen, fontWeight: FontWeight.w600),
    );
  }
}

InputDecoration _inputDecoration({
  required String hint,
  required IconData icon,
}) {
  return InputDecoration(
    hintText: hint,
    prefixIcon: Icon(icon, color: _darkGreen),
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
