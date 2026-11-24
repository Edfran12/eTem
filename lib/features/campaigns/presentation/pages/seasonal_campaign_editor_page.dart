import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/campaigns_store.dart';
import '../../domain/entities/campaign.dart';
import '../widgets/campaign_hero_banner.dart';
import '../widgets/campaign_visual_style.dart';
import '../widgets/seasonal_campaigns_section.dart';

class SeasonalCampaignEditorPage extends StatefulWidget {
  const SeasonalCampaignEditorPage({super.key, this.initialCampaign});

  final Campaign? initialCampaign;

  @override
  State<SeasonalCampaignEditorPage> createState() =>
      _SeasonalCampaignEditorPageState();
}

class _SeasonalCampaignEditorPageState
    extends State<SeasonalCampaignEditorPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _subtitleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _tagController;
  late final TextEditingController _headlineController;
  late final TextEditingController _actionLabelController;
  late final TextEditingController _newCategoryController;
  late final TextEditingController _rulesController;

  late String _selectedEmoji;
  late Color _selectedColor;
  late bool _useBannerImage;
  late bool _isActive;
  late SeasonLifecycleStatus _lifecycleStatus;
  late List<String> _selectedCategories;
  late CampaignImageLayout _bannerImageLayout;
  late CampaignImageLayout _cardImageLayout;
  late CampaignVisualShape _selectedShape;
  DateTime? _registrationStartDate;
  DateTime? _registrationEndDate;
  DateTime? _startDate;
  DateTime? _endDate;

  // Bytes das imagens selecionadas pelo device picker
  Uint8List? _bannerImageBytes;
  Uint8List? _cardImageBytes;

  // Base64 das imagens selecionadas (cache para prévia/salvar, evitando
  // reencodar a cada rebuild da prévia).
  String? _bannerImageData;
  String? _cardImageData;

  // URL de rede da imagem já publicada (Cloudinary), usada como prévia
  // quando não há bytes locais selecionados.
  String? _bannerImageUrl;
  String? _cardImageUrl;

  bool _saving = false;

  // Limite: ~700 KB por imagem (compatível com PromoBannerSettings)
  static const int _maxImageBytes = 700 * 1024;

  static const List<String> _availableEmojis = [
    '☀️',
    '❄️',
    '🎁',
    '🎒',
    '🌸',
    '⚡',
    '🛍️',
    '❤️',
    '🌴',
    '🍂',
    '🏖',
    '🎨',
  ];

  static const List<Color> _availableColors = [
    Color(0xFF00A86B), // Verde eTem
    Color(0xFFF59E0B), // Âmbar / Verão
    Color(0xFF0284C7), // Azul / Inverno
    Color(0xFFE11D48), // Vermelho / Natal
    Color(0xFF8B5CF6), // Roxo
    Color(0xFFEC4899), // Rosa
    Color(0xFF0D9488), // Petróleo
    Color(0xFFF97316), // Laranja
    Color(0xFF111111), // Preto
  ];

  static const List<String> _suggestedCategories = [
    'Moda Praia',
    'Ventilação',
    'Lazer & Praia',
    'Beleza & Cuidados',
    'Moda Inverno',
    'Aquecimento',
    'Casa & Conforto',
    'Presentes',
    'Decoração',
    'Brinquedos',
    'Tecnologia',
    'Calçados',
    'Eletrônicos',
    'Bebidas & Lazer',
    'Material Escolar',
  ];

  @override
  void initState() {
    super.initState();
    final c = widget.initialCampaign;
    _titleController = TextEditingController(text: c?.title ?? '');
    _subtitleController = TextEditingController(text: c?.subtitle ?? '');
    _descriptionController = TextEditingController(text: c?.description ?? '');
    _tagController = TextEditingController(text: c?.tag ?? '');
    _headlineController = TextEditingController(text: c?.headline ?? '');
    _actionLabelController = TextEditingController(
      text: c?.actionLabel ?? 'Explorar campanha',
    );
    _newCategoryController = TextEditingController();
    _rulesController = TextEditingController(text: c?.rules ?? '');

    // Atualiza a prévia em tempo real conforme os textos são editados.
    _titleController.addListener(_onFormChanged);
    _subtitleController.addListener(_onFormChanged);
    _descriptionController.addListener(_onFormChanged);
    _tagController.addListener(_onFormChanged);
    _headlineController.addListener(_onFormChanged);
    _actionLabelController.addListener(_onFormChanged);

    _selectedEmoji = c?.iconEmoji ?? '☀️';
    _selectedColor = c?.accentColor ?? const Color(0xFF00A86B);
    _useBannerImage = c?.useBannerImage ?? true;
    _isActive = c?.isActive ?? true;
    _lifecycleStatus = c?.effectiveLifecycleStatus() ?? SeasonLifecycleStatus.planned;
    _selectedCategories = List<String>.from(
      c?.relatedCategories ?? ['Moda Praia', 'Lazer & Praia'],
    );
    _bannerImageLayout = c?.bannerImageLayout ?? CampaignImageLayout.full;
    _cardImageLayout = c?.cardImageLayout ?? CampaignImageLayout.full;
    _selectedShape =
        c?.effectiveVisualShape ?? CampaignVisualShape.organicCircles;
    _registrationStartDate = c?.registrationStartDate;
    _registrationEndDate = c?.registrationEndDate;
    _startDate = c?.effectiveLaunchDate;
    _endDate = c?.endDate;

    // Inicializar bytes das imagens persistidas anteriormente
    if (c?.bannerImageData != null) {
      _bannerImageBytes = base64Decode(c!.bannerImageData!);
      _bannerImageData = c.bannerImageData;
    }
    if (c?.cardImageData != null) {
      _cardImageBytes = base64Decode(c!.cardImageData!);
      _cardImageData = c.cardImageData;
    }

    // Prévia das imagens já publicadas no Cloudinary (sem bytes locais).
    _bannerImageUrl = (c?.bannerImageUrl.isNotEmpty ?? false)
        ? c!.bannerImageUrl
        : null;
    _cardImageUrl = (c?.cardImageUrl.isNotEmpty ?? false)
        ? c!.cardImageUrl
        : null;
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _pickAnyDate({
    required String helpText,
    required DateTime? current,
    DateTime? minDate,
    required ValueChanged<DateTime> onSelected,
  }) async {
    final firstDate = minDate ?? DateTime(2020);
    final lastDate = DateTime(2100);
    var initialDate = current ?? minDate ?? DateTime.now();
    if (initialDate.isBefore(firstDate)) initialDate = firstDate;
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: helpText,
      cancelText: 'Cancelar',
      confirmText: 'Selecionar',
    );
    if (picked == null || !mounted) return;
    setState(
      () => onSelected(DateTime(picked.year, picked.month, picked.day)),
    );
  }

  Future<void> _pickCampaignDate({required bool isStartDate}) async {
    await _pickAnyDate(
      helpText: isStartDate ? 'Lançamento público' : 'Encerramento da campanha',
      current: isStartDate ? _startDate : _endDate,
      minDate: isStartDate ? DateTime(2020) : _startDate,
      onSelected: (normalizedDate) {
        if (isStartDate) {
          _startDate = normalizedDate;
          if (_endDate != null && _endDate!.isBefore(normalizedDate)) {
            _endDate = null;
          }
        } else {
          _endDate = normalizedDate;
        }
      },
    );
  }

  String _formatEditorDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  Widget _buildCampaignDateField({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
    required VoidCallback onClear,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_month_rounded,
                color: AppColors.primaryGreen,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      date == null
                          ? 'Selecionar data'
                          : _formatEditorDate(date),
                      style: TextStyle(
                        color: date == null
                            ? const Color(0xFF94A3B8)
                            : AppColors.darkTeal,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              if (date != null)
                IconButton(
                  onPressed: onClear,
                  tooltip: 'Remover data',
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 17,
                    color: Color(0xFF64748B),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _descriptionController.dispose();
    _tagController.dispose();
    _headlineController.dispose();
    _actionLabelController.dispose();
    _newCategoryController.dispose();
    _rulesController.dispose();
    super.dispose();
  }

  // ─── Picker de imagem ───────────────────────────────────────────────────────

  Future<void> _pickBannerImage() async {
    await _pickImage(
      onPicked: (bytes) => setState(() {
        _bannerImageBytes = bytes;
        _bannerImageData = base64Encode(bytes);
        _bannerImageUrl = null;
      }),
    );
  }

  Future<void> _pickCardImage() async {
    await _pickImage(
      onPicked: (bytes) => setState(() {
        _cardImageBytes = bytes;
        _cardImageData = base64Encode(bytes);
        _cardImageUrl = null;
      }),
    );
  }

  Future<void> _pickImage({required ValueChanged<Uint8List> onPicked}) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
        maxHeight: 800,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > _maxImageBytes) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Imagem muito grande (${(bytes.length / 1024).toStringAsFixed(0)} KB). '
                'Limite: ${_maxImageBytes ~/ 1024} KB.',
              ),
              behavior: SnackBarBehavior.floating,
              backgroundColor: const Color(0xFFE11D48),
            ),
          );
        }
        return;
      }
      onPicked(bytes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao selecionar imagem: $e'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFFE11D48),
          ),
        );
      }
    }
  }

  // ─── Salvar ─────────────────────────────────────────────────────────────────

  Future<void> _saveCampaign() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Selecione ao menos 1 categoria ou tipo de produto para a temporada.',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFFE11D48),
        ),
      );
      return;
    }

    final id =
        widget.initialCampaign?.id ??
        'campaign-${DateTime.now().millisecondsSinceEpoch}';

    final title = _titleController.text.trim();
    final headline = _headlineController.text.trim();
    final actionLabel = _actionLabelController.text.trim();

    // URL de rede já publicada (Cloudinary) usada como fallback quando o
    // usuário não escolhe uma nova imagem.
    final fallbackBannerUrl = _bannerImageUrl ?? '';
    final fallbackCardUrl =
        _cardImageUrl ??
        'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=600&q=80';

    final campaign = Campaign(
      id: id,
      title: title,
      subtitle: _subtitleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? 'Produtos e ofertas selecionados para a temporada de $title.'
          : _descriptionController.text.trim(),
      tag: _tagController.text.trim().isEmpty
          ? 'Temporada de $title'
          : _tagController.text.trim(),
      headline: headline.isEmpty ? '$title no eTem!' : headline,
      actionLabel: actionLabel.isEmpty ? 'Explorar campanha' : actionLabel,
      sectionTitle: 'Ofertas de $title',
      calloutMessage: 'Temporada $title: confira os destaques!',
      iconEmoji: _selectedEmoji,
      iconData: _resolveIconData(_selectedEmoji),
      accentColor: _selectedColor,
      backgroundColor: _selectedColor.withValues(alpha: 0.12),
      useBannerImage: _useBannerImage,
      // URL de rede (Cloudinary) mantida quando não há nova imagem escolhida
      bannerImageUrl: fallbackBannerUrl,
      cardImageUrl: fallbackCardUrl,
      // Dados locais (picker) são enviados ao Cloudinary ao salvar
      bannerImageData: _bannerImageData,
      cardImageData: _cardImageData,
      bannerImageLayout: _bannerImageLayout,
      cardImageLayout: _cardImageLayout,
      visualShape: _selectedShape,
      relatedCategories: _selectedCategories,
      participantProductIds: widget.initialCampaign?.participantProductIds ?? const [],
      featuredProductIds: widget.initialCampaign?.featuredProductIds ?? const [],
      approvedProductIds: widget.initialCampaign?.approvedProductIds ?? const [],
      approvedStoreUids: widget.initialCampaign?.approvedStoreUids ?? const [],
      participantStoreNames: widget.initialCampaign?.participantStoreNames ?? const [],
      rules: _rulesController.text.trim(),
      registrationStartDate: _registrationStartDate,
      registrationEndDate: _registrationEndDate,
      launchDate: _startDate,
      startDate: _startDate,
      endDate: _endDate,
      lifecycleStatus: _lifecycleStatus,
      isActive: _lifecycleStatus == SeasonLifecycleStatus.published ||
          _lifecycleStatus == SeasonLifecycleStatus.scheduled ||
          _isActive,
      displayOrder: widget.initialCampaign?.displayOrder ?? 0,
    );

    setState(() => _saving = true);
    try {
      // Envia as imagens ao Cloudinary e publica a temporada no Firestore.
      if (widget.initialCampaign != null) {
        await CampaignsStore.updateCampaign(campaign);
      } else {
        await CampaignsStore.addCampaign(campaign);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Não foi possível salvar a temporada: $e'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFFE11D48),
          ),
        );
      }
      return;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Temporada "${campaign.title}" salva com sucesso!'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.darkTeal,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  IconData _resolveIconData(String emoji) {
    switch (emoji) {
      case '☀️':
        return Icons.wb_sunny_rounded;
      case '❄️':
        return Icons.ac_unit_rounded;
      case '🎁':
        return Icons.card_giftcard_rounded;
      case '🎒':
        return Icons.school_rounded;
      case '🌸':
        return Icons.local_florist_rounded;
      case '⚡':
        return Icons.bolt_rounded;
      case '🛍️':
        return Icons.shopping_bag_rounded;
      case '❤️':
        return Icons.favorite_rounded;
      default:
        return Icons.star_rounded;
    }
  }

  /// Monta uma campanha com os dados atuais do formulário para alimentar a
  /// prévia fiel (banner e card da tela inicial).
  Campaign _previewCampaign() {
    final title = _titleController.text.trim();
    final headline = _headlineController.text.trim();
    final actionLabel = _actionLabelController.text.trim();
    final displayTitle = title.isEmpty ? 'Sua Temporada' : title;

    return Campaign(
      id: widget.initialCampaign?.id ?? 'preview',
      title: displayTitle,
      subtitle: _subtitleController.text.trim().isEmpty
          ? 'Subtítulo da temporada'
          : _subtitleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? 'Produtos e ofertas selecionados para a temporada.'
          : _descriptionController.text.trim(),
      tag: _tagController.text.trim().isEmpty
          ? 'Temporada'
          : _tagController.text.trim(),
      headline: headline.isEmpty ? '$displayTitle no eTem!' : headline,
      actionLabel: actionLabel.isEmpty ? 'Explorar campanha' : actionLabel,
      iconEmoji: _selectedEmoji,
      iconData: _resolveIconData(_selectedEmoji),
      accentColor: _selectedColor,
      backgroundColor: _selectedColor.withValues(alpha: 0.12),
      useBannerImage: _useBannerImage,
      bannerImageUrl: _bannerImageUrl ?? '',
      cardImageUrl: _cardImageUrl ?? '',
      bannerImageData: _bannerImageData,
      cardImageData: _cardImageData,
      bannerImageLayout: _bannerImageLayout,
      cardImageLayout: _cardImageLayout,
      visualShape: _selectedShape,
      relatedCategories: _selectedCategories,
      participantProductIds: widget.initialCampaign?.participantProductIds ?? const [],
      featuredProductIds: widget.initialCampaign?.featuredProductIds ?? const [],
      approvedProductIds: widget.initialCampaign?.approvedProductIds ?? const [],
      approvedStoreUids: widget.initialCampaign?.approvedStoreUids ?? const [],
      participantStoreNames: widget.initialCampaign?.participantStoreNames ?? const [],
      rules: _rulesController.text.trim(),
      registrationStartDate: _registrationStartDate,
      registrationEndDate: _registrationEndDate,
      launchDate: _startDate,
      startDate: _startDate,
      endDate: _endDate,
      lifecycleStatus: _lifecycleStatus,
      isActive: _lifecycleStatus == SeasonLifecycleStatus.published ||
          _lifecycleStatus == SeasonLifecycleStatus.scheduled ||
          _isActive,
      displayOrder: widget.initialCampaign?.displayOrder ?? 0,
    );
  }

  void _addCustomCategory() {
    final cat = _newCategoryController.text.trim();
    if (cat.isNotEmpty && !_selectedCategories.contains(cat)) {
      setState(() {
        _selectedCategories.add(cat);
      });
      _newCategoryController.clear();
    }
  }

  // ─── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialCampaign != null;
    final preview = _previewCampaign();
    // Mantém a prévia com o mesmo tamanho do card da tela inicial.
    final previewSeasonWidth = seasonCardWidth(context);
    final previewSeasonHeight = seasonCardHeight(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          isEditing ? 'Editar Temporada' : 'Criar Nova Temporada',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.darkTeal,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 40),
          children: [
            // ── Status de Ativação ──────────────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: _isActive
                    ? const Color(0xFFE6F7F0)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _isActive
                      ? AppColors.primaryGreen.withValues(alpha: 0.4)
                      : const Color(0xFFCBD5E1),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _isActive
                        ? Icons.check_circle_rounded
                        : Icons.pause_circle_rounded,
                    color: _isActive
                        ? AppColors.primaryGreen
                        : const Color(0xFF64748B),
                    size: 26,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isActive
                              ? 'Temporada Ativa'
                              : 'Temporada Inativa / Pausada',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: _isActive
                                ? AppColors.darkTeal
                                : const Color(0xFF475569),
                          ),
                        ),
                        Text(
                          _isActive
                              ? 'A temporada é exibida na vitrine da tela inicial.'
                              : 'Oculta da vitrine pública até que seja ativada.',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: _isActive,
                    activeTrackColor: AppColors.primaryGreen,
                    onChanged: (val) => setState(() => _isActive = val),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            _buildSectionCard(
              title: 'Ciclo de vida e cronograma',
              icon: Icons.date_range_rounded,
              children: [
                DropdownButtonFormField<SeasonLifecycleStatus>(
                  isExpanded: true,
                  initialValue: _lifecycleStatus,
                  decoration: _inputDecoration(
                    label: 'Status da temporada',
                    hint: '',
                  ),
                  items: SeasonLifecycleStatus.values
                      .map(
                        (st) =>
                            DropdownMenuItem(value: st, child: Text(st.label)),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val == null) return;
                    setState(() {
                      _lifecycleStatus = val;
                      _isActive =
                          val == SeasonLifecycleStatus.published ||
                          val == SeasonLifecycleStatus.scheduled;
                    });
                  },
                ),
                const SizedBox(height: 12),
                _buildCampaignDateField(
                  label: 'Abertura das inscrições (lojistas)',
                  date: _registrationStartDate,
                  onTap: () => _pickAnyDate(
                    helpText: 'Abertura das inscrições',
                    current: _registrationStartDate,
                    onSelected: (d) => _registrationStartDate = d,
                  ),
                  onClear: () => setState(() => _registrationStartDate = null),
                ),
                const SizedBox(height: 8),
                _buildCampaignDateField(
                  label: 'Encerramento das inscrições',
                  date: _registrationEndDate,
                  onTap: () => _pickAnyDate(
                    helpText: 'Fim das inscrições',
                    current: _registrationEndDate,
                    minDate: _registrationStartDate,
                    onSelected: (d) => _registrationEndDate = d,
                  ),
                  onClear: () => setState(() => _registrationEndDate = null),
                ),
                const SizedBox(height: 8),
                _buildCampaignDateField(
                  label: 'Data de lançamento público',
                  date: _startDate,
                  onTap: () => _pickCampaignDate(isStartDate: true),
                  onClear: () => setState(() => _startDate = null),
                ),
                const SizedBox(height: 8),
                _buildCampaignDateField(
                  label: 'Data de encerramento da temporada',
                  date: _endDate,
                  onTap: () => _pickCampaignDate(isStartDate: false),
                  onClear: () => setState(() => _endDate = null),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // ── Informações Básicas ─────────────────────────────────────────
            _buildSectionCard(
              title: 'Identificação da Temporada',
              icon: Icons.title_rounded,
              children: [
                TextFormField(
                  controller: _titleController,
                  decoration: _inputDecoration(
                    label: 'Nome da Temporada *',
                    hint: 'Ex: Verão, Volta às Aulas, Primavera...',
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Informe o nome da temporada'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _subtitleController,
                  decoration: _inputDecoration(
                    label: 'Subtítulo / Chamada Curta *',
                    hint: 'Ex: Sol, lazer e estilo',
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Informe um subtítulo'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _tagController,
                  decoration: _inputDecoration(
                    label: 'Selo / Tag Visual',
                    hint: 'Ex: Temporada de Verão',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 2,
                  decoration: _inputDecoration(
                    label: 'Descrição da Temporada',
                    hint: 'Ex: Moda praia, ventiladores, protetores e lazer.',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _rulesController,
                  maxLines: 3,
                  decoration: _inputDecoration(
                    label: 'Regras e orientações aos lojistas',
                    hint: 'Ex: Produtos devem ter estoque local e foto real.',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // ── Emoji e Cores ───────────────────────────────────────────────
            _buildSectionCard(
              title: 'Ícone e Cor Visual',
              icon: Icons.palette_outlined,
              children: [
                const Text(
                  'Escolha o Ícone / Emoji:',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkTeal,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _availableEmojis.map((emoji) {
                    final selected = _selectedEmoji == emoji;
                    return InkWell(
                      onTap: () => setState(() => _selectedEmoji = emoji),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? _selectedColor.withValues(alpha: 0.15)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? _selectedColor
                                : const Color(0xFFE2E8F0),
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Text(
                          emoji,
                          style: const TextStyle(fontSize: 22),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 16),

                const Text(
                  'Cor Temática de Destaque:',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkTeal,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: _availableColors.map((color) {
                    final selected = _selectedColor == color;
                    return InkWell(
                      onTap: () => setState(() => _selectedColor = color),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected ? Colors.black : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                        child: selected
                            ? const Icon(
                                Icons.check,
                                size: 18,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 16),

                const Text(
                  'Estilo e Formas do Banner:',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkTeal,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: CampaignVisualShape.values.map((shape) {
                    final selected = _selectedShape == shape;
                    return ChoiceChip(
                      showCheckmark: false,
                      label: Text(shape.label),
                      selected: selected,
                      selectedColor: _selectedColor,
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: selected
                            ? _selectedColor
                            : const Color(0xFFE2E8F0),
                      ),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? Colors.white
                            : const Color(0xFF475569),
                      ),
                      onSelected: (_) => setState(() => _selectedShape = shape),
                    );
                  }).toList(),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // ── Texto e Botão do Banner ─────────────────────────────────────
            _buildSectionCard(
              title: 'Texto e Botão do Banner',
              icon: Icons.text_fields_rounded,
              children: [
                const Text(
                  'Defina a chamada exibida sobre o banner e o texto do botão '
                  'que abre a tela da temporada.',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _headlineController,
                  decoration: _inputDecoration(
                    label: 'Chamada / Título de destaque',
                    hint: 'Ex: Verão é tempo de aproveitar!',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _actionLabelController,
                  decoration: _inputDecoration(
                    label: 'Texto do botão',
                    hint: 'Ex: Explorar campanha',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // ── Banner e Imagens ────────────────────────────────────────────
            _buildSectionCard(
              title: 'Banner e Imagens da Temporada',
              icon: Icons.image_outlined,
              children: [
                // Material transparente para que o ink/estado do ListTile não
                // fique escondido pelo fundo branco do card da seção.
                Material(
                  color: Colors.transparent,
                  child: SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Usar imagem no banner',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.darkTeal,
                      ),
                    ),
                    subtitle: Text(
                      _useBannerImage
                          ? 'Exibirá foto temática no topo da vitrine.'
                          : 'Sem imagem. O banner usará gradiente temático com ícones elegantes.',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    value: _useBannerImage,
                    activeTrackColor: AppColors.primaryGreen,
                    onChanged: (val) => setState(() => _useBannerImage = val),
                  ),
                ),

                if (_useBannerImage) ...[
                  const SizedBox(height: 12),

                  // Banner principal picker
                  _buildImagePickerField(
                    label: 'Foto do Banner Principal',
                    hint: 'Recomendado: 1200×800 px · até 700 KB',
                    imageBytes: _bannerImageBytes,
                    imageUrl: _bannerImageUrl,
                    aspectRatio: 3 / 2,
                    onPick: _pickBannerImage,
                    onRemove: () => setState(() {
                      _bannerImageBytes = null;
                      _bannerImageData = null;
                      _bannerImageUrl = null;
                    }),
                  ),
                  const SizedBox(height: 10),
                  _buildLayoutSelector(
                    label: 'Como exibir a foto do banner',
                    value: _bannerImageLayout,
                    onChanged: (v) => setState(() => _bannerImageLayout = v),
                  ),

                  const SizedBox(height: 18),

                  // Card da home picker
                  _buildImagePickerField(
                    label: 'Foto do Card (Tela Inicial)',
                    hint: 'Quadrada · até 700 KB',
                    imageBytes: _cardImageBytes,
                    imageUrl: _cardImageUrl,
                    aspectRatio: 1,
                    onPick: _pickCardImage,
                    onRemove: () => setState(() {
                      _cardImageBytes = null;
                      _cardImageData = null;
                      _cardImageUrl = null;
                    }),
                  ),
                  const SizedBox(height: 10),
                  _buildLayoutSelector(
                    label: 'Como exibir a foto do card',
                    value: _cardImageLayout,
                    onChanged: (v) => setState(() => _cardImageLayout = v),
                  ),
                ] else ...[
                  const SizedBox(height: 6),
                  // Preview do gradiente temático
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _selectedColor,
                          _selectedColor.withValues(alpha: 0.8),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Text(
                          _selectedEmoji,
                          style: const TextStyle(fontSize: 26),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _titleController.text.isEmpty
                                    ? 'Prévia do Banner (Gradiente Temático)'
                                    : _titleController.text,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              const Text(
                                'Design elegante sem necessidade de imagem.',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),

            const SizedBox(height: 18),

            // ── Categorias ──────────────────────────────────────────────────
            _buildSectionCard(
              title: 'Produtos e Categorias da Temporada',
              icon: Icons.category_outlined,
              children: [
                const Text(
                  'Defina quais categorias de produtos aparecem nesta temporada:',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 10),

                // Chips selecionadas (removíveis)
                if (_selectedCategories.isNotEmpty) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _selectedCategories.map((cat) {
                      return Chip(
                        label: Text(
                          cat,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        backgroundColor: _selectedColor.withValues(alpha: 0.1),
                        side: BorderSide(
                          color: _selectedColor.withValues(alpha: 0.5),
                        ),
                        deleteIconColor: _selectedColor,
                        onDeleted: () =>
                            setState(() => _selectedCategories.remove(cat)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                ],

                // Sugestões de categorias
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _suggestedCategories.map((cat) {
                    final isSelected = _selectedCategories.contains(cat);
                    return FilterChip(
                      label: Text(
                        cat,
                        style: TextStyle(
                          fontSize: 12,
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF475569),
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: _selectedColor,
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: isSelected
                              ? _selectedColor
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      checkmarkColor: Colors.white,
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedCategories.add(cat);
                          } else {
                            _selectedCategories.remove(cat);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),

                const SizedBox(height: 14),

                // Adicionar categoria personalizada
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newCategoryController,
                        decoration: _inputDecoration(
                          label: 'Adicionar outra categoria',
                          hint: 'Ex: Fones, Mochilas, Óculos...',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _addCustomCategory,
                      icon: const Icon(Icons.add),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // ── Prévia na Tela Inicial ──────────────────────────────────────
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE6F7F0),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.phone_android_rounded,
                        color: AppColors.primaryGreen,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Prévia na Tela Inicial',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkTeal,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Veja a temporada com o mesmo tamanho e layout da vitrine.',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Banner principal',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkTeal,
                  ),
                ),
                const SizedBox(height: 8),
                CampaignHeroBannerCard(campaign: preview, onTapExplore: () {}),
                const SizedBox(height: 20),
                const Text(
                  'Temporadas em destaque',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkTeal,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: previewSeasonHeight,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      height: previewSeasonHeight,
                      width: previewSeasonWidth,
                      child: SeasonCard(
                        campaign: preview,
                        onTap: () {},
                        onTapAction: () {},
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            // ── Botão Salvar ────────────────────────────────────────────────
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _saving ? null : _saveCampaign,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_rounded),
                label: Text(
                  _saving
                      ? 'Publicando...'
                      : isEditing
                      ? 'Salvar Alterações'
                      : 'Criar e Salvar Temporada',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Widget de picker de imagem ──────────────────────────────────────────────

  Widget _buildImagePickerField({
    required String label,
    required String hint,
    required Uint8List? imageBytes,
    required double aspectRatio,
    required VoidCallback onPick,
    required VoidCallback onRemove,
    String? imageUrl,
  }) {
    final hasNetworkImage = imageUrl != null && imageUrl.isNotEmpty;
    final hasImage = imageBytes != null || hasNetworkImage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.darkTeal,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                hint,
                style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: onPick,
          child: AspectRatio(
            aspectRatio: aspectRatio,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: hasImage ? Colors.transparent : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: hasImage
                      ? _selectedColor.withValues(alpha: 0.5)
                      : const Color(0xFFCBD5E1),
                  width: hasImage ? 2 : 1.5,
                  strokeAlign: BorderSide.strokeAlignOutside,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: hasImage
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          if (imageBytes != null)
                            Image.memory(imageBytes, fit: BoxFit.cover)
                          else
                            buildCampaignSourceImage(
                              imageUrl!,
                              fit: BoxFit.cover,
                              fallbackBuilder: (_) => const SizedBox.shrink(),
                            ),
                          // Overlay escuro na parte de baixo
                          Positioned(
                            bottom: 0,
                            left: 0,
                            right: 0,
                            child: Container(
                              height: 44,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Color(0xBB000000),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // Label de ação
                          Positioned(
                            bottom: 8,
                            left: 12,
                            child: Row(
                              children: const [
                                Icon(
                                  Icons.edit_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Trocar foto',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_photo_alternate_outlined,
                            size: 36,
                            color: _selectedColor.withValues(alpha: 0.7),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Toque para selecionar foto',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _selectedColor.withValues(alpha: 0.85),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Galeria do dispositivo',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
        if (hasImage) ...[
          const SizedBox(height: 6),
          GestureDetector(
            onTap: onRemove,
            child: const Row(
              children: [
                Icon(
                  Icons.delete_outline_rounded,
                  size: 15,
                  color: Color(0xFFE11D48),
                ),
                SizedBox(width: 4),
                Text(
                  'Remover foto',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFFE11D48),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ─── Helpers de UI ───────────────────────────────────────────────────────────

  Widget _buildLayoutSelector({
    required String label,
    required CampaignImageLayout value,
    required ValueChanged<CampaignImageLayout> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppColors.darkTeal,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _buildLayoutOption(
                icon: Icons.vertical_split_rounded,
                title: 'Dividir foto e texto',
                selected: value == CampaignImageLayout.split,
                onTap: () => onChanged(CampaignImageLayout.split),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildLayoutOption(
                icon: Icons.fullscreen_rounded,
                title: 'Foto na área toda',
                selected: value == CampaignImageLayout.full,
                onTap: () => onChanged(CampaignImageLayout.full),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLayoutOption({
    required IconData icon,
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? _selectedColor.withValues(alpha: 0.12)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? _selectedColor : const Color(0xFFE2E8F0),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? _selectedColor : const Color(0xFF64748B),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? AppColors.darkTeal
                      : const Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06073B3A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.darkTeal),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.darkTeal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
      hintStyle: const TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primaryGreen, width: 1.5),
      ),
    );
  }
}
