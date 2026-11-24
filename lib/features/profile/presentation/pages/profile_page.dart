import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../authentication/data/auth_gateway.dart';
import '../../../campaigns/presentation/pages/admin_season_review_page.dart';
import '../../../campaigns/presentation/pages/merchant_seasons_page.dart';
import '../../../campaigns/presentation/pages/seasonal_campaigns_management_page.dart';
import '../../../chat/presentation/pages/conversations_list_page.dart';
import '../../../communication/presentation/pages/admin_announcements_page.dart';
import '../../../communication/presentation/pages/notifications_center_page.dart';
import '../../../product_search/data/datasources/cloudinary_image_uploader.dart';
import '../../../sponsors/presentation/pages/admin_sponsors_page.dart';
import '../../../sponsors/presentation/pages/sponsor_profile_page.dart';
import '../../../suppliers/presentation/pages/admin_suppliers_page.dart';
import '../../../suppliers/presentation/pages/suppliers_catalog_page.dart';
import 'admin_carousel_settings_page.dart';
import 'admin_users_stores_page.dart';
import 'store_management_page.dart';
import 'storefront_preview_page.dart';

class ProfilePage extends StatefulWidget {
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
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String? _loadedPhotoUrl;

  @override
  void initState() {
    super.initState();
    _loadRemotePhoto();
  }

