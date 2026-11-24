import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/adaptive_logo_box.dart';
import '../../../product_search/presentation/widgets/store_profile_sections.dart';
import '../../data/repositories/supplier_repository.dart';
import '../../domain/entities/supplier.dart';
import 'admin_suppliers_page.dart';
import 'supplier_profile_page.dart';

/// Catálogo público de **Fornecedores** acessível pelo Menu Lateral do eTem.
class SuppliersCatalogPage extends StatefulWidget {
  const SuppliersCatalogPage({
    this.repository,
    this.isAdmin = false,
    this.urlLauncher,
    super.key,
  });

  final SupplierDataSource? repository;
  final bool isAdmin;
  final Future<bool> Function(Uri uri)? urlLauncher;

  @override
  State<SuppliersCatalogPage> createState() => _SuppliersCatalogPageState();
}

class _SuppliersCatalogPageState extends State<SuppliersCatalogPage> {
  late final SupplierDataSource _repo;
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedSegment = 'Todos';
  String _query = '';

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SupplierRepository();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = StoreThemeTokens.of(context);
    return Scaffold(
      backgroundColor: tokens.scaffoldBg,
      appBar: AppBar(
        backgroundColor: tokens.surfaceBg,
        foregroundColor: tokens.titleColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Fornecedores',
          style: TextStyle(
            color: tokens.titleColor,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          if (widget.isAdmin)
            TextButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AdminSuppliersPage(
                      repository: _repo,
                      urlLauncher: widget.urlLauncher,
                    ),
                  ),
                );
              },
              icon: Icon(
                Icons.tune_rounded,
                size: 18,
                color: tokens.brandGreenText,
              ),
              label: Text(
                'Gerenciar',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: tokens.brandGreenText,
                ),
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: tokens.dividerColor),
        ),
      ),
      body: StreamBuilder<List<Supplier>>(
        stream: _repo.watchSuppliers(activeOnly: true),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Erro ao carregar fornecedores: ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final allSuppliers = snapshot.data ?? const [];
          final segments = <String>{
            'Todos',
            ...allSuppliers
                .map((s) => s.segment.trim())
                .where((s) => s.isNotEmpty),
          }.toList();

          if (!segments.contains(_selectedSegment)) {
            _selectedSegment = 'Todos';
          }

          final filtered = allSuppliers.where((s) {
            if (_selectedSegment != 'Todos' &&
                s.segment.trim() != _selectedSegment) {
              return false;
            }
            if (_query.isEmpty) return true;
            final haystack = [
              s.name,
              s.segment,
              s.headline,
              s.city,
              s.neighborhood,
              ...s.servedCategories,
            ].join(' ').toLowerCase();
            return haystack.contains(_query);
          }).toList();

          return Column(
            children: [
              Container(
                color: tokens.surfaceBg,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (v) =>
                          setState(() => _query = v.trim().toLowerCase()),
                      style: TextStyle(color: tokens.titleColor, fontSize: 13.5),
                      decoration: InputDecoration(
                        hintText: 'Buscar fornecedor, segmento ou cidade...',
                        hintStyle: TextStyle(
                          color: tokens.mutedColor,
                          fontSize: 13,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: tokens.brandGreenText,
                        ),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _query = '');
                                },
                                icon: Icon(
                                  Icons.close_rounded,
                                  color: tokens.mutedColor,
                                ),
                              ),
                        filled: true,
                        fillColor: tokens.surfaceMuted,
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: tokens.borderColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: tokens.borderColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.primaryGreen,
                            width: 1.5,
                          ),
                        ),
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
                                backgroundColor: tokens.surfaceMuted,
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
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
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
                                  Icons.factory_outlined,
                                  size: 32,
                                  color: tokens.brandGreenText,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Nenhum fornecedor encontrado',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.titleColor,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Os fornecedores cadastrados aparecem aqui com vídeos, história e responsáveis.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: tokens.mutedColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final supplier = filtered[index];
                          return _SupplierCatalogCard(
                            supplier: supplier,
                            tokens: tokens,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => SupplierProfilePage(
                                    supplier: supplier,
                                    urlLauncher: widget.urlLauncher,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SupplierCatalogCard extends StatelessWidget {
  const _SupplierCatalogCard({
    required this.supplier,
    required this.tokens,
    required this.onTap,
  });

  final Supplier supplier;
  final StoreThemeTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Color(supplier.primaryColorValue);
    final secondary = Color(supplier.secondaryColorValue);

    return Material(
      color: tokens.surfaceBg,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: tokens.borderColor),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Faixa visual retangular discreta
              Container(
                height: 76,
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
                    if (supplier.coverPhotoUrl.trim().isNotEmpty)
                      Image.network(
                        supplier.coverPhotoUrl.trim(),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    if (supplier.videos.isNotEmpty)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.play_arrow_rounded,
                                size: 14,
                                color: AppColors.primaryGreen,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '${supplier.videos.length} vídeo${supplier.videos.length == 1 ? '' : 's'}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  AdaptiveLogoBox(
                    imageUrl: supplier.logoUrl,
                    size: 52,
                    borderRadius: 12,
                    borderColor: tokens.borderColor,
                    fallbackIcon: Icons.factory_outlined,
                    fallbackIconColor: tokens.brandGreenText,
                    fallbackBackgroundColor: tokens.surfaceMuted,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                supplier.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.titleColor,
                                ),
                              ),
                            ),
                            if (supplier.verified) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.verified_rounded,
                                size: 16,
                                color: AppColors.primaryGreen,
                              ),
                            ],
                          ],
                        ),
                        if (supplier.segment.trim().isNotEmpty)
                          Text(
                            supplier.segment.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: tokens.brandGreenText,
                            ),
                          ),
                        if (supplier.formattedLocation.isNotEmpty)
                          Text(
                            supplier.formattedLocation,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: tokens.mutedColor,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (supplier.headline.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  supplier.headline.trim(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: tokens.bodyColor,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _MiniStatChip(
                    tokens: tokens,
                    icon: Icons.auto_stories_outlined,
                    label: supplier.milestones.isEmpty
                        ? 'História'
                        : '${supplier.milestones.length} marcos',
                  ),
                  _MiniStatChip(
                    tokens: tokens,
                    icon: Icons.people_outline_rounded,
                    label:
                        '${supplier.leaders.length} responsáve${supplier.leaders.length == 1 ? 'l' : 'is'}',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Ver perfil →',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: tokens.brandGreenText,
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

class _MiniStatChip extends StatelessWidget {
  const _MiniStatChip({
    required this.tokens,
    required this.icon,
    required this.label,
  });

  final StoreThemeTokens tokens;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: tokens.brandGreenText),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: tokens.titleColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
