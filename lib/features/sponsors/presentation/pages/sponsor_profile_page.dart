import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/adaptive_logo_box.dart';
import '../../../product_search/presentation/widgets/store_profile_sections.dart';
import '../../data/repositories/sponsor_repository.dart';
import '../../domain/entities/sponsor.dart';

/// Área institucional **Patrocinadores do eTem** exibindo o perfil completo
/// de marcas, empresas, instituições e profissionais parceiros.
class SponsorProfilePage extends StatefulWidget {
  const SponsorProfilePage({
    this.sponsors = const [],
    this.initialSponsor,
    this.onTapSponsor,
    this.onOpenStoreProducts,
    this.repository,
    this.urlLauncher,
    super.key,
  });

  final List<Sponsor> sponsors;
  final Sponsor? initialSponsor;
  final ValueChanged<Sponsor>? onTapSponsor;
  final ValueChanged<Sponsor>? onOpenStoreProducts;
  final SponsorDataSource? repository;
  final Future<bool> Function(Uri uri)? urlLauncher;

  @override
  State<SponsorProfilePage> createState() => _SponsorProfilePageState();
}

class _SponsorProfilePageState extends State<SponsorProfilePage> {
  String? _selectedId;
  String _selectedSegment = 'Todos';

  @override
  void initState() {
    super.initState();
    _selectedId = widget.initialSponsor?.id;
  }

