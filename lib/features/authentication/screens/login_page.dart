import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../data/auth_gateway.dart';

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
  bool _rememberMe = true;
  bool _isSubmitting = false;
  String? _registrationSuccessMessage;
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
    setState(() {
      _isSubmitting = true;
      _registrationSuccessMessage = null;
    });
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
    setState(() {
      _isSubmitting = true;
      _registrationSuccessMessage = null;
    });
    try {
      final createdUser = await _authGateway.register(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        accountType: _accountType,
      );
      if (!mounted) return;
      final createdName = createdUser.displayName.trim();
      _passwordController.clear();
      _nameController.clear();
      setState(() {
        _isRegistering = false;
        _showLoginForm = true;
        _registrationSuccessMessage = createdName.isNotEmpty
            ? 'Conta de $createdName criada com sucesso! Faça login para entrar.'
            : 'Conta criada com sucesso! Faça login para entrar.';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Usuário criado com sucesso! Faça login para entrar.',
          ),
          backgroundColor: AppColors.primaryGreen,
          behavior: SnackBarBehavior.floating,
        ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = EtemThemeColors.of(context);
    final inAuthForm = _showLoginForm || _isRegistering;

    return Scaffold(
      backgroundColor: palette.backgroundBottom,
      body: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _LoginBackgroundPainter(isDark: isDark)),
          SafeArea(
            child: Stack(
              fit: StackFit.expand,
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: 440,
                        minHeight:
                            (MediaQuery.sizeOf(context).height -
                                    MediaQuery.paddingOf(context).vertical -
                                    MediaQuery.viewInsetsOf(context).bottom -
                                    36)
                                .clamp(0.0, double.infinity)
                                .toDouble(),
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: inAuthForm
                              ? _buildFormChildren(context, palette, isDark)
                              : _buildWelcomeChildren(palette, isDark),
                        ),
                      ),
                    ),
                  ),
                ),
                // Botão flutuante discreto na tela inicial para alternar tema claro/escuro sem deslocar a centralização
                if (!inAuthForm)
                  Positioned(
                    top: 10,
                    right: 18,
                    child: _ThemeToggleButton(
                      isDark: isDark,
                      palette: palette,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildWelcomeChildren(EtemThemeColors palette, bool isDark) {
    return [
      _BrandHeader(palette: palette, logoSize: 82),
      const SizedBox(height: 16),
      _WelcomeIllustration(palette: palette),
      const SizedBox(height: 22),
      Text(
        'Bem-vindo ao eTem!',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: palette.textMuted,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 4),
      RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 27,
            height: 1.15,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
          children: [
            const TextSpan(text: 'Tem perto? '),
            TextSpan(
              text: 'eTem!',
              style: TextStyle(color: palette.brandGreen),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      Text(
        'Encontre produtos e lojas da sua cidade\ne fale direto com o lojista.',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: palette.textMuted,
          fontSize: 14,
          height: 1.35,
          fontWeight: FontWeight.w500,
        ),
      ),
      const SizedBox(height: 20),
      _PageDotsIndicator(palette: palette),
      const SizedBox(height: 26),
      Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: palette.brandGreen.withValues(alpha: isDark ? 0.28 : 0.24),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: FilledButton(
          onPressed: () {
            setState(() {
              _showLoginForm = true;
            });
          },
          style: FilledButton.styleFrom(
            backgroundColor: palette.brandGreen,
            foregroundColor: palette.onPrimary,
            minimumSize: const Size.fromHeight(54),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          child: const Text('Começar agora'),
        ),
      ),
      const SizedBox(height: 14),
      Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Já tem uma conta? ',
            style: TextStyle(color: palette.textMuted, fontSize: 13.5),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _showLoginForm = true;
              });
            },
            style: TextButton.styleFrom(
              foregroundColor: palette.brandGreen,
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 36),
            ),
            child: Text(
              'Faça seu login',
              style: TextStyle(
                color: palette.brandGreen,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline,
                decorationColor: palette.brandGreen,
              ),
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _buildFormChildren(
    BuildContext context,
    EtemThemeColors palette,
    bool isDark,
  ) {
    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Material(
            color: palette.inputFill,
            shape: CircleBorder(side: BorderSide(color: palette.border)),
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
              icon: Icon(
                Icons.arrow_back_rounded,
                color: palette.textPrimary,
                size: 20,
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ThemeToggleButton(isDark: isDark, palette: palette),
              if (_isRegistering) ...[
                const SizedBox(width: 10),
                _GlowingLogo(logoSize: 40, accent: palette.brandGreen),
              ],
            ],
          ),
        ],
      ),
      if (!_isRegistering) ...[
        const SizedBox(height: 6),
        _BrandHeader(palette: palette, logoSize: 66),
        const SizedBox(height: 18),
      ] else
        const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isRegistering ? 'Crie sua conta' : 'Acesse sua conta',
              textAlign: _isRegistering ? TextAlign.left : TextAlign.center,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 23,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _isRegistering
                  ? 'Escolha como você vai usar o eTem.'
                  : 'Entre para encontrar o que tem perto de você.',
              textAlign: _isRegistering ? TextAlign.left : TextAlign.center,
              style: TextStyle(
                color: palette.textMuted,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 18),
            if (!_isRegistering && _registrationSuccessMessage != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: palette.accentSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: palette.brandGreen.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: palette.brandGreen,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _registrationSuccessMessage!,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (_isRegistering) ...[
              _SegmentedAccountSelector(
                selected: _accountType,
                enabled: !_isSubmitting,
                palette: palette,
                onChanged: (type) => setState(() => _accountType = type),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameController,
                style: TextStyle(color: palette.textPrimary, fontSize: 14.5),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: _pillInputDecoration(
                  hint: _accountType == AccountType.advertiser
                      ? 'Nome da loja ou responsável'
                      : 'Nome completo',
                  icon: _accountType == AccountType.advertiser
                      ? Icons.storefront_outlined
                      : Icons.person_outline_rounded,
                  palette: palette,
                ),
                validator: (value) {
                  if (!_isRegistering) return null;
                  if ((value?.trim().length ?? 0) < 2) {
                    return 'Informe seu nome.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
            ],
            TextFormField(
              controller: _emailController,
              style: TextStyle(color: palette.textPrimary, fontSize: 14.5),
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: _pillInputDecoration(
                hint: 'E-mail ou telefone',
                icon: _isRegistering
                    ? Icons.mail_outline_rounded
                    : Icons.person_outline_rounded,
                palette: palette,
              ),
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isEmpty) {
                  return 'Informe seu e-mail.';
                }
                if (!email.contains('@') || !email.contains('.')) {
                  return 'Informe um e-mail válido.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passwordController,
              style: TextStyle(color: palette.textPrimary, fontSize: 14.5),
              obscureText: !_isPasswordVisible,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) =>
                  _isRegistering ? _submitRegistration() : _submitLogin(),
              decoration:
                  _pillInputDecoration(
                    hint: 'Senha',
                    icon: Icons.lock_outline_rounded,
                    palette: palette,
                  ).copyWith(
                    suffixIcon: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: IconButton(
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
                          color: palette.textMuted,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Informe sua senha.';
                }
                if (_isRegistering && value.length < 6) {
                  return 'Use pelo menos 6 caracteres.';
                }
                return null;
              },
            ),
            if (_isRegistering) ...[
              const SizedBox(height: 10),
              Text(
                'Mínimo de 8 caracteres, com letras e números.',
                style: TextStyle(color: palette.textMuted, fontSize: 11.5),
              ),
              const SizedBox(height: 6),
              RichText(
                text: TextSpan(
                  style: TextStyle(
                    color: palette.textMuted,
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                  children: [
                    const TextSpan(text: 'Ao criar a conta, você aceita os '),
                    TextSpan(
                      text: 'Termos de Uso',
                      style: TextStyle(
                        color: palette.brandGreen,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    const TextSpan(text: ' e a '),
                    TextSpan(
                      text: 'Política de Privacidade',
                      style: TextStyle(
                        color: palette.brandGreen,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ] else ...[
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: () => setState(() => _rememberMe = !_rememberMe),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: Checkbox(
                              value: _rememberMe,
                              onChanged: (v) =>
                                  setState(() => _rememberMe = v ?? true),
                              activeColor: palette.brandGreen,
                              checkColor: const Color(0xFF042220),
                              side: BorderSide(color: palette.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Lembrar-me',
                            style: TextStyle(
                              color: palette.textMuted,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _isSubmitting ? null : _sendPasswordReset,
                    style: TextButton.styleFrom(
                      foregroundColor: palette.brandGreen,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: Text(
                      'Esqueci minha senha',
                      style: TextStyle(
                        color: palette.brandGreen,
                        decoration: TextDecoration.underline,
                        decorationColor: palette.brandGreen,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            FilledButton(
              onPressed: _isSubmitting
                  ? null
                  : _isRegistering
                  ? _submitRegistration
                  : _submitLogin,
              style: FilledButton.styleFrom(
                backgroundColor: palette.brandGreen,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(50),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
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
                  : Text(_isRegistering ? 'Criar conta' : 'Entrar'),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: Divider(color: palette.border)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'ou',
                    style: TextStyle(
                      color: palette.textMuted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(child: Divider(color: palette.border)),
              ],
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => _showMessage(
                'O login com Google ainda não está conectado.',
              ),
              icon: SvgPicture.asset(
                'assets/google.svg',
                width: 18,
                height: 18,
                semanticsLabel: 'Google',
              ),
              label: const Text(
                'Entrar com Google',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: palette.inputFill,
                foregroundColor: palette.textPrimary,
                minimumSize: const Size.fromHeight(48),
                side: BorderSide(color: palette.border),
                shape: const StadiumBorder(),
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: () => _showMessage(
                'O login com Apple ainda não está conectado.',
              ),
              icon: Icon(
                Icons.apple_rounded,
                size: 20,
                color: isDark ? const Color(0xFF0A1D1E) : Colors.white,
              ),
              label: Text(
                _isRegistering ? 'Continuar com Apple' : 'Entrar com Apple',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: isDark
                    ? Colors.white
                    : const Color(0xFF0B2526),
                foregroundColor: isDark
                    ? const Color(0xFF0A1D1E)
                    : Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: const StadiumBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  _isRegistering
                      ? 'Já tem uma conta? '
                      : 'Não tem uma conta? ',
                  style: TextStyle(color: palette.textMuted, fontSize: 13),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _isRegistering = !_isRegistering;
                    _showLoginForm = true;
                  }),
                  style: TextButton.styleFrom(
                    foregroundColor: palette.brandGreen,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 34),
                  ),
                  child: Text(
                    _isRegistering ? 'Entrar' : 'Criar conta',
                    style: TextStyle(
                      color: palette.brandGreen,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      decoration: TextDecoration.underline,
                      decorationColor: palette.brandGreen,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ];
  }
}

class _ThemeToggleButton extends StatelessWidget {
  const _ThemeToggleButton({
    required this.isDark,
    required this.palette,
  });

  final bool isDark;
  final EtemThemeColors palette;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.inputFill,
      shape: CircleBorder(side: BorderSide(color: palette.border)),
      child: InkWell(
        onTap: AppTheme.toggleThemeMode,
        customBorder: const CircleBorder(),
        child: Tooltip(
          message: isDark ? 'Mudar para tema claro' : 'Mudar para tema escuro',
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              color: palette.brandGreen,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}

class _GlowingLogo extends StatelessWidget {
  const _GlowingLogo({
    required this.logoSize,
    required this.accent,
  });

  final double logoSize;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: logoSize,
      height: logoSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.24),
            blurRadius: 22,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Image.asset(
        'assets/logo/etem-logo.png',
        width: logoSize,
        height: logoSize,
        fit: BoxFit.contain,
        semanticLabel: 'eTem! Perguntou se tem? eTem!',
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({
    required this.palette,
    this.logoSize = 80,
  });

  final EtemThemeColors palette;
  final double logoSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _GlowingLogo(logoSize: logoSize, accent: palette.brandGreen),
        const SizedBox(height: 10),
        RichText(
          text: TextSpan(
            style: const TextStyle(
              fontSize: 33,
              height: 1.0,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.0,
            ),
            children: [
              TextSpan(
                text: 'e',
                style: TextStyle(color: palette.textPrimary),
              ),
              TextSpan(
                text: 'Tem',
                style: TextStyle(color: palette.brandGreen),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Sua loja, sempre com você!',
          style: TextStyle(
            color: palette.textMuted,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _WelcomeIllustration extends StatelessWidget {
  const _WelcomeIllustration({required this.palette});

  final EtemThemeColors palette;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 158,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Base horizontal estilizada
          Positioned(
            bottom: 8,
            left: 36,
            right: 36,
            child: Container(
              height: 8,
              decoration: BoxDecoration(
                color: palette.accentSoft,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          // Árvore minimalista à esquerda
          Positioned(
            left: 56,
            bottom: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: palette.brandGreen.withValues(alpha: 0.78),
                    shape: BoxShape.circle,
                  ),
                ),
                Container(
                  width: 3,
                  height: 18,
                  color: palette.textMuted.withValues(alpha: 0.45),
                ),
              ],
            ),
          ),
          // Smartphone central minimalista neon
          Container(
            width: 108,
            height: 142,
            decoration: BoxDecoration(
              color: palette.surfaceAlt,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: palette.brandGreen, width: 3),
              boxShadow: [
                BoxShadow(
                  color: palette.brandGreen.withValues(alpha: 0.14),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                const SizedBox(height: 8),
                Container(
                  height: 10,
                  color: palette.brandGreen,
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 44,
                        height: 34,
                        decoration: BoxDecoration(
                          color: palette.accentSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 4,
                            backgroundColor: palette.brandGreen,
                          ),
                          const SizedBox(width: 12),
                          CircleAvatar(
                            radius: 4,
                            backgroundColor: palette.brandGreen,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Pin de localização à direita
          Positioned(
            right: 52,
            bottom: 24,
            child: Icon(
              Icons.location_on_rounded,
              size: 74,
              color: palette.brandGreen.withValues(alpha: 0.84),
            ),
          ),
        ],
      ),
    );
  }
}

class _PageDotsIndicator extends StatelessWidget {
  const _PageDotsIndicator({required this.palette});

  final EtemThemeColors palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 24,
          height: 6,
          decoration: BoxDecoration(
            color: palette.brandGreen,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: palette.border,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: palette.border,
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }
}

class _SegmentedAccountSelector extends StatelessWidget {
  const _SegmentedAccountSelector({
    required this.selected,
    required this.enabled,
    required this.palette,
    required this.onChanged,
  });

  final AccountType selected;
  final bool enabled;
  final EtemThemeColors palette;
  final ValueChanged<AccountType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: palette.inputFill,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentOption(
              label: 'Cliente',
              isSelected: selected == AccountType.customer,
              palette: palette,
              onTap: enabled ? () => onChanged(AccountType.customer) : null,
            ),
          ),
          Expanded(
            child: _SegmentOption(
              label: 'Lojista',
              isSelected: selected == AccountType.advertiser,
              palette: palette,
              onTap: enabled ? () => onChanged(AccountType.advertiser) : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentOption extends StatelessWidget {
  const _SegmentOption({
    required this.label,
    required this.isSelected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final EtemThemeColors palette;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? palette.brandGreen : Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected
                  ? palette.onPrimary
                  : palette.textMuted,
              fontSize: 13.5,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginBackgroundPainter extends CustomPainter {
  const _LoginBackgroundPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final palette = EtemThemeColors.fromBrightness(isDark);
    final bounds = Offset.zero & size;

    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.backgroundTop, palette.backgroundBottom],
        ).createShader(bounds),
    );

    // Forma circular suave no canto superior direito igual ao mockup
    canvas.drawCircle(
      Offset(size.width * 0.92, size.height * 0.08),
      size.width * 0.44,
      Paint()
        ..color = palette.backgroundGlow.withValues(alpha: isDark ? 0.65 : 0.75),
    );

    if (!isDark) {
      // Onda suave na base para o tema claro
      final bottomWave = Path()
        ..moveTo(0, size.height * 0.91)
        ..quadraticBezierTo(
          size.width * 0.35,
          size.height * 0.87,
          size.width * 0.70,
          size.height * 0.92,
        )
        ..quadraticBezierTo(
          size.width * 0.88,
          size.height * 0.94,
          size.width,
          size.height * 0.88,
        )
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        bottomWave,
        Paint()..color = palette.backgroundGlow.withValues(alpha: 0.7),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LoginBackgroundPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

InputDecoration _pillInputDecoration({
  required String hint,
  required IconData icon,
  required EtemThemeColors palette,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(
      color: palette.textMuted,
      fontSize: 14,
      fontWeight: FontWeight.w500,
    ),
    prefixIcon: Padding(
      padding: const EdgeInsets.only(left: 16, right: 10),
      child: Icon(icon, color: palette.textMuted, size: 19),
    ),
    prefixIconConstraints: const BoxConstraints(minWidth: 46, minHeight: 24),
    filled: true,
    fillColor: palette.inputFill,
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide(color: palette.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide(color: palette.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide(color: palette.brandGreen, width: 1.6),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: const BorderSide(color: Colors.redAccent),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: const BorderSide(color: Colors.redAccent, width: 1.6),
    ),
  );
}
