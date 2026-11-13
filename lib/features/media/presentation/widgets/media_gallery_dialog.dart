import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../data/repositories/media_asset_repository.dart';
import '../../domain/entities/media_asset.dart';

class MediaGalleryDialog extends StatefulWidget {
  const MediaGalleryDialog({
    super.key,
    required this.userId,
    this.isAdmin = false,
    this.initialType = 'banner',
  });

  final String userId;
  final bool isAdmin;
  final String initialType;

  static Future<String?> show(
    BuildContext context, {
    required String userId,
    bool isAdmin = false,
    String initialType = 'banner',
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => MediaGalleryDialog(
        userId: userId,
        isAdmin: isAdmin,
        initialType: initialType,
      ),
    );
  }

  @override
  State<MediaGalleryDialog> createState() => _MediaGalleryDialogState();
}

class _MediaGalleryDialogState extends State<MediaGalleryDialog> {
  final List<MediaAsset> _assets = [];
  DocumentSnapshot<Map<String, dynamic>>? _lastDocument;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;
  late String _selectedType;

  static const _pageSize = 16;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType;
    _loadInitialAssets();
  }

  Future<void> _loadInitialAssets() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _assets.clear();
      _lastDocument = null;
      _hasMore = true;
    });

    try {
      final snapshot = await MediaAssetRepository.getAssetsSnapshot(
        userId: widget.userId,
        isAdmin: widget.isAdmin,
        type: _selectedType == 'all' ? null : _selectedType,
        limit: _pageSize,
      );

      final newAssets = snapshot.docs
          .map((doc) => MediaAsset.fromFirestore(doc))
          .toList();

      if (mounted) {
        setState(() {
          _assets.addAll(newAssets);
          _lastDocument = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
          _hasMore = snapshot.docs.length >= _pageSize;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Erro ao carregar galeria: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadMoreAssets() async {
    if (_isLoadingMore || !_hasMore || _lastDocument == null) return;

    setState(() => _isLoadingMore = true);

    try {
      final snapshot = await MediaAssetRepository.getAssetsSnapshot(
        userId: widget.userId,
        isAdmin: widget.isAdmin,
        type: _selectedType == 'all' ? null : _selectedType,
        limit: _pageSize,
        startAfter: _lastDocument,
      );

      final newAssets = snapshot.docs
          .map((doc) => MediaAsset.fromFirestore(doc))
          .toList();

      if (mounted) {
        setState(() {
          _assets.addAll(newAssets);
          _lastDocument = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
          _hasMore = snapshot.docs.length >= _pageSize;
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);

    return Container(
      height: mediaQuery.size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Drag handle
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Icon(Icons.photo_library_outlined, color: Color(0xFF0F5A47)),
                const SizedBox(width: 8),
                Text(
                  'Galeria de Mídia',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF173738),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),

          // Filtro por tipo
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filterChip(label: 'Banners', value: 'banner'),
                  const SizedBox(width: 8),
                  _filterChip(label: 'Produtos', value: 'produto'),
                  const SizedBox(width: 8),
                  _filterChip(label: 'Perfis', value: 'perfil'),
                  const SizedBox(width: 8),
                  _filterChip(label: 'Todos', value: 'all'),
                ],
              ),
            ),
          ),
          const Divider(height: 1),

          // Content
          Expanded(
            child: _buildBody(),
          ),
        ],
      ),
    );
  }

  Widget _filterChip({required String label, required String value}) {
    final isSelected = _selectedType == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (!isSelected) {
          setState(() => _selectedType = value);
          _loadInitialAssets();
        }
      },
      selectedColor: const Color(0xFFE3F5ED),
      checkmarkColor: const Color(0xFF0F5A47),
      labelStyle: TextStyle(
        color: isSelected ? const Color(0xFF0F5A47) : Colors.black87,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: _loadInitialAssets,
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    if (_assets.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.image_not_supported_outlined,
                  size: 56, color: Colors.grey.shade400),
              const SizedBox(height: 16),
              const Text(
                'Nenhuma imagem encontrada nesta categoria.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                'As fotos adicionadas nas suas campanhas e produtos ficarão salvas aqui para você reutilizar a qualquer momento.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (scrollInfo) {
        if (scrollInfo.metrics.pixels >=
                scrollInfo.metrics.maxScrollExtent - 200 &&
            !_isLoadingMore &&
            _hasMore) {
          _loadMoreAssets();
        }
        return false;
      },
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 160,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.95,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final asset = _assets[index];
                  return _buildAssetCard(asset);
                },
                childCount: _assets.length,
              ),
            ),
          ),
          if (_isLoadingMore)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (_hasMore)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: TextButton.icon(
                    onPressed: _loadMoreAssets,
                    icon: const Icon(Icons.arrow_downward, size: 16),
                    label: const Text('Carregar mais imagens'),
                  ),
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  Widget _buildAssetCard(MediaAsset asset) {
    return InkWell(
      onTap: () {
        Navigator.of(context).pop(asset.imageUrl);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              asset.imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: Colors.grey.shade100,
                child: const Icon(Icons.broken_image, color: Colors.grey),
              ),
            ),
            // Sombra e badge no rodapé
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black87],
                  ),
                ),
                child: Text(
                  '${asset.createdAt.day.toString().padLeft(2, '0')}/${asset.createdAt.month.toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

