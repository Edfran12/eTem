import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/adaptive_logo_box.dart';
import '../../../product_search/domain/entities/store_profile.dart';
import '../../../product_search/presentation/widgets/store_profile_sections.dart';
import '../../domain/entities/supplier.dart';
import '../widgets/supplier_video_player.dart';

enum SupplierSectionFilter { all, videos, stories, leaders }

/// Tela completa do **Perfil do Fornecedor** com espaço dedicado para:
/// 1. Vídeos (player integrado MP4/Cloudinary + links YouTube/Reels/externos)
/// 2. Histórias institucionais e linha do tempo de marcos
/// 3. Responsáveis / Diretores e canais diretos de atendimento
class SupplierProfilePage extends StatefulWidget {
  const SupplierProfilePage({
    required this.supplier,
    this.onEditSupplier,
    this.urlLauncher,
    super.key,
  });

  final Supplier supplier;
  final VoidCallback? onEditSupplier;
  final Future<bool> Function(Uri uri)? urlLauncher;

  @override
  State<SupplierProfilePage> createState() => _SupplierProfilePageState();
}

class _SupplierProfilePageState extends State<SupplierProfilePage> {
  SupplierSectionFilter _activeFilter = SupplierSectionFilter.all;

  Future<void> _openUri(Uri uri, String fallbackLabel) async {
    final customLauncher = widget.urlLauncher;
    var ok = false;
    if (customLauncher != null) {
      ok = await customLauncher(uri);
    } else {
      try {
        ok =
            await launchUrl(uri, mode: LaunchMode.externalApplication) ||
            await launchUrl(uri, mode: LaunchMode.platformDefault);
      } catch (_) {
        ok = false;
      }
    }

    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Não foi possível abrir $fallbackLabel.'),
          backgroundColor: AppColors.darkTeal,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openNavigation() {
    final s = widget.supplier;
    showStoreNavigationSheet(
      context,
      store: StoreProfile(
        name: s.name,
        address: s.address,
        neighborhood: s.neighborhood,
        city: s.state.trim().isNotEmpty && s.city.trim().isNotEmpty
            ? '${s.city.trim()} - ${s.state.trim()}'
            : s.city.trim(),
        postalCode: s.postalCode,
        latitude: s.latitude,
        longitude: s.longitude,
        distanceInKm: 0,
        products: const [],
      ),
      urlLauncher: widget.urlLauncher,
    );
  }

  Future<void> _openWhatsApp([String? customPhone]) async {
    final raw = (customPhone ?? widget.supplier.whatsapp).trim().isNotEmpty
        ? (customPhone ?? widget.supplier.whatsapp)
        : widget.supplier.phone;
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Telefone/WhatsApp não informado.')),
      );
      return;
    }
    final normalized = digits.length <= 11 ? '55$digits' : digits;
    await _openUri(
      Uri.parse('https://wa.me/$normalized'),
      'WhatsApp',
    );
  }

  Future<void> _openPhoneCall([String? customPhone]) async {
    final raw = (customPhone ?? widget.supplier.phone).trim();
    final digits = raw.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) return;
    await _openUri(Uri(scheme: 'tel', path: digits), 'telefone');
  }

  Future<void> _openEmail([String? customEmail]) async {
    final email = (customEmail ?? widget.supplier.email).trim();
    if (email.isEmpty) return;
    await _openUri(Uri(scheme: 'mailto', path: email), 'e-mail');
  }

  Future<void> _openWebsite() async {
    final raw = widget.supplier.websiteUrl.trim();
    if (raw.isEmpty) return;
    final normalized = raw.startsWith('http://') || raw.startsWith('https://')
        ? raw
        : 'https://$raw';
    final uri = Uri.tryParse(normalized);
    if (uri == null) return;
    await _openUri(uri, 'site');
  }

  Future<void> _shareSupplier() async {
    final s = widget.supplier;
    final summary = [
      'Fornecedor no eTem: ${s.name}',
      if (s.segment.isNotEmpty) 'Segmento: ${s.segment}',
      if (s.formattedLocation.isNotEmpty) 'Local: ${s.formattedLocation}',
      if (s.phone.isNotEmpty) 'Contato: ${s.phone}',
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: summary));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Dados do fornecedor copiados para compartilhar!'),
        backgroundColor: AppColors.primaryGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.supplier;
    final tokens = StoreThemeTokens.of(context);
    final primary = Color(s.primaryColorValue);
    final secondary = Color(s.secondaryColorValue);

    final showVideos =
        _activeFilter == SupplierSectionFilter.all ||
        _activeFilter == SupplierSectionFilter.videos;
    final showStories =
        _activeFilter == SupplierSectionFilter.all ||
        _activeFilter == SupplierSectionFilter.stories;
    final showLeaders =
        _activeFilter == SupplierSectionFilter.all ||
        _activeFilter == SupplierSectionFilter.leaders;

    return Scaffold(
      backgroundColor: tokens.scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            // Barra superior compacta
            Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: tokens.surfaceBg,
                border: Border(bottom: BorderSide(color: tokens.dividerColor)),
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Voltar',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: Icon(
                      Icons.arrow_back_rounded,
                      color: tokens.titleColor,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Perfil do fornecedor',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: tokens.titleColor,
                      ),
                    ),
                  ),
                  if (widget.onEditSupplier != null)
                    TextButton.icon(
                      onPressed: widget.onEditSupplier,
                      icon: Icon(
                        Icons.edit_outlined,
                        size: 17,
                        color: tokens.brandGreenText,
                      ),
                      label: Text(
                        'Editar',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: tokens.brandGreenText,
                        ),
                      ),
                    ),
                  IconButton(
                    tooltip: 'Compartilhar fornecedor',
                    onPressed: _shareSupplier,
                    icon: Icon(Icons.share_outlined, color: tokens.titleColor),
                  ),
                ],
              ),
            ),

            // Conteúdo rolável principal
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Capa retangular limpa + identidade não circular
                    _buildHeroHeader(context, tokens, primary, secondary),
                    const SizedBox(height: 14),

                    // 2. Pills de filtro rápido para Vídeos / Histórias / Responsáveis
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _SectionFilterPill(
                            tokens: tokens,
                            label: 'Visão geral',
                            icon: Icons.dashboard_outlined,
                            selected:
                                _activeFilter == SupplierSectionFilter.all,
                            onTap: () => setState(
                              () => _activeFilter = SupplierSectionFilter.all,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _SectionFilterPill(
                            tokens: tokens,
                            label: 'Vídeos (${s.videos.length})',
                            icon: Icons.play_circle_outline_rounded,
                            selected:
                                _activeFilter == SupplierSectionFilter.videos,
                            onTap: () => setState(
                              () =>
                                  _activeFilter = SupplierSectionFilter.videos,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _SectionFilterPill(
                            tokens: tokens,
                            label: 'Histórias & Marcos',
                            icon: Icons.auto_stories_outlined,
                            selected:
                                _activeFilter == SupplierSectionFilter.stories,
                            onTap: () => setState(
                              () =>
                                  _activeFilter = SupplierSectionFilter.stories,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _SectionFilterPill(
                            tokens: tokens,
                            label: 'Responsáveis (${s.leaders.length})',
                            icon: Icons.people_outline_rounded,
                            selected:
                                _activeFilter == SupplierSectionFilter.leaders,
                            onTap: () => setState(
                              () =>
                                  _activeFilter = SupplierSectionFilter.leaders,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // 3. ESPAÇO DE VÍDEOS
                    if (showVideos) ...[
                      _SectionHeading(
                        tokens: tokens,
                        icon: Icons.videocam_rounded,
                        title: 'Espaço de Vídeo',
                        subtitle:
                            'Apresentação institucional, fábrica, estoque e demonstrações.',
                      ),
                      const SizedBox(height: 10),
                      if (s.videos.isEmpty)
                        _EmptySpaceCard(
                          tokens: tokens,
                          icon: Icons.ondemand_video_rounded,
                          message:
                              'Nenhum vídeo adicionado ainda para este fornecedor.',
                        )
                      else
                        Column(
                          children: [
                            for (var i = 0; i < s.videos.length; i++) ...[
                              SupplierVideoPlayerCard(
                                video: s.videos[i],
                                tokens: tokens,
                                urlLauncher: widget.urlLauncher,
                                isFeatured: i == 0,
                              ),
                              if (i < s.videos.length - 1)
                                const SizedBox(height: 12),
                            ],
                          ],
                        ),
                      const SizedBox(height: 22),
                    ],

                    // 4. ESPAÇO DE HISTÓRIAS & MARCOS
                    if (showStories) ...[
                      _SectionHeading(
                        tokens: tokens,
                        icon: Icons.auto_stories_rounded,
                        title: 'Histórias & Trajetória',
                        subtitle: s.foundedYear.trim().isNotEmpty
                            ? 'Desde ${s.foundedYear.trim()} · Propósito, diferenciais e conquistas.'
                            : 'Trajetória da empresa, valores e marcos importantes.',
                      ),
                      const SizedBox(height: 10),
                      _buildStorySection(tokens),
                      const SizedBox(height: 22),
                    ],

                    // 5. ESPAÇO DE RESPONSÁVEIS
                    if (showLeaders) ...[
                      _SectionHeading(
                        tokens: tokens,
                        icon: Icons.groups_rounded,
                        title: 'Responsáveis & Diretoria',
                        subtitle:
                            'Quem lidera a operação e atende lojistas e parceiros.',
                      ),
                      const SizedBox(height: 10),
                      _buildLeadersSection(tokens),
                      const SizedBox(height: 22),
                    ],

                    // 6. Condições comerciais & Localização no fim
                    if (_activeFilter == SupplierSectionFilter.all) ...[
                      _SectionHeading(
                        tokens: tokens,
                        icon: Icons.local_shipping_outlined,
                        title: 'Informações Comerciais & Localização',
                        subtitle: 'Atendimento, logística e rotas no mapa.',
                      ),
                      const SizedBox(height: 10),
                      _buildCommercialCard(tokens),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroHeader(
    BuildContext context,
    StoreThemeTokens tokens,
    Color primary,
    Color secondary,
  ) {
    final s = widget.supplier;
    final hasPhone = s.phone.trim().isNotEmpty || s.whatsapp.trim().isNotEmpty;
    final hasLocation =
        s.formattedLocation.isNotEmpty || s.address.trim().isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surfaceBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tokens.borderColor),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor,
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Capa retangular limpa
          Container(
            height: 112,
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [primary, secondary],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (s.coverPhotoUrl.trim().isNotEmpty)
                  Image.network(
                    s.coverPhotoUrl.trim(),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.05),
                        Colors.black.withValues(alpha: 0.45),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (s.verified)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGreen,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.verified_rounded,
                                color: Colors.white,
                                size: 13,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Fornecedor',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                if (s.foundedYear.trim().isNotEmpty)
                  Positioned(
                    bottom: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Desde ${s.foundedYear.trim()}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Logo retangular arredondada + Nome + Segmento + Localização clicável
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AdaptiveLogoBox(
                imageUrl: s.logoUrl,
                size: 58,
                borderRadius: 12,
                borderColor: tokens.borderColor,
                fallbackIcon: Icons.factory_outlined,
                fallbackIconSize: 28,
                fallbackIconColor: tokens.brandGreenText,
                fallbackBackgroundColor: tokens.surfaceMuted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.name,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: tokens.titleColor,
                        height: 1.15,
                      ),
                    ),
                    if (s.segment.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        s.segment.trim(),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: tokens.brandGreenText,
                        ),
                      ),
                    ],
                    if (hasLocation) ...[
                      const SizedBox(height: 4),
                      InkWell(
                        onTap: _openNavigation,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.location_on_rounded,
                                size: 14,
                                color: tokens.brandGreenText,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  s.formattedLocation.isNotEmpty
                                      ? s.formattedLocation
                                      : s.address.trim(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.mutedColor,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          if (s.headline.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              s.headline.trim(),
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: tokens.bodyColor,
              ),
            ),
          ],

          const SizedBox(height: 14),
          // Botões de ação rápida
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (hasPhone)
                FilledButton.icon(
                  onPressed: () => _openWhatsApp(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.chat_rounded, size: 17),
                  label: const Text(
                    'WhatsApp',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                  ),
                ),
              if (s.phone.trim().isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => _openPhoneCall(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.titleColor,
                    side: BorderSide(color: tokens.borderColor),
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.call_outlined, size: 17),
                  label: const Text(
                    'Ligar',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: _openNavigation,
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.titleColor,
                  side: BorderSide(color: tokens.borderColor),
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.directions_outlined, size: 17),
                label: const Text(
                  'Traçar rota',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
              if (s.email.trim().isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => _openEmail(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.titleColor,
                    side: BorderSide(color: tokens.borderColor),
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.mail_outline_rounded, size: 17),
                  label: const Text(
                    'E-mail',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              if (s.websiteUrl.trim().isNotEmpty)
                OutlinedButton.icon(
                  onPressed: _openWebsite,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.titleColor,
                    side: BorderSide(color: tokens.borderColor),
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.language_rounded, size: 17),
                  label: const Text(
                    'Site',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStorySection(StoreThemeTokens tokens) {
    final s = widget.supplier;
    final hasNarrative =
        s.institutionalStory.trim().isNotEmpty ||
        s.description.trim().isNotEmpty;
    final hasAnyStory =
        hasNarrative || s.milestones.isNotEmpty || s.differentials.isNotEmpty;

    if (!hasAnyStory) {
      return _EmptySpaceCard(
        tokens: tokens,
        icon: Icons.auto_stories_outlined,
        message: 'A história e trajetória deste fornecedor ainda serão publicadas.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasNarrative)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tokens.surfaceBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: tokens.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: tokens.softGreenBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.history_edu_rounded,
                        color: tokens.brandGreenText,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Nossa História',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: tokens.titleColor,
                        ),
                      ),
                    ),
                    if (s.foundedYear.trim().isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.softGreenBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Fundada em ${s.foundedYear.trim()}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: tokens.brandGreenText,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  s.institutionalStory.trim().isNotEmpty
                      ? s.institutionalStory.trim()
                      : s.description.trim(),
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.55,
                    color: tokens.bodyColor,
                  ),
                ),
                if (s.differentials.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: s.differentials.map((diff) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.surfaceMuted,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: tokens.borderColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 15,
                              color: tokens.brandGreenText,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                diff,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.titleColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        if (s.milestones.isNotEmpty) ...[
          if (hasNarrative) const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tokens.surfaceBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: tokens.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Marcos da Trajetória',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: tokens.titleColor,
                  ),
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < s.milestones.length; i++)
                  _MilestoneTimelineItem(
                    tokens: tokens,
                    milestone: s.milestones[i],
                    isLast: i == s.milestones.length - 1,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildLeadersSection(StoreThemeTokens tokens) {
    final leaders = widget.supplier.leaders;
    if (leaders.isEmpty) {
      return _EmptySpaceCard(
        tokens: tokens,
        icon: Icons.people_outline_rounded,
        message: 'Nenhum responsável cadastrado ainda para este fornecedor.',
      );
    }

    return Column(
      children: [
        for (var i = 0; i < leaders.length; i++) ...[
          _LeaderProfileCard(
            tokens: tokens,
            leader: leaders[i],
            onWhatsApp: leaders[i].phone.trim().isEmpty
                ? null
                : () => _openWhatsApp(leaders[i].phone),
            onEmail: leaders[i].email.trim().isEmpty
                ? null
                : () => _openEmail(leaders[i].email),
          ),
          if (i < leaders.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildCommercialCard(StoreThemeTokens tokens) {
    final s = widget.supplier;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.surfaceBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (s.address.trim().isNotEmpty || s.formattedLocation.isNotEmpty)
            InkWell(
              onTap: _openNavigation,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: tokens.softGreenBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: tokens.brandGreen.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.map_outlined,
                      color: tokens.brandGreenText,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.address.trim().isNotEmpty
                                ? s.address.trim()
                                : s.formattedLocation,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: tokens.titleColor,
                            ),
                          ),
                          if (s.address.trim().isNotEmpty &&
                              s.formattedLocation.isNotEmpty)
                            Text(
                              s.formattedLocation,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: tokens.mutedColor,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      'Rotas',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: tokens.brandGreenText,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: tokens.brandGreenText,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          _InfoLine(
            tokens: tokens,
            label: 'Horário de atendimento',
            value: s.operatingHours,
            valueColor: tokens.brandGreenText,
          ),
          if (s.minimumOrder.trim().isNotEmpty) ...[
            Divider(color: tokens.dividerColor, height: 20),
            _InfoLine(
              tokens: tokens,
              label: 'Pedido mínimo',
              value: s.minimumOrder.trim(),
            ),
          ],
          if (s.deliveryTimeLabel.trim().isNotEmpty) ...[
            Divider(color: tokens.dividerColor, height: 20),
            _InfoLine(
              tokens: tokens,
              label: 'Prazo médio de entrega',
              value: s.deliveryTimeLabel.trim(),
            ),
          ],
          if (s.servedCategories.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Categorias atendidas',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: tokens.mutedColor,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: s.servedCategories.map((cat) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surfaceMuted,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: tokens.borderColor),
                  ),
                  child: Text(
                    cat,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: tokens.titleColor,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionFilterPill extends StatelessWidget {
  const _SectionFilterPill({
    required this.tokens,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final StoreThemeTokens tokens;
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryGreen : tokens.surfaceBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.primaryGreen : tokens.borderColor,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : tokens.brandGreenText,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : tokens.titleColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.tokens,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final StoreThemeTokens tokens;
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: tokens.softGreenBg,
            borderRadius: BorderRadius.circular(11),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 19, color: tokens.brandGreenText),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w900,
                  color: tokens.titleColor,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: tokens.mutedColor),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MilestoneTimelineItem extends StatelessWidget {
  const _MilestoneTimelineItem({
    required this.tokens,
    required this.milestone,
    required this.isLast,
  });

  final StoreThemeTokens tokens;
  final SupplierMilestone milestone;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: tokens.softGreenBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: tokens.brandGreen.withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  milestone.year.trim().isEmpty ? 'Marco' : milestone.year.trim(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: tokens.brandGreenText,
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: tokens.borderColor,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    milestone.title.trim(),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: tokens.titleColor,
                    ),
                  ),
                  if (milestone.description.trim().isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      milestone.description.trim(),
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: tokens.bodyColor,
                      ),
                    ),
                  ],
                  if (milestone.imageUrl.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        milestone.imageUrl.trim(),
                        height: 120,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderProfileCard extends StatelessWidget {
  const _LeaderProfileCard({
    required this.tokens,
    required this.leader,
    this.onWhatsApp,
    this.onEmail,
  });

  final StoreThemeTokens tokens;
  final SupplierLeader leader;
  final VoidCallback? onWhatsApp;
  final VoidCallback? onEmail;

  String get _initials {
    final parts = leader.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'RS';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.surfaceBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: tokens.softGreenBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: tokens.borderColor),
                ),
                alignment: Alignment.center,
                child: leader.photoUrl.trim().isNotEmpty
                    ? Image.network(
                        leader.photoUrl.trim(),
                        fit: BoxFit.cover,
                        width: 54,
                        height: 54,
                        errorBuilder: (_, _, _) => Text(
                          _initials,
                          style: TextStyle(
                            color: tokens.brandGreenText,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      )
                    : Text(
                        _initials,
                        style: TextStyle(
                          color: tokens.brandGreenText,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      leader.name.trim(),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: tokens.titleColor,
                      ),
                    ),
                    if (leader.role.trim().isNotEmpty ||
                        leader.department.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        [
                          leader.role.trim(),
                          leader.department.trim(),
                        ].where((e) => e.isNotEmpty).join(' · '),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: tokens.brandGreenText,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (leader.bio.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              leader.bio.trim(),
              style: TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: tokens.bodyColor,
              ),
            ),
          ],
          if (onWhatsApp != null || onEmail != null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (onWhatsApp != null)
                  OutlinedButton.icon(
                    onPressed: onWhatsApp,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.brandGreenText,
                      side: BorderSide(
                        color: tokens.brandGreen.withValues(alpha: 0.4),
                      ),
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15),
                    label: Text(
                      leader.phone.trim(),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (onEmail != null)
                  OutlinedButton.icon(
                    onPressed: onEmail,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.titleColor,
                      side: BorderSide(color: tokens.borderColor),
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.mail_outline_rounded, size: 15),
                    label: Text(
                      leader.email.trim(),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptySpaceCard extends StatelessWidget {
  const _EmptySpaceCard({
    required this.tokens,
    required this.icon,
    required this.message,
  });

  final StoreThemeTokens tokens;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tokens.surfaceBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: tokens.mutedColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 12.5, color: tokens.mutedColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.tokens,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final StoreThemeTokens tokens;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 12.5, color: tokens.mutedColor),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: valueColor ?? tokens.titleColor,
            ),
          ),
        ),
      ],
    );
  }
}