  Future<void> _launchChannel(Uri? uri, String label) async {
    if (uri == null) return;
    final launcher = widget.urlLauncher;
    var launched = false;
    if (launcher != null) {
      launched = await launcher(uri);
    } else {
      try {
        launched =
            await launchUrl(uri, mode: LaunchMode.externalApplication) ||
            await launchUrl(uri, mode: LaunchMode.platformDefault);
      } catch (_) {
        launched = false;
      }
    }

    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Não foi possível abrir $label neste dispositivo.'),
          backgroundColor: AppColors.darkTeal,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openGalleryPreview(BuildContext context, String imageUrl) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            InteractiveViewer(
              child: Center(
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Padding(
                    padding: EdgeInsets.all(32),
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white54,
                      size: 48,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}/'
      '${dt.month.toString().padLeft(2, '0')}/${dt.year}';

  @override
  Widget build(BuildContext context) {
    final tokens = StoreThemeTokens.of(context);
    if (widget.sponsors.isNotEmpty) {
      return _buildScaffold(context, tokens, widget.sponsors);
    }

    final repo = widget.repository ?? SponsorRepository();
    return StreamBuilder<List<Sponsor>>(
      stream: repo.watchSponsors(activeOnly: true),
      builder: (context, snapshot) {
        final list = snapshot.data ?? const <Sponsor>[];
        return _buildScaffold(context, tokens, list);
      },
    );
  }

  Widget _buildScaffold(
    BuildContext context,
    StoreThemeTokens tokens,
    List<Sponsor> sponsors,
  ) {
    final active = sponsors.isEmpty
        ? widget.initialSponsor
        : sponsors.firstWhere(
            (s) => s.id == _selectedId,
            orElse: () => sponsors.first,
          );

    final segments = <String>{
      'Todos',
      ...sponsors.map((s) => s.segment.trim()).where((s) => s.isNotEmpty),
    }.toList();

    if (!segments.contains(_selectedSegment)) {
      _selectedSegment = 'Todos';
    }

    final filteredDirectory = sponsors.where((s) {
      if (_selectedSegment == 'Todos') return true;
      return s.segment.trim() == _selectedSegment;
    }).toList();

    return Scaffold(
      backgroundColor: tokens.scaffoldBg,
      appBar: AppBar(
        backgroundColor: tokens.surfaceBg,
        foregroundColor: tokens.titleColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Patrocinadores do eTem',
          style: TextStyle(
            color: tokens.titleColor,
            fontWeight: FontWeight.w800,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: tokens.dividerColor),
        ),
      ),
      body: active == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: tokens.softGreenBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        Icons.workspace_premium_outlined,
                        size: 32,
                        color: tokens.brandGreenText,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Nenhum patrocinador ativo no momento',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: tokens.titleColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Marcas, empresas e profissionais apoiadores do eTem aparecem aqui.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: tokens.mutedColor),
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSponsorProfileCard(context, tokens, active),
                  if (sponsors.length > 1) ...[
                    const SizedBox(height: 22),
                    Text(
                      'Conheça outros parceiros (${sponsors.length})',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: tokens.titleColor,
                      ),
                    ),
                    if (segments.length > 1) ...[
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: segments.map((seg) {
                            final selected = seg == _selectedSegment;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                showCheckmark: false,
                                label: Text(seg),
                                selected: selected,
                                selectedColor: AppColors.primaryGreen,
                                backgroundColor: tokens.surfaceBg,
                                side: BorderSide(
                                  color: selected
                                      ? AppColors.primaryGreen
                                      : tokens.borderColor,
                                ),
                                labelStyle: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? Colors.white
                                      : tokens.titleColor,
                                ),
                                onSelected: (_) =>
                                    setState(() => _selectedSegment = seg),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    for (final item in filteredDirectory) ...[
                      _SponsorDirectoryTile(
                        tokens: tokens,
                        sponsor: item,
                        selected: item.id == active.id,
                        onTap: () => setState(() => _selectedId = item.id),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildSponsorProfileCard(
    BuildContext context,
    StoreThemeTokens tokens,
    Sponsor sponsor,
  ) {
    final hasBanner = sponsor.bannerUrl.trim().isNotEmpty;
    const badgeLabel = 'PATROCINADOR';
    final igUri = sponsor.instagramUri;
    final waUri = sponsor.whatsappUri;
    final webUri = sponsor.websiteUri;
    final hasContacts = igUri != null || waUri != null || webUri != null;
    final storeCallback = widget.onOpenStoreProducts ?? widget.onTapSponsor;
    final gallery = sponsor.galleryUrls;
    final desc = sponsor.effectiveDescription;
    final activityType = sponsor.effectiveActivityType;
    final hasLocation = sponsor.location.trim().isNotEmpty;
    final hasHours = sponsor.serviceHours.trim().isNotEmpty;
    final periodLabel = switch ((sponsor.startDate, sponsor.endDate)) {
      (final s?, final e?) => 'Parceria ativa de ${_formatDate(s)} a ${_formatDate(e)}',
      (final s?, null) => 'Parceria ativa desde ${_formatDate(s)}',
      (null, final e?) => 'Campanha até ${_formatDate(e)}',
      _ => null,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Cartão principal de apresentação institucional
        Container(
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
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Capa institucional
              Container(
                height: 136,
                width: double.infinity,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF063734), Color(0xFF0E6C54)],
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (hasBanner)
                      Image.network(
                        sponsor.bannerUrl.trim(),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.08),
                            Colors.black.withValues(alpha: 0.42),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Text(
                          badgeLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Foto / Logo + Nome em destaque + Segmento de atuação
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AdaptiveLogoBox(
                    imageUrl: sponsor.logoUrl,
                    size: 62,
                    borderRadius: 14,
                    borderColor: tokens.borderColor,
                    fallbackIcon: Icons.workspace_premium_outlined,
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
                          sponsor.displayName,
                          style: TextStyle(
                            fontSize: 19.5,
                            fontWeight: FontWeight.w900,
                            color: tokens.titleColor,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.softGreenBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _iconForSegment(sponsor.segment),
                                size: 13,
                                color: tokens.brandGreenText,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  sponsor.segment.trim().isNotEmpty
                                      ? sponsor.segment.trim()
                                      : 'Patrocinador Parceiro',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: tokens.brandGreenText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Tipo de atividade e atuação principal
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: tokens.softGreenBg.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: tokens.brandGreen.withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _iconForSegment(sponsor.segment),
                      size: 18,
                      color: tokens.brandGreenText,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tipo de atividade',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: tokens.brandGreenText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            activityType.isNotEmpty
                                ? activityType
                                : 'Parceiro local apoiador da plataforma eTem',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: tokens.titleColor,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              if (hasContacts) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (igUri != null)
                      FilledButton.tonalIcon(
                        onPressed: () =>
                            _launchChannel(igUri, 'Instagram'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFCE7F3),
                          foregroundColor: const Color(0xFFBE185D),
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.camera_alt_outlined, size: 17),
                        label: Text(
                          sponsor.normalizedInstagramHandle,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    if (waUri != null)
                      FilledButton.icon(
                        onPressed: () => _launchChannel(waUri, 'WhatsApp'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryGreen,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.chat_rounded, size: 17),
                        label: const Text(
                          'WhatsApp',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    if (webUri != null)
                      OutlinedButton.icon(
                        onPressed: () => _launchChannel(webUri, 'Site'),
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
                          'Visitar site',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ],

              if (desc.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: tokens.surfaceMuted,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: tokens.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sobre o patrocinador',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: tokens.brandGreenText,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        desc,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.5,
                          color: tokens.bodyColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Áreas de atuação / itens cadastrados (quando houver)
              if (sponsor.offerings.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: tokens.surfaceMuted,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: tokens.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            sponsor.offeringsMode == 'products'
                                ? Icons.shopping_bag_outlined
                                : Icons.work_outline_rounded,
                            size: 15,
                            color: tokens.brandGreenText,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              sponsor.offeringsSectionTitle,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: tokens.brandGreenText,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (sponsor.offerings.isNotEmpty)
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: sponsor.offerings.map((item) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.surfaceBg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: tokens.borderColor),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 13.5,
                                    color: tokens.brandGreenText,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      item,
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
                        )
                      else
                        Text(
                          'Consulte pelos canais de contato os produtos, áreas de atuação e serviços disponíveis.',
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: tokens.mutedColor,
                          ),
                        ),
                    ],
                  ),
                ),
              ],

              // Localização e horário de atendimento
              if (hasLocation || hasHours) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tokens.surfaceMuted,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: tokens.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (hasLocation)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 16,
                              color: tokens.brandGreenText,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                sponsor.location.trim(),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.bodyColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      if (hasLocation && hasHours) const SizedBox(height: 6),
                      if (hasHours)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.schedule_outlined,
                              size: 16,
                              color: tokens.brandGreenText,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                sponsor.serviceHours.trim(),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.bodyColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],

              if (periodLabel != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      size: 15,
                      color: tokens.brandGreenText,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        periodLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: tokens.mutedColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              // Se também for lojista do eTem, exibe botão adicional Conhecer produtos
              if (sponsor.hasLinkedStore && storeCallback != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tokens.softGreenBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: tokens.brandGreen.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Este patrocinador também possui loja no eTem',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: tokens.titleColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          storeCallback(sponsor);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryGreen,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.storefront_rounded, size: 19),
                        label: const Text(
                          'Conhecer produtos',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        // Galeria de fotos e campanhas
        if (gallery.isNotEmpty) ...[
          const SizedBox(height: 16),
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
                    Icon(
                      Icons.photo_library_outlined,
                      size: 18,
                      color: tokens.brandGreenText,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Galeria de fotos e campanhas',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: tokens.titleColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: gallery.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.25,
                  ),
                  itemBuilder: (context, index) {
                    final url = gallery[index];
                    return InkWell(
                      onTap: () => _openGalleryPreview(context, url),
                      borderRadius: BorderRadius.circular(14),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(
                              url,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: tokens.surfaceMuted,
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  color: tokens.mutedColor,
                                ),
                              ),
                            ),
                            Positioned(
                              right: 6,
                              bottom: 6,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.zoom_in_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  IconData _iconForSegment(String segment) {
    final normalized = segment.trim().toLowerCase();
    if (normalized.contains('advoc') || normalized.contains('juríd')) {
      return Icons.gavel_rounded;
    }
    if (normalized.contains('veterin') || normalized.contains('pet')) {
      return Icons.pets_rounded;
    }
    if (normalized.contains('agência') ||
        normalized.contains('agencia') ||
        normalized.contains('marketing')) {
      return Icons.campaign_outlined;
    }
    if (normalized.contains('academia') || normalized.contains('fit')) {
      return Icons.fitness_center_rounded;
    }
    if (normalized.contains('clínica') ||
        normalized.contains('clinica') ||
        normalized.contains('saúde')) {
      return Icons.medical_services_outlined;
    }
    if (normalized.contains('restaurante') ||
        normalized.contains('bistrô') ||
        normalized.contains('gastron')) {
      return Icons.restaurant_rounded;
    }
    if (normalized.contains('salão') ||
        normalized.contains('salao') ||
        normalized.contains('beleza')) {
      return Icons.content_cut_rounded;
    }
    if (normalized.contains('tecnologia') || normalized.contains('sistema')) {
      return Icons.devices_rounded;
    }
    if (normalized.contains('comércio') ||
        normalized.contains('comercio') ||
        normalized.contains('loja')) {
      return Icons.storefront_rounded;
    }
    return Icons.work_outline_rounded;
  }
}

class _SponsorDirectoryTile extends StatelessWidget {
  const _SponsorDirectoryTile({
    required this.tokens,
    required this.sponsor,
    required this.selected,
    required this.onTap,
  });

  final StoreThemeTokens tokens;
  final Sponsor sponsor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: tokens.surfaceBg,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected ? AppColors.primaryGreen : tokens.borderColor,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              AdaptiveLogoBox(
                imageUrl: sponsor.logoUrl,
                size: 48,
                borderRadius: 12,
                borderColor: tokens.borderColor,
                fallbackIcon: Icons.workspace_premium_outlined,
                fallbackIconColor: tokens.brandGreenText,
                fallbackBackgroundColor: tokens.surfaceMuted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sponsor.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: tokens.titleColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _directorySubtitle(sponsor),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: tokens.mutedColor),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: selected ? tokens.brandGreenText : tokens.mutedColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _directorySubtitle(Sponsor sponsor) {
    final seg = sponsor.segment.trim();
    final parts = <String>[
      if (seg.isNotEmpty) seg,
      if (sponsor.offerings.isNotEmpty)
        sponsor.offerings.take(2).join(' · ')
      else if (sponsor.effectiveActivityType.isNotEmpty &&
          sponsor.effectiveActivityType.toLowerCase() != seg.toLowerCase())
        sponsor.effectiveActivityType
      else if (sponsor.bannerSubtitle.isNotEmpty &&
          sponsor.bannerSubtitle.toLowerCase() != seg.toLowerCase())
        sponsor.bannerSubtitle,
    ];
    if (parts.isEmpty) return 'Patrocinador parceiro';
    return parts.join(' · ');
  }
}
