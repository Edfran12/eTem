import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../authentication/data/auth_gateway.dart';
import '../../../campaigns/presentation/pages/seasonal_campaigns_management_page.dart';
import 'admin_carousel_settings_page.dart';
import 'store_management_page.dart';
import 'storefront_preview_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    this.authGateway,
    this.user,
    this.userRole = 'customer',
  });

  final AuthGateway? authGateway;
  final AuthenticatedUser? user;
  final String userRole;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F8),
      appBar: AppBar(
        title: const Text(
          'Meu Perfil',
          style: TextStyle(
            color: AppColors.darkPetrol,
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        centerTitle: false,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE9EFED), height: 1),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.paddingOf(context).bottom + 24,
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE9EFED)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x07173738),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 32,
                  backgroundColor: Color(0xFFD6F5E8),
                  child: Icon(
                    Icons.person_rounded,
                    size: 34,
                    color: AppColors.primaryGreen,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user != null && user!.displayName.isNotEmpty
                            ? user!.displayName
                            : 'Usuário eTem',
                        style: const TextStyle(
                          color: AppColors.darkPetrol,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        user?.email ?? _roleLabel,
                        style: const TextStyle(
                          color: Color(0xFF788685),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Editar perfil',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  color: AppColors.darkPetrol,
                  onPressed: () => _showComingSoon(context, 'Edição de perfil'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionLabel('ATIVIDADE'),
          const SizedBox(height: 8),
          _MenuCard(
            children: [
              _ProfileTile(
                icon: Icons.chat_bubble_outline_rounded,
                label: 'Contatos e conversas',
                subtitle: 'Histórico com lojas locais',
                onTap: () => _showComingSoon(context, 'Conversas com lojas'),
              ),
              const Divider(height: 1, indent: 56, color: Color(0xFFF0F4F2)),
              _ProfileTile(
                icon: Icons.history_rounded,
                label: 'Buscas recentes',
                subtitle: 'Histórico de pesquisas',
                onTap: () => _showComingSoon(context, 'Histórico de buscas'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const _SectionLabel('PREFERÊNCIAS'),
          const SizedBox(height: 8),
          _MenuCard(
            children: [
              _ProfileTile(
                icon: Icons.location_on_outlined,
                label: 'Minha localização padrão',
                subtitle: 'Feira de Santana, BA',
                onTap: () => _showComingSoon(context, 'Alterar cidade padrão'),
              ),
              const Divider(height: 1, indent: 56, color: Color(0xFFF0F4F2)),
              _ProfileTile(
                icon: Icons.notifications_outlined,
                label: 'Notificações e alertas',
                subtitle: 'Novidades de ofertas locais',
                onTap: () =>
                    _showComingSoon(context, 'Configuração de alertas'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const _SectionLabel('CONTA'),
          const SizedBox(height: 8),
          _MenuCard(
            children: [
              _ProfileTile(
                icon: Icons.help_outline_rounded,
                label: 'Ajuda e suporte',
                onTap: () => _showComingSoon(context, 'Central de ajuda'),
              ),
              const Divider(height: 1, indent: 56, color: Color(0xFFF0F4F2)),
              _ProfileTile(
                icon: Icons.logout_rounded,
                label: 'Sair da conta',
                textColor: const Color(0xFFE46E4E),
                iconColor: const Color(0xFFE46E4E),
                hideTrailing: true,
                onTap: () => _confirmLogout(context),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (userRole == 'admin' || userRole == 'advertiser') ...[
            _SectionLabel(userRole == 'admin' ? 'ADMINISTRAÇÃO' : 'MINHA LOJA'),
            const SizedBox(height: 8),
            _MenuCard(
              children: [
                _ProfileTile(
                  icon: Icons.view_carousel_outlined,
                  label: userRole == 'admin'
                      ? 'Gerenciar campanhas'
                      : 'Minhas campanhas',
                  subtitle: userRole == 'admin'
                      ? 'Gerencie campanhas de todos os anunciantes'
                      : 'Gerencie as campanhas da sua loja',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => AdminCarouselSettingsPage(
                          ownerUid: user?.uid,
                          isAdmin: userRole == 'admin',
                        ),
                      ),
                    );
                  },
                ),
                const Divider(
                  height: 1,
                  indent: 56,
                  color: Color(0xFFF0F4F2),
                ),
                _ProfileTile(
                  icon: Icons.calendar_month_rounded,
                  label: 'Gestão de Temporadas',
                  subtitle: 'Criar temporadas, ativar/desativar e definir produtos',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SeasonalCampaignsManagementPage(),
                      ),
                    );
                  },
                ),
                if (userRole == 'advertiser' && user != null) ...[
                  const Divider(
                    height: 1,
                    indent: 56,
                    color: Color(0xFFF0F4F2),
                  ),
                  _ProfileTile(
                    icon: Icons.storefront_outlined,
                    label: 'Ver perfil público da loja',
                    subtitle: 'Veja sua vitrine como os clientes veem',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => StorefrontPreviewPage(
                            ownerUid: user!.uid,
                            accountName: user!.displayName,
                          ),
                        ),
                      );
                    },
                  ),
                  const Divider(
                    height: 1,
                    indent: 56,
                    color: Color(0xFFF0F4F2),
                  ),
                  _ProfileTile(
                    icon: Icons.inventory_2_outlined,
                    label: 'Gerenciar loja e produtos',
                    subtitle: 'Edite os dados da loja e publique produtos',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => StoreManagementPage(
                            ownerUid: user!.uid,
                            accountName: user!.displayName,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 26),
          const Center(
            child: Text(
              'eTem v1.0.0 — Feito para o comércio local',
              style: TextStyle(color: Color(0xFF9AA5A3), fontSize: 11),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  static void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature será conectado futuramente.')),
    );
  }

  String get _roleLabel => switch (userRole) {
    'admin' => 'Administrador',
    'advertiser' => 'Lojista / anunciante',
    _ => 'Cliente eTem',
  };

  void _confirmLogout(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Deseja sair?'),
        content: const Text(
          'Você precisará fazer login novamente para acessar seus dados.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE46E4E),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.of(dialogContext).pop();
              final gateway = authGateway;
              if (gateway != null) {
                gateway.signOut().catchError((Object error) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Não foi possível sair: $error')),
                    );
                  }
                });
              }
            },
            child: const Text('Sair'),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF788685),
          fontSize: 11,
          letterSpacing: 1,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE9EFED)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.textColor,
    this.iconColor,
    this.hideTrailing = false,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  final Color? textColor;
  final Color? iconColor;
  final bool hideTrailing;

  @override
  Widget build(BuildContext context) {
    final effectiveTextColor = textColor ?? AppColors.darkPetrol;
    final effectiveIconColor = iconColor ?? AppColors.darkPetrol;

    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: effectiveIconColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: effectiveIconColor, size: 20),
      ),
      title: Text(
        label,
        style: TextStyle(
          color: effectiveTextColor,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: const TextStyle(color: Color(0xFF788685), fontSize: 12),
            )
          : null,
      trailing: hideTrailing
          ? null
          : const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFFBAC3C0),
              size: 22,
            ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    );
  }
}
