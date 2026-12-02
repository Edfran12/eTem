import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/store_payment_config_repository.dart';

/// Tela para cada empresa conectar sua própria conta Asaas (Pix e Boleto) ou
/// utilizar a conexão padrão Asaas Sandbox do eTem para testes.
class StorePaymentConnectionPage extends StatefulWidget {
  const StorePaymentConnectionPage({
    required this.storeOwnerUid,
    this.storeName = 'Minha Loja',
    this.repository,
    super.key,
  });

  final String storeOwnerUid;
  final String storeName;
  final StorePaymentConfigDataSource? repository;

  @override
  State<StorePaymentConnectionPage> createState() =>
      _StorePaymentConnectionPageState();
}

class _StorePaymentConnectionPageState
    extends State<StorePaymentConnectionPage> {
  final _apiKeyController = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  bool _obscureKey = true;
  bool _useDefaultSandbox = true;
  String _environment = 'sandbox';
  String _savedMaskedKey = '';

  StorePaymentConfigDataSource get _repo =>
      widget.repository ?? StorePaymentConfigRepository();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final cfg = await _repo.getConfig(widget.storeOwnerUid);
      if (!mounted) return;
      setState(() {
        _useDefaultSandbox = cfg.useDefaultSandbox;
        _environment = cfg.environment;
        _savedMaskedKey = cfg.maskedApiKey;
        _apiKeyController.text = cfg.apiKey;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final key = _apiKeyController.text.trim();
    if (!_useDefaultSandbox && key.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe sua chave API Asaas ou ative o Sandbox padrão.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFFE11D48),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final config = StorePaymentConfig(
        provider: 'asaas',
        environment: _useDefaultSandbox ? 'sandbox' : _environment,
        apiKey: _useDefaultSandbox ? '' : key,
        useDefaultSandbox: _useDefaultSandbox,
      );
      await _repo.saveConfig(
        storeOwnerUid: widget.storeOwnerUid,
        config: config,
      );
      if (!mounted) return;
      setState(() {
        _saving = false;
        _savedMaskedKey = config.maskedApiKey;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Conexão Asaas salva com segurança!'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryGreen,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Não foi possível salvar a conexão: $e'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFFE11D48),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = EtemThemeColors.of(context);
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.headerBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Text(
          'Conexão de Pagamentos',
          style: TextStyle(
            color: c.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: c.border),
        ),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: c.brandGreen))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                // Cabeçalho do provedor padrão Asaas
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: c.brandGreen.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: c.accentSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.account_balance_wallet_rounded,
                          color: c.brandGreen,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Asaas (Padrão · Pix e Boleto)',
                              style: TextStyle(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _useDefaultSandbox
                                  ? 'Conectado ao Asaas Sandbox padrão do eTem para testes.'
                                  : 'Conectado com chave própria (${_environment == 'production' ? 'Produção' : 'Sandbox'}).',
                              style: TextStyle(
                                color: c.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: c.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        value: _useDefaultSandbox,
                        activeTrackColor: AppColors.primaryGreen,
                        title: Text(
                          'Usar Asaas Sandbox padrão do eTem',
                          style: TextStyle(
                            color: c.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          'Todas as lojas já nascem conectadas no Sandbox para gerar Pix, Boleto e testar confirmação.',
                          style: TextStyle(color: c.textMuted, fontSize: 12),
                        ),
                        onChanged: (val) =>
                            setState(() => _useDefaultSandbox = val),
                      ),
                      if (!_useDefaultSandbox) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Ambiente da sua conta Asaas',
                          style: TextStyle(
                            color: c.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: ChoiceChip(
                                label: const SizedBox(
                                  width: double.infinity,
                                  child: Text(
                                    'Sandbox (Testes)',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                selected: _environment == 'sandbox',
                                showCheckmark: false,
                                selectedColor: c.chipSelectedBg,
                                backgroundColor: c.subtle,
                                side: BorderSide(
                                  color: _environment == 'sandbox'
                                      ? c.brandGreen
                                      : c.border,
                                ),
                                onSelected: (_) =>
                                    setState(() => _environment = 'sandbox'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ChoiceChip(
                                label: const SizedBox(
                                  width: double.infinity,
                                  child: Text(
                                    'Produção',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                selected: _environment == 'production',
                                showCheckmark: false,
                                selectedColor: c.chipSelectedBg,
                                backgroundColor: c.subtle,
                                side: BorderSide(
                                  color: _environment == 'production'
                                      ? c.brandGreen
                                      : c.border,
                                ),
                                onSelected: (_) =>
                                    setState(() => _environment = 'production'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _apiKeyController,
                          obscureText: _obscureKey,
                          style: TextStyle(
                            color: c.textPrimary,
                            fontSize: 13,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Chave API Asaas da empresa',
                            hintText: r'$aact_...',
                            helperText: _savedMaskedKey.isNotEmpty
                                ? 'Chave salva: $_savedMaskedKey'
                                : 'Armazenada de forma privada e usada apenas pelo backend.',
                            filled: true,
                            fillColor: c.inputFill,
                            suffixIcon: IconButton(
                              onPressed: () =>
                                  setState(() => _obscureKey = !_obscureKey),
                              icon: Icon(
                                _obscureKey
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: c.textMuted,
                              ),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: c.border),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined, size: 19),
                  label: Text(
                    _saving ? 'Salvando...' : 'Salvar conexão Asaas',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
    );
  }
}
