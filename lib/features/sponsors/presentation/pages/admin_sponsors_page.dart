import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../campaigns/data/datasources/campaigns_store.dart';
import '../../../campaigns/domain/entities/campaign.dart';
import '../../../product_search/data/datasources/cloudinary_image_uploader.dart';
import '../../../product_search/domain/entities/product_categories.dart';
import '../../../profile/data/repositories/store_repository.dart';
import '../../../profile/domain/entities/store_account_profile.dart';
import '../../data/repositories/sponsor_repository.dart';
import '../../domain/entities/sponsor.dart';
import '../widgets/side_menu_sponsors_carousel.dart';

class AdminSponsorsPage extends StatefulWidget {
  const AdminSponsorsPage({
    this.repository,
    this.storeRepository,
    super.key,
  });

  final SponsorDataSource? repository;
  final StoreManagementRepository? storeRepository;

  @override
  State<AdminSponsorsPage> createState() => _AdminSponsorsPageState();
}

class _AdminSponsorsPageState extends State<AdminSponsorsPage> {
  late final SponsorDataSource _repo;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SponsorRepository();
  }

  Stream<Map<String, StoreAccountProfile>>? _watchStoresStream() {
    if (widget.storeRepository is StoreRepository) {
      return (widget.storeRepository! as StoreRepository).watchStoreProfiles();
    }
    if (Firebase.apps.isNotEmpty) {
      return StoreRepository().watchStoreProfiles();
    }
    return null;
  }

  Future<void> _openEditor([Sponsor? existing]) async {
    final saved = await showModalBottomSheet<Sponsor>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 620),
      builder: (ctx) => _SponsorEditorSheet(
        existing: existing,
        storesStream: _watchStoresStream(),
      ),
    );

    if (saved == null) return;
    try {
      await _repo.saveSponsor(saved);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Patrocinador salvo com sucesso.'),
            backgroundColor: AppColors.darkTeal,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao salvar patrocinador: $error'),
            backgroundColor: const Color(0xFFE11D48),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  String _formatShortDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Patrocinadores do Menu',
          style: TextStyle(
            color: AppColors.darkTeal,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: const Color(0xFFE2E8F0)),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Novo patrocinador',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: StreamBuilder<List<Sponsor>>(
        stream: _repo.watchSponsors(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Erro ao carregar patrocinadores: ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final sponsors = snapshot.data ?? const [];
          if (sponsors.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6F7F0),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.workspace_premium_outlined,
                        size: 34,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Nenhum patrocinador cadastrado',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkTeal,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Cadastre marcas ou lojas parceiras para exibição no carrossel do menu lateral.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: sponsors.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final sponsor = sponsors[index];
              final periodLabel = switch ((sponsor.startDate, sponsor.endDate)) {
                (final start?, final end?) =>
                  '${_formatShortDate(start)} - ${_formatShortDate(end)}',
                (final start?, null) => 'A partir de ${_formatShortDate(start)}',
                (null, final end?) => 'Até ${_formatShortDate(end)}',
                _ => null,
              };

              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: sponsor.isActive
                        ? AppColors.primaryGreen.withValues(alpha: 0.4)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      padding: const EdgeInsets.all(6),
                      child: sponsor.logoUrl.isNotEmpty
                          ? Image.network(
                              sponsor.logoUrl,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.storefront_rounded,
                                color: AppColors.primaryGreen,
                              ),
                            )
                          : const Icon(
                              Icons.storefront_rounded,
                              color: AppColors.primaryGreen,
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sponsor.name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.darkTeal,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${sponsor.targetType.label}: ${sponsor.targetValue.isEmpty ? '-' : sponsor.targetValue}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          if (periodLabel != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              periodLabel,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: sponsor.isActive,
                      activeTrackColor: AppColors.primaryGreen,
                      onChanged: (v) =>
                          _repo.toggleSponsorActive(sponsor.id, v),
                    ),
                    IconButton(
                      tooltip: 'Editar patrocinador',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _openEditor(sponsor),
                    ),
                    IconButton(
                      tooltip: 'Excluir patrocinador',
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Color(0xFFE11D48),
                      ),
                      onPressed: () => _repo.deleteSponsor(sponsor.id),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _SponsorEditorSheet extends StatefulWidget {
  const _SponsorEditorSheet({this.existing, this.storesStream});

  final Sponsor? existing;
  final Stream<Map<String, StoreAccountProfile>>? storesStream;

  @override
  State<_SponsorEditorSheet> createState() => _SponsorEditorSheetState();
}

class _SponsorEditorSheetState extends State<_SponsorEditorSheet> {
  static const _badgePresets = [
    'PATROCINADOR',
    'PATROCINADO',
    'DESTAQUE',
    'OFERTA',
    'PARCEIRO',
  ];

  static const _actionPresets = [
    'Acessar',
    'Ver loja',
    'Explorar',
    'Aproveitar',
  ];

  static const _categorySuggestions = [
    ...featuredProductCategories,
    'Moda',
    'Beleza & Cuidados',
    'Lazer',
    'Presentes',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _offerCtrl;
  late final TextEditingController _badgeCtrl;
  late final TextEditingController _actionCtrl;
  late final TextEditingController _targetValueCtrl;
  late final TextEditingController _logoUrlCtrl;
  late final TextEditingController _bannerUrlCtrl;

  late SponsorTargetType _targetType;
  late String _storeOwnerUid;
  late int _displayOrder;
  late bool _isActive;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _uploadingLogo = false;
  bool _uploadingBanner = false;

  late final Listenable _previewListenable;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _titleCtrl = TextEditingController(text: existing?.title ?? '');
    _offerCtrl = TextEditingController(text: existing?.offerText ?? '');
    _badgeCtrl = TextEditingController(
      text: existing?.badge ?? 'PATROCINADOR',
    );
    _actionCtrl = TextEditingController(text: existing?.actionLabel ?? 'Acessar');
    _targetValueCtrl = TextEditingController(text: existing?.targetValue ?? '');
    _logoUrlCtrl = TextEditingController(text: existing?.logoUrl ?? '');
    _bannerUrlCtrl = TextEditingController(text: existing?.bannerUrl ?? '');

    _targetType = existing?.targetType ?? SponsorTargetType.store;
    _storeOwnerUid = existing?.storeOwnerUid ?? '';
    _displayOrder = existing?.displayOrder ?? 0;
    _isActive = existing?.isActive ?? true;
    _startDate = existing?.startDate;
    _endDate = existing?.endDate;

    _previewListenable = Listenable.merge([
      _nameCtrl,
      _titleCtrl,
      _offerCtrl,
      _badgeCtrl,
      _actionCtrl,
      _targetValueCtrl,
      _logoUrlCtrl,
      _bannerUrlCtrl,
    ]);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _titleCtrl.dispose();
    _offerCtrl.dispose();
    _badgeCtrl.dispose();
    _actionCtrl.dispose();
    _targetValueCtrl.dispose();
    _logoUrlCtrl.dispose();
    _bannerUrlCtrl.dispose();
    super.dispose();
  }

  Sponsor _buildSponsorModel() {
    final trimmedName = _nameCtrl.text.trim();
    final trimmedTarget = _targetValueCtrl.text.trim();
    return Sponsor(
      id: widget.existing?.id ?? '',
      name: trimmedName.isEmpty ? 'Nome do patrocinador' : trimmedName,
      title: _titleCtrl.text.trim(),
      offerText: _offerCtrl.text.trim(),
      badge: _badgeCtrl.text.trim(),
      actionLabel: _actionCtrl.text.trim().isEmpty
          ? 'Acessar'
          : _actionCtrl.text.trim(),
      logoUrl: _logoUrlCtrl.text.trim(),
      bannerUrl: _bannerUrlCtrl.text.trim(),
      targetType: _targetType,
      targetValue: trimmedTarget,
      storeOwnerUid: _targetType == SponsorTargetType.store
          ? (_storeOwnerUid.isNotEmpty ? _storeOwnerUid : trimmedTarget)
          : '',
      displayOrder: _displayOrder,
      isActive: _isActive,
      startDate: _startDate,
      endDate: _endDate,
    );
  }

  Future<void> _uploadImage({
    required TextEditingController controller,
    required String folder,
    required ValueChanged<bool> setLoading,
  }) async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 80,
    );
    if (picked == null) return;
    setState(() => setLoading(true));
    try {
      final bytes = await picked.readAsBytes();
      final res = await CloudinaryImageUploader.upload(
        bytes: bytes,
        fileName: picked.name,
        folder: folder,
        tags: const ['sponsor'],
      );
      controller.text = res.secureUrl;
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro no upload da imagem: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => setLoading(false));
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial =
        (isStart ? _startDate : _endDate) ??
        (isStart ? DateTime.now() : (_startDate ?? DateTime.now()));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2032),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(picked)) {
          _endDate = picked;
        }
      } else {
        _endDate = picked;
      }
    });
  }

  void _applyStorePreset(String uid, StoreAccountProfile profile) {
    setState(() {
      _storeOwnerUid = uid;
      _targetValueCtrl.text = profile.name;
      if (_nameCtrl.text.trim().isEmpty || widget.existing == null) {
        _nameCtrl.text = profile.name;
      }
      if (_titleCtrl.text.trim().isEmpty || widget.existing == null) {
        _titleCtrl.text = profile.name;
      }
      if (_offerCtrl.text.trim().isEmpty &&
          profile.description.trim().isNotEmpty) {
        _offerCtrl.text = profile.description.trim();
      }
      if (profile.logoUrl.trim().isNotEmpty) {
        _logoUrlCtrl.text = profile.logoUrl.trim();
      }
      if (profile.coverPhotoUrl.trim().isNotEmpty) {
        _bannerUrlCtrl.text = profile.coverPhotoUrl.trim();
      }
    });
  }

  void _applyCampaignPreset(Campaign campaign) {
    setState(() {
      _targetValueCtrl.text = campaign.id;
      if (_nameCtrl.text.trim().isEmpty) {
        _nameCtrl.text = campaign.title;
      }
      if (_titleCtrl.text.trim().isEmpty) {
        _titleCtrl.text = campaign.headline.isNotEmpty
            ? campaign.headline
            : campaign.title;
      }
      if (_offerCtrl.text.trim().isEmpty &&
          campaign.subtitle.trim().isNotEmpty) {
        _offerCtrl.text = campaign.subtitle.trim();
      }
      if (_bannerUrlCtrl.text.trim().isEmpty &&
          campaign.bannerImageUrl.trim().isNotEmpty) {
        _bannerUrlCtrl.text = campaign.bannerImageUrl.trim();
      }
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, _buildSponsorModel());
  }

  InputDecoration _fieldDecoration({
    required String label,
    String? hint,
    Widget? prefixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primaryGreen, width: 1.6),
      ),
    );
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Sem restrição';
    return '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  IconData _iconForTarget(SponsorTargetType type) => switch (type) {
    SponsorTargetType.store => Icons.storefront_rounded,
    SponsorTargetType.category => Icons.grid_view_rounded,
    SponsorTargetType.campaign => Icons.auto_awesome_rounded,
    SponsorTargetType.url => Icons.open_in_new_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final isNarrow = MediaQuery.sizeOf(context).width < 430;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFFF8FAFC),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Cabeçalho fixo do modal
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 14, 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6F7F0),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.workspace_premium_rounded,
                          color: AppColors.primaryGreen,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.existing == null
                                  ? 'Novo Patrocinador'
                                  : 'Editar ${widget.existing!.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.darkTeal,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Configure destino, mídia e visualização em tempo real',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Fechar',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.darkTeal,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Corpo com cards espaçados
            Flexible(
              child: Form(
                key: _formKey,
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                  children: [
                    // Pré-visualização ao vivo
                    _SectionCard(
                      title: 'PRÉVIA NO MENU LATERAL',
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _isActive
                              ? const Color(0xFFE6F7F0)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _isActive ? 'Ativo no menu' : 'Oculto',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: _isActive
                                ? AppColors.primaryGreen
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ),
                      child: ListenableBuilder(
                        listenable: _previewListenable,
                        builder: (context, _) => SizedBox(
                          height: 112,
                          child: SponsorBannerCard(sponsor: _buildSponsorModel()),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 1. Destino e preenchimento ágil
                    _SectionCard(
                      title: '1. DESTINO AO CLICAR (PREENCHIMENTO RÁPIDO)',
                      subtitle:
                          'Escolha para onde o usuário será levado ao tocar no card.',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: SponsorTargetType.values.map((type) {
                              final selected = _targetType == type;
                              return ChoiceChip(
                                showCheckmark: false,
                                avatar: Icon(
                                  _iconForTarget(type),
                                  size: 16,
                                  color: selected
                                      ? Colors.white
                                      : AppColors.darkTeal,
                                ),
                                label: Text(type.label),
                                selected: selected,
                                selectedColor: AppColors.primaryGreen,
                                backgroundColor: const Color(0xFFF8FAFC),
                                side: BorderSide(
                                  color: selected
                                      ? AppColors.primaryGreen
                                      : const Color(0xFFE2E8F0),
                                ),
                                labelStyle: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? Colors.white
                                      : AppColors.darkTeal,
                                ),
                                onSelected: (_) => setState(() {
                                  _targetType = type;
                                }),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          if (_targetType == SponsorTargetType.store)
                            _buildStoreTargetPicker()
                          else if (_targetType == SponsorTargetType.category)
                            _buildCategoryTargetPicker()
                          else if (_targetType == SponsorTargetType.campaign)
                            _buildCampaignTargetPicker()
                          else
                            TextFormField(
                              controller: _targetValueCtrl,
                              keyboardType: TextInputType.url,
                              decoration: _fieldDecoration(
                                label: 'Link externo de destino',
                                hint: 'https://sualoja.com.br',
                                prefixIcon: const Icon(Icons.link_rounded),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 2. Identidade e chamada
                    _SectionCard(
                      title: '2. IDENTIDADE E CHAMADA',
                      subtitle:
                          'Defina o nome exibido, texto promocional e etiqueta visual.',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextFormField(
                            controller: _nameCtrl,
                            decoration: _fieldDecoration(
                              label: 'Nome da marca ou loja *',
                              hint: 'Ex: Ótica Visão, Supermercado Bom Preço',
                              prefixIcon: const Icon(Icons.business_outlined),
                            ),
                            validator: (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'Informe o nome do patrocinador'
                                    : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _titleCtrl,
                            decoration: _fieldDecoration(
                              label: 'Título em destaque (opcional)',
                              hint: 'Se vazio, exibe o nome da marca',
                              prefixIcon: const Icon(Icons.title_rounded),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _offerCtrl,
                            maxLines: 2,
                            decoration: _fieldDecoration(
                              label: 'Texto / chamada promocional',
                              hint: 'Ex: Até 30% OFF em toda a linha verão',
                              prefixIcon: const Icon(Icons.local_offer_outlined),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Etiqueta rápida',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _badgePresets.map((preset) {
                              final selected =
                                  _badgeCtrl.text.trim().toUpperCase() == preset;
                              return ChoiceChip(
                                showCheckmark: false,
                                label: Text(preset),
                                selected: selected,
                                selectedColor: const Color(0xFFE6F7F0),
                                backgroundColor: const Color(0xFFF8FAFC),
                                side: BorderSide(
                                  color: selected
                                      ? AppColors.primaryGreen
                                      : const Color(0xFFE2E8F0),
                                ),
                                labelStyle: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: selected
                                      ? AppColors.primaryGreen
                                      : const Color(0xFF475569),
                                ),
                                onSelected: (_) => setState(() {
                                  _badgeCtrl.text = preset;
                                }),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _badgeCtrl,
                                  decoration: _fieldDecoration(
                                    label: 'Etiqueta personalizada',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _actionCtrl,
                                  decoration: _fieldDecoration(
                                    label: 'Rótulo da ação',
                                    hint: 'Ex: Acessar',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: _actionPresets.map((label) {
                              return ActionChip(
                                label: Text(
                                  label,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                backgroundColor: const Color(0xFFF8FAFC),
                                side: const BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                                onPressed: () => setState(() {
                                  _actionCtrl.text = label;
                                }),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 3. Mídia visual (Logo e Banner)
                    _SectionCard(
                      title: '3. IDENTIDADE VISUAL (CLOUDINARY)',
                      subtitle:
                          'Envie a logo da marca e, se desejar, uma imagem de fundo para o card.',
                      child: isNarrow
                          ? Column(
                              children: [
                                _MediaUploadTile(
                                  label: 'Logo / Ícone',
                                  hint: 'Formato quadrado ou PNG transparente',
                                  imageUrl: _logoUrlCtrl.text.trim(),
                                  isBanner: false,
                                  uploading: _uploadingLogo,
                                  onUpload: () => _uploadImage(
                                    controller: _logoUrlCtrl,
                                    folder: 'etem/sponsors/logo',
                                    setLoading: (v) => _uploadingLogo = v,
                                  ),
                                  onClear: _logoUrlCtrl.text.trim().isEmpty
                                      ? null
                                      : () => setState(
                                          () => _logoUrlCtrl.clear(),
                                        ),
                                ),
                                const SizedBox(height: 12),
                                _MediaUploadTile(
                                  label: 'Banner de fundo (opcional)',
                                  hint: 'Cria destaque visual com sobreposição',
                                  imageUrl: _bannerUrlCtrl.text.trim(),
                                  isBanner: true,
                                  uploading: _uploadingBanner,
                                  onUpload: () => _uploadImage(
                                    controller: _bannerUrlCtrl,
                                    folder: 'etem/sponsors/banner',
                                    setLoading: (v) => _uploadingBanner = v,
                                  ),
                                  onClear: _bannerUrlCtrl.text.trim().isEmpty
                                      ? null
                                      : () => setState(
                                          () => _bannerUrlCtrl.clear(),
                                        ),
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                Expanded(
                                  child: _MediaUploadTile(
                                    label: 'Logo / Ícone',
                                    hint: 'Formato quadrado ou PNG',
                                    imageUrl: _logoUrlCtrl.text.trim(),
                                    isBanner: false,
                                    uploading: _uploadingLogo,
                                    onUpload: () => _uploadImage(
                                      controller: _logoUrlCtrl,
                                      folder: 'etem/sponsors/logo',
                                      setLoading: (v) => _uploadingLogo = v,
                                    ),
                                    onClear: _logoUrlCtrl.text.trim().isEmpty
                                        ? null
                                        : () => setState(
                                            () => _logoUrlCtrl.clear(),
                                          ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _MediaUploadTile(
                                    label: 'Banner (opcional)',
                                    hint: 'Fundo horizontal do card',
                                    imageUrl: _bannerUrlCtrl.text.trim(),
                                    isBanner: true,
                                    uploading: _uploadingBanner,
                                    onUpload: () => _uploadImage(
                                      controller: _bannerUrlCtrl,
                                      folder: 'etem/sponsors/banner',
                                      setLoading: (v) => _uploadingBanner = v,
                                    ),
                                    onClear: _bannerUrlCtrl.text.trim().isEmpty
                                        ? null
                                        : () => setState(
                                            () => _bannerUrlCtrl.clear(),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 16),

                    // 4. Exibição e Período
                    _SectionCard(
                      title: '4. EXIBIÇÃO E AGENDAMENTO',
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Posição no carrossel',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.darkTeal,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Menor número aparece primeiro',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: _displayOrder > 0
                                          ? () => setState(() => _displayOrder--)
                                          : null,
                                      icon: const Icon(Icons.remove_rounded),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      child: Text(
                                        '$_displayOrder',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                          color: AppColors.darkTeal,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () =>
                                          setState(() => _displayOrder++),
                                      icon: const Icon(Icons.add_rounded),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _DatePickerBox(
                                  label: 'Início (opcional)',
                                  value: _formatDate(_startDate),
                                  hasDate: _startDate != null,
                                  onTap: () => _pickDate(isStart: true),
                                  onClear: _startDate == null
                                      ? null
                                      : () => setState(() => _startDate = null),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _DatePickerBox(
                                  label: 'Término (opcional)',
                                  value: _formatDate(_endDate),
                                  hasDate: _endDate != null,
                                  onTap: () => _pickDate(isStart: false),
                                  onClear: _endDate == null
                                      ? null
                                      : () => setState(() => _endDate = null),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Exibir patrocinador no menu lateral',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: AppColors.darkTeal,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Quando desligado, fica salvo apenas em rascunho.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Switch.adaptive(
                                value: _isActive,
                                activeTrackColor: AppColors.primaryGreen,
                                onChanged: (v) => setState(() => _isActive = v),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Rodapé fixo de ações
            Container(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + bottomSafe),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.check_rounded),
                      label: const Text(
                        'Salvar patrocinador',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStoreTargetPicker() {
    final stream = widget.storesStream;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (stream != null)
          StreamBuilder<Map<String, StoreAccountProfile>>(
            stream: stream,
            builder: (context, snap) {
              final entries =
                  (snap.data ?? const <String, StoreAccountProfile>{}).entries
                      .where((e) => e.value.name.trim().isNotEmpty)
                      .toList()
                    ..sort(
                      (a, b) => a.value.name.compareTo(b.value.name),
                    );
              if (entries.isEmpty) {
                return const SizedBox.shrink();
              }
              final selectedUid =
                  entries.any((e) => e.key == _storeOwnerUid)
                  ? _storeOwnerUid
                  : null;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: selectedUid,
                  decoration: _fieldDecoration(
                    label: 'Selecionar loja cadastrada (preenchimento automático)',
                    prefixIcon: const Icon(Icons.storefront_rounded),
                  ),
                  items: entries
                      .map(
                        (entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(
                            entry.value.city.trim().isNotEmpty
                                ? '${entry.value.name} · ${entry.value.city}'
                                : entry.value.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (uid) {
                    if (uid == null) return;
                    final match = entries.firstWhere((e) => e.key == uid);
                    _applyStorePreset(uid, match.value);
                  },
                ),
              );
            },
          ),
        TextFormField(
          controller: _targetValueCtrl,
          onChanged: (val) {
            if (_storeOwnerUid.isEmpty) {
              _storeOwnerUid = val.trim();
            }
          },
          decoration: _fieldDecoration(
            label: 'Nome ou UID da loja vinculada',
            hint: 'Preenchido automaticamente ao selecionar acima',
            prefixIcon: const Icon(Icons.badge_outlined),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryTargetPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _categorySuggestions.map((category) {
            final selected = _targetValueCtrl.text.trim() == category;
            return ChoiceChip(
              showCheckmark: false,
              label: Text(category),
              selected: selected,
              selectedColor: const Color(0xFFE6F7F0),
              backgroundColor: const Color(0xFFF8FAFC),
              side: BorderSide(
                color: selected
                    ? AppColors.primaryGreen
                    : const Color(0xFFE2E8F0),
              ),
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.primaryGreen : AppColors.darkTeal,
              ),
              onSelected: (_) => setState(() {
                _targetValueCtrl.text = category;
                if (_nameCtrl.text.trim().isEmpty) {
                  _nameCtrl.text = category;
                }
              }),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _targetValueCtrl,
          decoration: _fieldDecoration(
            label: 'Categoria de busca ao clicar',
            hint: 'Ex: Eletrônicos, Mercado, Farmácia',
            prefixIcon: const Icon(Icons.category_outlined),
          ),
        ),
      ],
    );
  }

  Widget _buildCampaignTargetPicker() {
    final seasons = CampaignsStore.campaignsNotifier.value;
    final matchingSeason = seasons.cast<Campaign?>().firstWhere(
      (c) => c != null && c.id == _targetValueCtrl.text.trim(),
      orElse: () => null,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (seasons.isNotEmpty) ...[
          DropdownButtonFormField<Campaign>(
            isExpanded: true,
            initialValue: matchingSeason,
            decoration: _fieldDecoration(
              label: 'Escolher temporada / campanha',
              prefixIcon: const Icon(Icons.auto_awesome_outlined),
            ),
            items: seasons
                .map(
                  (c) => DropdownMenuItem(
                    value: c,
                    child: Text(
                      '${c.iconEmoji} ${c.title}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (campaign) {
              if (campaign != null) {
                _applyCampaignPreset(campaign);
              }
            },
          ),
          const SizedBox(height: 12),
        ],
        TextFormField(
          controller: _targetValueCtrl,
          decoration: _fieldDecoration(
            label: 'ID ou nome da temporada',
            hint: 'Ex: campaign-verao',
            prefixIcon: const Icon(Icons.event_note_outlined),
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
            ],
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _MediaUploadTile extends StatelessWidget {
  const _MediaUploadTile({
    required this.label,
    required this.hint,
    required this.imageUrl,
    required this.isBanner,
    required this.uploading,
    required this.onUpload,
    this.onClear,
  });

  final String label;
  final String hint;
  final String imageUrl;
  final bool isBanner;
  final bool uploading;
  final VoidCallback onUpload;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasImage
              ? AppColors.primaryGreen.withValues(alpha: 0.5)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: isBanner ? 68 : 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                clipBehavior: Clip.antiAlias,
                child: hasImage
                    ? Image.network(
                        imageUrl,
                        fit: isBanner ? BoxFit.cover : BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.broken_image_outlined,
                          color: Color(0xFF94A3B8),
                        ),
                      )
                    : Icon(
                        isBanner
                            ? Icons.panorama_outlined
                            : Icons.image_outlined,
                        color: AppColors.primaryGreen,
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkTeal,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hint,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: uploading ? null : onUpload,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFE6F7F0),
                    foregroundColor: AppColors.darkTeal,
                    minimumSize: const Size.fromHeight(38),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: uploading
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          hasImage
                              ? Icons.swap_horiz_rounded
                              : Icons.cloud_upload_outlined,
                          size: 17,
                        ),
                  label: Text(
                    uploading
                        ? 'Enviando...'
                        : (hasImage ? 'Trocar imagem' : 'Enviar imagem'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (onClear != null) ...[
                const SizedBox(width: 6),
                IconButton(
                  tooltip: 'Remover imagem',
                  onPressed: onClear,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: Color(0xFFE11D48),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _DatePickerBox extends StatelessWidget {
  const _DatePickerBox({
    required this.label,
    required this.value,
    required this.hasDate,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final String value;
  final bool hasDate;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasDate
                ? AppColors.primaryGreen.withValues(alpha: 0.5)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: hasDate ? AppColors.primaryGreen : const Color(0xFF64748B),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: hasDate ? AppColors.darkTeal : const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
            if (onClear != null)
              InkWell(
                onTap: onClear,
                child: const Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: Color(0xFF64748B),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
