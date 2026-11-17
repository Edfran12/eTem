import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/campaigns_store.dart';
import '../../domain/entities/campaign.dart';

class SeasonalCampaignEditorPage extends StatefulWidget {
  const SeasonalCampaignEditorPage({
    super.key,
    this.initialCampaign,
  });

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
  late final TextEditingController _bannerImageUrlController;
  late final TextEditingController _cardImageUrlController;
  late final TextEditingController _newCategoryController;

  late String _selectedEmoji;
  late Color _selectedColor;
  late bool _useBannerImage;
  late bool _isActive;
  late List<String> _selectedCategories;

  static const List<String> _availableEmojis = [
    '☀️', '❄️', '🎁', '🎒', '🌸', '⚡', '🛍️', '❤️', '🌴', '🍂', '🍖', '🎨'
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
    _bannerImageUrlController =
        TextEditingController(text: c?.bannerImageUrl ?? '');
    _cardImageUrlController =
        TextEditingController(text: c?.cardImageUrl ?? '');
    _newCategoryController = TextEditingController();

    _selectedEmoji = c?.iconEmoji ?? '☀️';
    _selectedColor = c?.accentColor ?? const Color(0xFF00A86B);
    _useBannerImage = c?.useBannerImage ?? (c?.bannerImageUrl.isNotEmpty ?? true);
    _isActive = c?.isActive ?? true;
    _selectedCategories = List<String>.from(
      c?.relatedCategories ?? ['Moda Praia', 'Lazer & Praia'],
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _descriptionController.dispose();
    _tagController.dispose();
    _bannerImageUrlController.dispose();
    _cardImageUrlController.dispose();
    _newCategoryController.dispose();
    super.dispose();
  }

  void _saveCampaign() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione ao menos 1 categoria ou tipo de produto para a temporada.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFFE11D48),
        ),
      );
      return;
    }

    final id = widget.initialCampaign?.id ??
        'campaign-${DateTime.now().millisecondsSinceEpoch}';

    final campaign = Campaign(
      id: id,
      title: _titleController.text.trim(),
      subtitle: _subtitleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? 'Produtos e ofertas selecionados para a temporada de ${_titleController.text.trim()}.'
          : _descriptionController.text.trim(),
      tag: _tagController.text.trim().isEmpty
          ? 'Temporada de ${_titleController.text.trim()}'
          : _tagController.text.trim(),
      headline: '${_titleController.text.trim()} no eTem!',
      actionLabel: 'Confira as ofertas',
      sectionTitle: 'Ofertas de ${_titleController.text.trim()}',
      calloutMessage: 'Temporada ${_titleController.text.trim()}: confira os destaques!',
      iconEmoji: _selectedEmoji,
      iconData: _resolveIconData(_selectedEmoji),
      accentColor: _selectedColor,
      backgroundColor: _selectedColor.withValues(alpha: 0.12),
      useBannerImage: _useBannerImage,
      bannerImageUrl: _useBannerImage ? _bannerImageUrlController.text.trim() : '',
      cardImageUrl: _cardImageUrlController.text.trim().isEmpty
          ? 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=600&q=80'
          : _cardImageUrlController.text.trim(),
      relatedCategories: _selectedCategories,
      isActive: _isActive,
      displayOrder: widget.initialCampaign?.displayOrder ?? 0,
    );

    if (widget.initialCampaign != null) {
      await CampaignsStore.updateCampaign(campaign);
    } else {
      await CampaignsStore.addCampaign(campaign);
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

  void _addCustomCategory() {
    final cat = _newCategoryController.text.trim();
    if (cat.isNotEmpty && !_selectedCategories.contains(cat)) {
      setState(() {
        _selectedCategories.add(cat);
      });
      _newCategoryController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialCampaign != null;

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
            // Status de Ativação / Desativação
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
                    _isActive ? Icons.check_circle_rounded : Icons.pause_circle_rounded,
                    color: _isActive ? AppColors.primaryGreen : const Color(0xFF64748B),
                    size: 26,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isActive ? 'Temporada Ativa' : 'Temporada Inativa / Pausada',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: _isActive ? AppColors.darkTeal : const Color(0xFF475569),
                          ),
                        ),
                        Text(
                          _isActive
                              ? 'A temporada é exibida na vitrine da tela inicial.'
                              : 'Oculta da vitrine pública até que seja ativada.',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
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

            // Informações Básicas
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
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Informe o nome da temporada' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _subtitleController,
                  decoration: _inputDecoration(
                    label: 'Subtítulo / Chamada Curta *',
                    hint: 'Ex: Sol, lazer e estilo',
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Informe um subtítulo' : null,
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
              ],
            ),

            const SizedBox(height: 18),

            // Emoji e Cores
            _buildSectionCard(
              title: 'Ícone e Cor Visual',
              icon: Icons.palette_outlined,
              children: [
                const Text(
                  'Escolha o Ícone / Emoji:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.darkTeal),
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
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: selected ? _selectedColor.withValues(alpha: 0.15) : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected ? _selectedColor : const Color(0xFFE2E8F0),
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Text(emoji, style: const TextStyle(fontSize: 22)),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 16),

                const Text(
                  'Cor Temática de Destaque:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.darkTeal),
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
                            ? const Icon(Icons.check, size: 18, color: Colors.white)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // Banner e Imagem (Opção de Usar Imagem ou Não)
            _buildSectionCard(
              title: 'Banner e Imagens da Temporada',
              icon: Icons.image_outlined,
              children: [
                SwitchListTile.adaptive(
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
                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                  value: _useBannerImage,
                  activeTrackColor: AppColors.primaryGreen,
                  onChanged: (val) => setState(() => _useBannerImage = val),
                ),

                if (_useBannerImage) ...[
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _bannerImageUrlController,
                    decoration: _inputDecoration(
                      label: 'URL da Imagem do Banner Principal',
                      hint: 'https://exemplo.com/banner-verao.jpg',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _cardImageUrlController,
                    decoration: _inputDecoration(
                      label: 'URL da Foto do Card da Home',
                      hint: 'https://exemplo.com/card-verao.jpg',
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [_selectedColor, _selectedColor.withValues(alpha: 0.8)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Text(_selectedEmoji, style: const TextStyle(fontSize: 26)),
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
                                'Design elegante sem necessidade de carregar imagens externas.',
                                style: TextStyle(color: Colors.white70, fontSize: 11),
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

            // Tipos de Produtos e Categorias Permitidos
            _buildSectionCard(
              title: 'Produtos e Categorias da Temporada',
              icon: Icons.category_outlined,
              children: [
                const Text(
                  'Defina quais categorias de produtos aparecem nesta temporada:',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 12),

                // Categorias Selecionadas / Sugeridas
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _suggestedCategories.map((cat) {
                    final isSelected = _selectedCategories.contains(cat);
                    return FilterChip(
                      selected: isSelected,
                      label: Text(cat),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        color: isSelected ? Colors.white : AppColors.darkTeal,
                      ),
                      selectedColor: _selectedColor,
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: isSelected ? _selectedColor : const Color(0xFFE2E8F0),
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

            const SizedBox(height: 28),

            // Botão Salvar Temporada
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _saveCampaign,
                icon: const Icon(Icons.save_rounded),
                label: Text(
                  isEditing ? 'Salvar Alterações' : 'Criar e Salvar Temporada',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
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