  @override
  void didUpdateWidget(covariant ProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user?.uid != widget.user?.uid) {
      _loadedPhotoUrl = null;
      _loadRemotePhoto();
    }
  }

  Future<void> _loadRemotePhoto() async {
    final uid = widget.user?.uid ?? '';
    final gateway = widget.authGateway;
    if (uid.isEmpty || gateway == null) return;
    try {
      final url = await gateway.profilePhotoUrlFor(uid);
      if (mounted && url.trim().isNotEmpty) {
        setState(() => _loadedPhotoUrl = url.trim());
      }
    } catch (_) {}
  }

  AuthenticatedUser? get _effectiveUser {
    final synced = UserProfileSync.resolve(widget.user);
    if (synced == null) return null;
    if (synced.photoUrl.trim().isEmpty &&
        (_loadedPhotoUrl ?? '').trim().isNotEmpty) {
      return synced.copyWith(photoUrl: _loadedPhotoUrl!.trim());
    }
    return synced;
  }

  String get _roleLabel => switch (widget.userRole) {
    'admin' => 'Administrador',
    'advertiser' => 'Lojista / anunciante',
    'sponsor' => 'Patrocinador',
    _ => 'Cliente eTem',
  };

  Future<void> _openEditProfileSheet(AuthenticatedUser? activeUser) async {
    final currentName = activeUser?.displayName.trim() ?? '';
    final currentPhoto = activeUser?.photoUrl.trim() ?? '';

    final result = await showModalBottomSheet<({String name, String photoUrl})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditProfileSheet(
        initialName: currentName,
        initialPhotoUrl: currentPhoto,
        emailOrRole: activeUser?.email ?? _roleLabel,
        authGateway: widget.authGateway,
        baseUser: activeUser,
      ),
    );
    if (!mounted || result == null) return;
    setState(() => _loadedPhotoUrl = result.photoUrl);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Perfil atualizado com sucesso!'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = isDark
        ? const Color(0xFF051F20)
        : const Color(0xFFF7F9F8);
    final surfaceBg = isDark ? const Color(0xFF0A2A2D) : Colors.white;
    final borderColor = isDark
        ? const Color(0xFF174549)
        : const Color(0xFFE9EFED);
    final dividerColor = isDark
        ? const Color(0xFF143C3F)
        : const Color(0xFFF0F4F2);
    final softGreenBg = isDark
        ? const Color(0xFF0D3D38)
        : const Color(0xFFD6F5E8);
    final titleColor = isDark
        ? const Color(0xFFF1F8F7)
        : AppColors.darkPetrol;
    final mutedColor = isDark
        ? const Color(0xFF9BB8B8)
        : const Color(0xFF788685);
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;

    return ValueListenableBuilder<AuthenticatedUser?>(
      valueListenable: UserProfileSync.notifier,
      builder: (context, _, _) {
        final activeUser = _effectiveUser;
        final displayName =
            activeUser != null && activeUser.displayName.trim().isNotEmpty
                ? activeUser.displayName.trim()
                : 'Usuário eTem';
        final photoUrl = activeUser?.photoUrl.trim() ?? '';
        final uid = activeUser?.uid ?? widget.user?.uid ?? '';

        return Scaffold(
          backgroundColor: scaffoldBg,
          appBar: AppBar(
            title: Text(
              'Meu Perfil',
              style: TextStyle(
                color: titleColor,
                fontWeight: FontWeight.w700,
                fontSize: 20,
              ),
            ),
            centerTitle: false,
            backgroundColor: surfaceBg,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            actions: [
              IconButton(
                tooltip: isDark ? 'Ativar tema claro' : 'Ativar tema escuro',
                onPressed: AppTheme.toggleThemeMode,
                icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  color: accentGreen,
                ),
              ),
              const SizedBox(width: 4),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(color: borderColor, height: 1),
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
                  color: surfaceBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor),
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
                    GestureDetector(
                      onTap: () => _openEditProfileSheet(activeUser),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: softGreenBg,
                              shape: BoxShape.circle,
                              border: Border.all(color: borderColor, width: 1.5),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: photoUrl.isNotEmpty
                                ? Image.network(
                                    photoUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Icon(
                                      Icons.person_rounded,
                                      size: 34,
                                      color: accentGreen,
                                    ),
                                  )
                                : Icon(
                                    Icons.person_rounded,
                                    size: 34,
                                    color: accentGreen,
                                  ),
                          ),
                          Positioned(
                            right: -2,
                            bottom: -2,
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: AppColors.primaryGreen,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: surfaceBg,
                                  width: 2,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                size: 12,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: titleColor,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            activeUser?.email ?? _roleLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: mutedColor,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Editar perfil',
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      color: titleColor,
                      onPressed: () => _openEditProfileSheet(activeUser),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const _SectionLabel('ATIVIDADE'),
              const SizedBox(height: 8),
              _MenuCard(
                surfaceBg: surfaceBg,
                borderColor: borderColor,
                children: [
                  _ProfileTile(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: 'Contatos e conversas',
                    subtitle: 'Mensagens privadas com lojas e clientes',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ConversationsListPage(
                            currentUid: uid,
                            currentUserName: displayName,
                            currentUserRole: widget.userRole,
                          ),
                        ),
                      );
                    },
                  ),
                  Divider(height: 1, indent: 56, color: dividerColor),
                  _ProfileTile(
                    icon: Icons.history_rounded,
                    label: 'Buscas recentes',
                    subtitle: 'Histórico de pesquisas',
                    onTap: () =>
                        _showComingSoon(context, 'Histórico de buscas'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const _SectionLabel('PREFERÊNCIAS'),
              const SizedBox(height: 8),
              _MenuCard(
                surfaceBg: surfaceBg,
                borderColor: borderColor,
                children: [
                  _ProfileTile(
                    icon: Icons.location_on_outlined,
                    label: 'Minha localização padrão',
                    subtitle: 'Feira de Santana, BA',
                    onTap: () =>
                        _showComingSoon(context, 'Alterar cidade padrão'),
                  ),
                  Divider(height: 1, indent: 56, color: dividerColor),
                  _ProfileTile(
                    icon: Icons.notifications_outlined,
                    label: 'Notificações e alertas',
                    subtitle: 'Avisos de campanhas, mensagens e atualizações',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => NotificationsCenterPage(
                            userUid: uid,
                            userRole: widget.userRole,
                          ),
                        ),
                      );
                    },
                  ),
                  Divider(height: 1, indent: 56, color: dividerColor),
                  _ProfileTile(
                    icon: isDark
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                    label: 'Modo escuro',
                    subtitle: isDark ? 'Tema escuro ativo' : 'Tema claro ativo',
                    trailing: Switch.adaptive(
                      value: isDark,
                      activeTrackColor: AppColors.primaryGreen,
                      onChanged: (_) => AppTheme.toggleThemeMode(),
                    ),
                    onTap: AppTheme.toggleThemeMode,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const _SectionLabel('CONTA'),
              const SizedBox(height: 8),
              _MenuCard(
                surfaceBg: surfaceBg,
                borderColor: borderColor,
                children: [
                  _ProfileTile(
                    icon: Icons.help_outline_rounded,
                    label: 'Ajuda e suporte',
                    onTap: () => _showComingSoon(context, 'Central de ajuda'),
                  ),
                  Divider(height: 1, indent: 56, color: dividerColor),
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
              if (widget.userRole == 'admin') ...[
                const _SectionLabel('ADMINISTRAÇÃO'),
                const SizedBox(height: 8),
                _MenuCard(
                  surfaceBg: surfaceBg,
                  borderColor: borderColor,
                  children: [
                    _ProfileTile(
                      icon: Icons.calendar_month_rounded,
                      label: 'Gestão de Temporadas',
                      subtitle: 'Criar, programar, publicar e encerrar temporadas',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                SeasonalCampaignsManagementPage(adminUid: uid),
                          ),
                        );
                      },
                    ),
                    Divider(height: 1, indent: 56, color: dividerColor),
                    _ProfileTile(
                      icon: Icons.fact_check_outlined,
                      label: 'Avaliar inscrições em temporadas',
                      subtitle: 'Aprovar, solicitar ajustes ou rejeitar produtos',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                AdminSeasonReviewPage(adminUid: uid),
                          ),
                        );
                      },
                    ),
                    Divider(height: 1, indent: 56, color: dividerColor),
                    _ProfileTile(
                      icon: Icons.workspace_premium_outlined,
                      label: 'Patrocinadores do menu',
                      subtitle: 'Configurar carrossel lateral de patrocinadores',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AdminSponsorsPage(),
                          ),
                        );
                      },
                    ),
                    Divider(height: 1, indent: 56, color: dividerColor),
                    _ProfileTile(
                      icon: Icons.factory_outlined,
                      label: 'Fornecedores cadastrados',
                      subtitle:
                          'Gerenciar fornecedores, vídeos, história e equipe',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AdminSuppliersPage(),
                          ),
                        );
                      },
                    ),
                    Divider(height: 1, indent: 56, color: dividerColor),
                    _ProfileTile(
                      icon: Icons.campaign_outlined,
                      label: 'Central de Comunicados',
                      subtitle: 'Enviar avisos aos lojistas e participantes',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                AdminAnnouncementsPage(adminUid: uid),
                          ),
                        );
                      },
                    ),
                    Divider(height: 1, indent: 56, color: dividerColor),
                    _ProfileTile(
                      icon: Icons.view_carousel_outlined,
                      label: 'Gerenciar campanhas',
                      subtitle: 'Gerencie campanhas de todos os anunciantes',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => AdminCarouselSettingsPage(
                              ownerUid: activeUser?.uid,
                              isAdmin: true,
                            ),
                          ),
                        );
                      },
                    ),
                    Divider(height: 1, indent: 56, color: dividerColor),
                    _ProfileTile(
                      icon: Icons.admin_panel_settings_outlined,
                      label: 'Usuários e lojas',
                      subtitle: 'Administrar contas, papéis e lojas parceiras',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AdminUsersStoresPage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ] else if (widget.userRole == 'advertiser' &&
                  activeUser != null) ...[
                const _SectionLabel('MINHA LOJA'),
                const SizedBox(height: 8),
                _MenuCard(
                  surfaceBg: surfaceBg,
                  borderColor: borderColor,
                  children: [
                    _ProfileTile(
                      icon: Icons.calendar_month_rounded,
                      label: 'Participar de temporadas',
                      subtitle:
                          'Inscreva produtos do catálogo e acompanhe análises',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => MerchantSeasonsPage(
                              ownerUid: activeUser.uid,
                              storeName: displayName,
                            ),
                          ),
                        );
                      },
                    ),
                    Divider(height: 1, indent: 56, color: dividerColor),
                    _ProfileTile(
                      icon: Icons.local_shipping_outlined,
                      label: 'Fornecedores parceiros',
                      subtitle:
                          'Veja vídeos, trajetória e contatos de fornecedores',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SuppliersCatalogPage(),
                          ),
                        );
                      },
                    ),
                    Divider(height: 1, indent: 56, color: dividerColor),
                    _ProfileTile(
                      icon: Icons.forum_outlined,
                      label: 'Mensagens dos clientes',
                      subtitle: 'Atenda clientes em tempo real',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ConversationsListPage(
                              currentUid: activeUser.uid,
                              currentUserName: displayName,
                              currentUserRole: 'advertiser',
                            ),
                          ),
                        );
                      },
                    ),
                    Divider(height: 1, indent: 56, color: dividerColor),
                    _ProfileTile(
                      icon: Icons.campaign_outlined,
                      label: 'Comunicados e avisos',
                      subtitle: 'Receba prazos, aprovações e informativos',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => NotificationsCenterPage(
                              userUid: activeUser.uid,
                              userRole: 'advertiser',
                              initialTabIndex: 1,
                            ),
                          ),
                        );
                      },
                    ),
                    Divider(height: 1, indent: 56, color: dividerColor),
                    _ProfileTile(
                      icon: Icons.view_carousel_outlined,
                      label: 'Minhas campanhas',
                      subtitle: 'Gerencie as campanhas da sua loja',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => AdminCarouselSettingsPage(
                              ownerUid: activeUser.uid,
                              isAdmin: false,
                            ),
                          ),
                        );
                      },
                    ),
                    Divider(height: 1, indent: 56, color: dividerColor),
                    _ProfileTile(
                      icon: Icons.storefront_outlined,
                      label: 'Ver perfil público da loja',
                      subtitle: 'Veja sua vitrine como os clientes veem',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => StorefrontPreviewPage(
                              ownerUid: activeUser.uid,
                              accountName: displayName,
                            ),
                          ),
                        );
                      },
                    ),
                    Divider(height: 1, indent: 56, color: dividerColor),
                    _ProfileTile(
                      icon: Icons.inventory_2_outlined,
                      label: 'Gerenciar loja e produtos',
                      subtitle: 'Edite os dados da loja e publique produtos',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => StoreManagementPage(
                              ownerUid: activeUser.uid,
                              accountName: displayName,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ] else if (widget.userRole == 'sponsor' &&
                  activeUser != null) ...[
                const _SectionLabel('PATROCINADOR DO eTEM'),
                const SizedBox(height: 8),
                _MenuCard(
                  surfaceBg: surfaceBg,
                  borderColor: borderColor,
                  children: [
                    _ProfileTile(
                      icon: Icons.workspace_premium_outlined,
                      label: 'Meu perfil de patrocinador',
                      subtitle:
                          'Edite apresentação, Instagram, WhatsApp e galeria',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => AdminSponsorsPage(
                              sponsorOwnerUid: activeUser.uid,
                            ),
                          ),
                        );
                      },
                    ),
                    Divider(height: 1, indent: 56, color: dividerColor),
                    _ProfileTile(
                      icon: Icons.groups_outlined,
                      label: 'Patrocinadores do eTem',
                      subtitle:
                          'Veja como sua marca aparece na vitrine oficial',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SponsorProfilePage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 26),
              Center(
                child: Text(
                  'eTem v1.0.0 — Feito para o comércio local',
                  style: TextStyle(color: mutedColor, fontSize: 11),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  static void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature será conectado futuramente.')),
    );
  }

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
              final gateway = widget.authGateway;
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

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({
    required this.initialName,
    required this.initialPhotoUrl,
    required this.emailOrRole,
    this.authGateway,
    this.baseUser,
  });

  final String initialName;
  final String initialPhotoUrl;
  final String emailOrRole;
  final AuthGateway? authGateway;
  final AuthenticatedUser? baseUser;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _photoUrlCtrl;
  bool _uploadingPhoto = false;
  bool _saving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _photoUrlCtrl = TextEditingController(text: widget.initialPhotoUrl);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _photoUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadPhoto(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1024,
      imageQuality: 84,
    );
    if (picked == null || !mounted) return;

    setState(() {
      _uploadingPhoto = true;
      _errorMessage = null;
    });
    try {
      final bytes = await picked.readAsBytes();
      final res = await CloudinaryImageUploader.upload(
        bytes: bytes,
        fileName: picked.name,
        folder: 'etem/avatars',
        tags: const ['avatar', 'profile'],
      );
      if (mounted) {
        setState(() => _photoUrlCtrl.text = res.secureUrl);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Erro ao enviar foto: $error');
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _errorMessage = null;
    });
    final name = _nameCtrl.text.trim();
    final photoUrl = _photoUrlCtrl.text.trim();

    try {
      final gateway = widget.authGateway;
      if (gateway != null) {
        await gateway.updateProfile(displayName: name, photoUrl: photoUrl);
      } else if (widget.baseUser != null) {
        UserProfileSync.notifier.value = widget.baseUser!.copyWith(
          displayName: name,
          photoUrl: photoUrl,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop((name: name, photoUrl: photoUrl));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorMessage = 'Não foi possível salvar: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF092427) : Colors.white;
    final subtleBg = isDark
        ? const Color(0xFF0F363A)
        : const Color(0xFFF4F7F5);
    final softGreenBg = isDark
        ? const Color(0xFF0D3D38)
        : const Color(0xFFD6F5E8);
    final borderColor = isDark
        ? const Color(0xFF174549)
        : const Color(0xFFE2E8F0);
    final titleColor = isDark
        ? const Color(0xFFF1F8F7)
        : AppColors.darkPetrol;
    final mutedColor = isDark
        ? const Color(0xFF9BB8B8)
        : const Color(0xFF64748B);
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;
    final currentPhoto = _photoUrlCtrl.text.trim();

    return Container(
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: borderColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Editar perfil',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.emailOrRole,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12.5, color: mutedColor),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: mutedColor),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Prévia da foto de perfil
              Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        color: softGreenBg,
                        shape: BoxShape.circle,
                        border: Border.all(color: accentGreen, width: 2),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: currentPhoto.isNotEmpty
                          ? Image.network(
                              currentPhoto,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.person_rounded,
                                size: 46,
                                color: accentGreen,
                              ),
                            )
                          : Icon(
                              Icons.person_rounded,
                              size: 46,
                              color: accentGreen,
                            ),
                    ),
                    if (_uploadingPhoto)
                      Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.48),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Ações rápidas de foto
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: _uploadingPhoto || _saving
                        ? null
                        : () => _pickAndUploadPhoto(ImageSource.gallery),
                    style: FilledButton.styleFrom(
                      backgroundColor: softGreenBg,
                      foregroundColor: accentGreen,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.photo_library_outlined, size: 17),
                    label: const Text('Galeria'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _uploadingPhoto || _saving
                        ? null
                        : () => _pickAndUploadPhoto(ImageSource.camera),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: titleColor,
                      side: BorderSide(color: borderColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.photo_camera_outlined, size: 17),
                    label: const Text('Câmera'),
                  ),
                  if (currentPhoto.isNotEmpty)
                    TextButton.icon(
                      onPressed: _uploadingPhoto || _saving
                          ? null
                          : () => setState(() => _photoUrlCtrl.clear()),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFE46E4E),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 17),
                      label: const Text('Remover foto'),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _nameCtrl,
                style: TextStyle(color: titleColor, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  labelText: 'Nome de exibição *',
                  labelStyle: TextStyle(color: mutedColor),
                  filled: true,
                  fillColor: subtleBg,
                  prefixIcon: Icon(Icons.badge_outlined, color: accentGreen),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: accentGreen, width: 1.5),
                  ),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Informe seu nome'
                    : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _photoUrlCtrl,
                onChanged: (_) => setState(() {}),
                keyboardType: TextInputType.url,
                style: TextStyle(color: titleColor, fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'URL da foto de perfil (opcional)',
                  hintText: 'https://...',
                  labelStyle: TextStyle(color: mutedColor),
                  hintStyle: TextStyle(color: mutedColor),
                  filled: true,
                  fillColor: subtleBg,
                  prefixIcon: Icon(Icons.link_rounded, color: accentGreen),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: accentGreen, width: 1.5),
                  ),
                ),
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorMessage!,
                  style: const TextStyle(
                    color: Color(0xFFE46E4E),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 18),

              FilledButton.icon(
                onPressed: _saving || _uploadingPhoto ? null : _save,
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
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_rounded, size: 19),
                label: Text(
                  _saving ? 'Salvando...' : 'Salvar alterações',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: TextStyle(
          color: isDark ? const Color(0xFF8CAEAE) : const Color(0xFF788685),
          fontSize: 11,
          letterSpacing: 1,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.children,
    required this.surfaceBg,
    required this.borderColor,
  });

  final List<Widget> children;
  final Color surfaceBg;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: surfaceBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: borderColor),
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
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  final Color? textColor;
  final Color? iconColor;
  final bool hideTrailing;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultTitleColor = isDark
        ? const Color(0xFFF1F8F7)
        : AppColors.darkPetrol;
    final defaultIconColor = isDark
        ? const Color(0xFF00E699)
        : AppColors.darkPetrol;
    final mutedColor = isDark
        ? const Color(0xFF9BB8B8)
        : const Color(0xFF788685);
    final chevronColor = isDark
        ? const Color(0xFF6B8F8F)
        : const Color(0xFFBAC3C0);

    final effectiveTextColor = textColor ?? defaultTitleColor;
    final effectiveIconColor = iconColor ?? defaultIconColor;

    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: effectiveIconColor.withValues(alpha: isDark ? 0.14 : 0.08),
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
              style: TextStyle(color: mutedColor, fontSize: 12),
            )
          : null,
      trailing:
          trailing ??
          (hideTrailing
              ? null
              : Icon(
                  Icons.chevron_right_rounded,
                  color: chevronColor,
                  size: 22,
                )),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    );
  }
}
