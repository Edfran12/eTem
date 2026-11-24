import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../features/authentication/data/auth_gateway.dart';
import '../../features/profile/data/repositories/admin_store_provisioning_service.dart';
import 'step_wizard_sheet.dart';

/// Exibe o modal compartilhado para o Administrador visualizar UID/e-mail,
/// atualizar credenciais ou enviar redefinição de senha de lojas e patrocinadores.
Future<void> showAccountAccessDialog(
  BuildContext context, {
  required String ownerUid,
  required String entityLabel,
  required ManagedAccount? account,
  required AdminStoreProvisioningGateway gateway,
  required void Function(String message, {bool isError}) onMessage,
  String fallbackEmail = '',
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _AccountAccessDialog(
      ownerUid: ownerUid,
      entityLabel: entityLabel,
      account: account,
      fallbackEmail: fallbackEmail,
      gateway: gateway,
      onMessage: onMessage,
    ),
  );
}

class _AccountAccessDialog extends StatefulWidget {
  const _AccountAccessDialog({
    required this.ownerUid,
    required this.entityLabel,
    required this.account,
    required this.fallbackEmail,
    required this.gateway,
    required this.onMessage,
  });

  final String ownerUid;
  final String entityLabel;
  final ManagedAccount? account;
  final String fallbackEmail;
  final AdminStoreProvisioningGateway gateway;
  final void Function(String message, {bool isError}) onMessage;

  @override
  State<_AccountAccessDialog> createState() => _AccountAccessDialogState();
}

class _AccountAccessDialogState extends State<_AccountAccessDialog> {
  late final TextEditingController _emailCtrl;
  final _currentPasswordCtrl = TextEditingController();
  final _newPasswordCtrl = TextEditingController();
  var _obscureCurrent = true;
  var _obscureNew = true;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    final initialEmail = (widget.account?.email ?? '').trim().isNotEmpty
        ? widget.account!.email.trim()
        : widget.fallbackEmail.trim();
    _emailCtrl = TextEditingController(text: initialEmail);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _currentPasswordCtrl.dispose();
    _newPasswordCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendReset() async {
    final targetEmail = _emailCtrl.text.trim();
    if (targetEmail.isEmpty) return;
    setState(() => _busy = true);
    try {
      await widget.gateway.sendPasswordReset(targetEmail);
      if (mounted) Navigator.pop(context);
      widget.onMessage('Link de redefinição enviado para $targetEmail.');
    } on Object catch (e) {
      widget.onMessage(authenticationErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveAccess() async {
    final email = _emailCtrl.text.trim();
    final currentPwd = _currentPasswordCtrl.text;
    final newPwd = _newPasswordCtrl.text;
    if (email.isEmpty || !email.contains('@')) {
      widget.onMessage('Informe um e-mail válido.', isError: true);
      return;
    }
    if (newPwd.isNotEmpty && newPwd.length < 6) {
      widget.onMessage(
        'A nova senha precisa ter no mínimo 6 caracteres.',
        isError: true,
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final account =
          widget.account ??
          (widget.fallbackEmail.trim().isNotEmpty
              ? ManagedAccount(
                  uid: widget.ownerUid,
                  email: widget.fallbackEmail.trim(),
                  displayName: widget.entityLabel,
                  role: 'sponsor',
                )
              : null);
      if (currentPwd.isNotEmpty && account != null) {
        await widget.gateway.updateStoreCredentials(
          account: account,
          currentPassword: currentPwd,
          newEmail: email,
          newPassword: newPwd,
        );
      } else if (newPwd.isNotEmpty) {
        throw StateError(
          'Informe a senha atual ou use "Enviar link de redefinição".',
        );
      } else {
        await widget.gateway.updateStoredAccountEmailRecord(
          uid: widget.ownerUid,
          email: email,
          displayName: widget.entityLabel,
        );
      }
      if (mounted) Navigator.pop(context);
      widget.onMessage('Configurações de acesso atualizadas!');
    } on Object catch (e) {
      widget.onMessage(authenticationErrorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final targetEmail = _emailCtrl.text.trim();

    return AlertDialog(
      backgroundColor: tokens.cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Row(
        children: [
          Icon(Icons.vpn_key_rounded, color: tokens.brandGreen),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Acesso · ${widget.entityLabel}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: tokens.title,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.ownerUid.trim().isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: tokens.subtleBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'UID: ${widget.ownerUid}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: tokens.muted,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copiar UID',
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: widget.ownerUid),
                          );
                          widget.onMessage('UID copiado!');
                        },
                        icon: const Icon(Icons.copy_rounded, size: 16),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                onChanged: (_) => setState(() {}),
                decoration: wizardInputDecoration(
                  context,
                  label: 'E-mail de login',
                  hint: 'Ex.: parceiro@etem.app',
                  prefixIcon: const Icon(Icons.alternate_email_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _currentPasswordCtrl,
                obscureText: _obscureCurrent,
                decoration: wizardInputDecoration(
                  context,
                  label: 'Senha atual (para alterar e-mail/senha agora)',
                  hint: 'Padrão: ${AdminStoreProvisioningGateway.defaultPassword}',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setState(() => _obscureCurrent = !_obscureCurrent),
                    icon: Icon(
                      _obscureCurrent
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _newPasswordCtrl,
                obscureText: _obscureNew,
                decoration: wizardInputDecoration(
                  context,
                  label: 'Nova senha (mín. 6 caracteres)',
                  hint: 'Opcional se for apenas atualizar o registro',
                  prefixIcon: const Icon(Icons.password_rounded),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscureNew = !_obscureNew),
                    icon: Icon(
                      _obscureNew
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _busy || targetEmail.isEmpty ? null : _sendReset,
                icon: const Icon(Icons.mark_email_read_outlined, size: 18),
                label: const Text('Enviar link de redefinição de senha'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Fechar'),
        ),
        FilledButton(
          onPressed: _busy ? null : _saveAccess,
          child: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Salvar acesso'),
        ),
      ],
    );
  }
}
