import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/step_wizard_sheet.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../../profile/data/repositories/store_repository.dart';
import '../../data/datasources/campaigns_store.dart';
import '../../data/repositories/season_submissions_repository.dart';
import '../../domain/entities/campaign.dart';
import '../../domain/entities/season_submission.dart';

class AdminSeasonReviewPage extends StatefulWidget {
  const AdminSeasonReviewPage({
    required this.adminUid,
    this.initialSeasonId,
    this.submissionsRepository,
    this.storeRepository,
    super.key,
  });

  final String adminUid;
  final String? initialSeasonId;
  final SeasonSubmissionsDataSource? submissionsRepository;
  final StoreManagementRepository? storeRepository;

  @override
  State<AdminSeasonReviewPage> createState() => _AdminSeasonReviewPageState();
}

class _AdminSeasonReviewPageState extends State<AdminSeasonReviewPage> {
  late final SeasonSubmissionsDataSource _repo;
  late final StoreManagementRepository _storeRepo;
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _collapsedGroupKeys = <String>{};

  String? _selectedSeasonId;
  SubmissionStatus? _statusFilter;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _repo = widget.submissionsRepository ?? SeasonSubmissionsRepository();
    _storeRepo = widget.storeRepository ?? StoreRepository();
    _selectedSeasonId = widget.initialSeasonId;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<String?> _promptReason({
    required String title,
    required String label,
    required String confirmLabel,
  }) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: label,
              border: const OutlineInputBorder(),
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Campo obrigatório.' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx, controller.text.trim());
            },
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _openAddManualProductModal() async {
    final seasons = CampaignsStore.campaignsNotifier.value;
    if (seasons.isEmpty) return;

    var chosenSeason = seasons.firstWhere(
      (s) => s.id == _selectedSeasonId,
      orElse: () => seasons.first,
    );

    final sheetTokens = WizardThemeTokens.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetTokens.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final tokens = WizardThemeTokens.of(ctx);
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          maxChildSize: 0.92,
          builder: (ctx, scrollController) => StatefulBuilder(
            builder: (ctx, setModalState) => Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: tokens.border,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  Text(
                    'Adicionar produto manualmente à temporada',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: tokens.title,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<Campaign>(
                    isExpanded: true,
                    initialValue: chosenSeason,
                    dropdownColor: tokens.cardBg,
                    style: TextStyle(
                      color: tokens.title,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: wizardInputDecoration(
                      ctx,
                      label: 'Temporada de destino',
                    ),
                    items: seasons
                        .map(
                          (s) => DropdownMenuItem(
                            value: s,
                            child: Text(s.title),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setModalState(() => chosenSeason = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: StreamBuilder<List<Product>>(
                      stream: _storeRepo.watchPublishedProducts(),
                      builder: (ctx, snapshot) {
                        final products = snapshot.data ?? const <Product>[];
                        if (!snapshot.hasData &&
                            snapshot.connectionState ==
                                ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (products.isEmpty) {
                          return Center(
                            child: Text(
                              'Nenhum produto publicado nas lojas.',
                              style: TextStyle(color: tokens.muted),
                            ),
                          );
                        }
                        return ListView.separated(
                          controller: scrollController,
                          itemCount: products.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (ctx, idx) {
                            final product = products[idx];
                            return Container(
                              decoration: BoxDecoration(
                                color: tokens.cardBg,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: tokens.border),
                              ),
                              child: ListTile(
                                title: Text(
                                  product.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: tokens.title,
                                  ),
                                ),
                                subtitle: Text(
                                  '${product.store} · ${product.category} · ${product.price}',
                                  style: TextStyle(color: tokens.muted),
                                ),
                                trailing: FilledButton(
                                  onPressed: () async {
                                    await _repo.addProductManuallyByAdmin(
                                      season: chosenSeason,
                                      product: product,
                                      adminUid: widget.adminUid,
                                    );
                                    if (ctx.mounted) Navigator.pop(ctx);
                                    if (mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            '"${product.name}" adicionado em ${chosenSeason.title}.',
                                          ),
                                          backgroundColor: AppColors.darkTeal,
                                        ),
                                      );
                                    }
                                  },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.primaryGreen,
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('Incluir'),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<_ReviewGroup> _buildGroups(List<SeasonSubmission> items) {
    final map = <String, _ReviewGroup>{};
    for (final sub in items) {
      final seasonKey = sub.seasonId.trim().isNotEmpty
          ? sub.seasonId.trim()
          : sub.seasonTitle.trim();
      final storeKey = sub.storeOwnerUid.trim().isNotEmpty
          ? sub.storeOwnerUid.trim()
          : sub.storeName.trim().toLowerCase();
      final key = '$seasonKey::$storeKey';
      map.putIfAbsent(
        key,
        () => _ReviewGroup(
          key: key,
          seasonId: sub.seasonId,
          seasonTitle: sub.seasonTitle.trim().isNotEmpty
              ? sub.seasonTitle.trim()
              : 'Temporada',
          storeName: sub.storeName.trim().isNotEmpty
              ? sub.storeName.trim()
              : 'Loja parceira',
          items: <SeasonSubmission>[],
        ),
      );
      map[key]!.items.add(sub);
    }

    final groups = map.values.toList();
    // Prioriza grupos com itens pendentes no topo, depois mais recentes
    groups.sort((a, b) {
      final aPending = a.pendingCount > 0 ? 1 : 0;
      final bPending = b.pendingCount > 0 ? 1 : 0;
      if (aPending != bPending) return bPending.compareTo(aPending);
      final aLatest = a.items.first.submittedAt;
      final bLatest = b.items.first.submittedAt;
      return bLatest.compareTo(aLatest);
    });
    return groups;
  }

  Future<void> _approveAllPendingInGroup(_ReviewGroup group) async {
    final pending = group.items
        .where((s) => s.status == SubmissionStatus.pending)
        .toList();
    for (final sub in pending) {
      await _repo.approveSubmission(
        submission: sub,
        adminUid: widget.adminUid,
      );
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          '${pending.length} produto(s) de ${group.storeName} aprovado(s) em ${group.seasonTitle}.',
        ),
        backgroundColor: AppColors.darkTeal,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final seasons = CampaignsStore.campaignsNotifier.value;
    final selectedSeasonValue =
        _selectedSeasonId != null &&
            seasons.any((s) => s.id == _selectedSeasonId)
        ? _selectedSeasonId
        : null;

    return Scaffold(
      backgroundColor: tokens.sheetBg,
      appBar: AppBar(
        title: Text(
          'Avaliação de Inscrições',
          style: TextStyle(
            color: tokens.title,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: tokens.headerBg,
        foregroundColor: tokens.title,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Adicionar produto manualmente',
            icon: Icon(
              Icons.add_box_outlined,
              color: tokens.brandGreen,
            ),
            onPressed: _openAddManualProductModal,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: tokens.border),
        ),
      ),
      body: StreamBuilder<List<SeasonSubmission>>(
        stream: _repo.watchAllSubmissions(seasonId: selectedSeasonValue),
        builder: (context, snapshot) {
          final allForSeason = snapshot.data ?? const <SeasonSubmission>[];
          final query = _searchQuery.trim().toLowerCase();

          int countByStatus(SubmissionStatus? status) {
            if (status == null) return allForSeason.length;
            return allForSeason.where((s) => s.status == status).length;
          }

          final filteredItems = allForSeason.where((s) {
            if (_statusFilter != null && s.status != _statusFilter) {
              return false;
            }
            if (query.isEmpty) return true;
            return s.productName.toLowerCase().contains(query) ||
                s.storeName.toLowerCase().contains(query) ||
                s.seasonTitle.toLowerCase().contains(query) ||
                s.productCategory.toLowerCase().contains(query);
          }).toList();

          final groups = _buildGroups(filteredItems);

          return Column(
            children: [
              // Painel superior de filtros (temporada, busca e status)
              Container(
                color: tokens.headerBg,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Column(
                  children: [
                    DropdownButtonFormField<String?>(
                      isExpanded: true,
                      initialValue: selectedSeasonValue,
                      dropdownColor: tokens.cardBg,
                      style: TextStyle(
                        color: tokens.title,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                      iconEnabledColor: tokens.title,
                      decoration: wizardInputDecoration(
                        context,
                        label: 'Filtrar por temporada',
                        prefixIcon: Icon(
                          Icons.campaign_outlined,
                          size: 19,
                          color: tokens.brandGreen,
                        ),
                      ),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(
                            'Todas as temporadas',
                            style: TextStyle(color: tokens.title),
                          ),
                        ),
                        ...seasons.map(
                          (s) => DropdownMenuItem<String?>(
                            value: s.id,
                            child: Text(
                              '${s.iconEmoji} ${s.title}',
                              style: TextStyle(color: tokens.title),
                            ),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => _selectedSeasonId = v),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _searchController,
                      onChanged: (v) => setState(() => _searchQuery = v),
                      style: TextStyle(
                        color: tokens.title,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: wizardInputDecoration(
                        context,
                        label: 'Buscar por loja, produto ou campanha',
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 19,
                          color: tokens.muted,
                        ),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                tooltip: 'Limpar busca',
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: tokens.muted,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildStatusChip(
                            tokens: tokens,
                            label: 'Todos (${countByStatus(null)})',
                            selected: _statusFilter == null,
                            onSelected: () =>
                                setState(() => _statusFilter = null),
                          ),
                          const SizedBox(width: 6),
                          for (final st in SubmissionStatus.values)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: _buildStatusChip(
                                tokens: tokens,
                                label: '${st.label} (${countByStatus(st)})',
                                selected: _statusFilter == st,
                                onSelected: () =>
                                    setState(() => _statusFilter = st),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: tokens.border),

              // Conteúdo agrupado por Campanha + Loja
              Expanded(
                child: snapshot.hasError
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Erro ao carregar inscrições: ${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: tokens.muted),
                          ),
                        ),
                      )
                    : !snapshot.hasData &&
                          snapshot.connectionState == ConnectionState.waiting
                    ? const Center(child: CircularProgressIndicator())
                    : groups.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.fact_check_outlined,
                                size: 38,
                                color: tokens.muted.withValues(alpha: 0.7),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Nenhuma inscrição encontrada para os filtros atuais.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: tokens.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: groups.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final group = groups[index];
                          final isExpanded =
                              !_collapsedGroupKeys.contains(group.key);
                          return _buildGroupCard(
                            tokens: tokens,
                            group: group,
                            isExpanded: isExpanded,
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

  Widget _buildStatusChip({
    required WizardThemeTokens tokens,
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      label: Text(label),
      selected: selected,
      selectedColor: tokens.chipSelectedBg,
      backgroundColor: tokens.subtleBg,
      checkmarkColor: tokens.brandGreen,
      side: BorderSide(
        color: selected ? tokens.brandGreen : tokens.border,
      ),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: selected ? tokens.brandGreen : tokens.body,
      ),
      onSelected: (_) => onSelected(),
    );
  }

  Widget _buildGroupCard({
    required WizardThemeTokens tokens,
    required _ReviewGroup group,
    required bool isExpanded,
  }) {
    final pendingCount = group.pendingCount;
    final totalCount = group.items.length;

    return Container(
      decoration: BoxDecoration(
        color: tokens.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: pendingCount > 0
              ? tokens.brandGreen.withValues(alpha: 0.45)
              : tokens.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Cabeçalho do grupo: Campanha + Loja + contagem + Aprovar todos
          Material(
            color: tokens.subtleBg,
            child: InkWell(
              onTap: () {
                setState(() {
                  if (isExpanded) {
                    _collapsedGroupKeys.add(group.key);
                  } else {
                    _collapsedGroupKeys.remove(group.key);
                  }
                });
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.softGreenBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.campaign_rounded,
                                size: 13,
                                color: tokens.brandGreen,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                group.seasonTitle,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.brandGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (pendingCount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.isDark
                                  ? const Color(0xFF33260B)
                                  : const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$pendingCount pendente${pendingCount == 1 ? '' : 's'}',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: tokens.isDark
                                    ? const Color(0xFFFDE68A)
                                    : const Color(0xFFB45309),
                              ),
                            ),
                          ),
                        const Spacer(),
                        AnimatedRotation(
                          turns: isExpanded ? 0.5 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: tokens.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.storefront_rounded,
                          size: 18,
                          color: tokens.title,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                group.storeName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.title,
                                ),
                              ),
                              Text(
                                '$totalCount ${totalCount == 1 ? 'produto enviado' : 'produtos enviados'}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: tokens.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (pendingCount > 1)
                          FilledButton.tonalIcon(
                            onPressed: () => _approveAllPendingInGroup(group),
                            style: FilledButton.styleFrom(
                              backgroundColor: tokens.softGreenBg,
                              foregroundColor: tokens.brandGreen,
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                            ),
                            icon: const Icon(Icons.done_all_rounded, size: 15),
                            label: const Text(
                              'Aprovar todos',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          if (isExpanded) ...[
            Divider(height: 1, color: tokens.border),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  for (var i = 0; i < group.items.length; i++) ...[
                    if (i > 0) Divider(height: 20, color: tokens.border),
                    _buildSubmissionItem(tokens, group.items[i]),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSubmissionItem(WizardThemeTokens tokens, SeasonSubmission sub) {
    final (badgeBg, badgeFg) = switch (sub.status) {
      SubmissionStatus.approved => (tokens.softGreenBg, tokens.brandGreen),
      SubmissionStatus.rejected => (
        tokens.isDark ? const Color(0xFF3F1317) : const Color(0xFFFEE2E2),
        tokens.isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C),
      ),
      SubmissionStatus.changesRequested => (
        tokens.isDark ? const Color(0xFF33260B) : const Color(0xFFFEF3C7),
        tokens.isDark ? const Color(0xFFFDE68A) : const Color(0xFFB45309),
      ),
      SubmissionStatus.pending => (
        tokens.isDark ? const Color(0xFF0C2E42) : const Color(0xFFE0F2FE),
        tokens.isDark ? const Color(0xFF7DD3FC) : const Color(0xFF0369A1),
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 54,
                height: 54,
                child: sub.productImageUrl.trim().isNotEmpty
                    ? Image.network(
                        sub.productImageUrl.trim(),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _thumbFallback(tokens),
                      )
                    : _thumbFallback(tokens),
              ),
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
                          sub.productName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: tokens.title,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          sub.status.label,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: badgeFg,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${sub.productCategory.isNotEmpty ? '${sub.productCategory} · ' : ''}${sub.productPrice}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: tokens.brandGreen,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (sub.rejectionReason.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Justificativa: ${sub.rejectionReason}',
            style: TextStyle(
              fontSize: 12,
              color: tokens.isDark
                  ? const Color(0xFFFCA5A5)
                  : const Color(0xFFB91C1C),
            ),
          ),
        ],
        if (sub.reviewNote.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'Observação: ${sub.reviewNote}',
            style: TextStyle(
              fontSize: 12,
              color: tokens.isDark
                  ? const Color(0xFFFDE68A)
                  : const Color(0xFFB45309),
            ),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: () => _repo.approveSubmission(
                submission: sub,
                adminUid: widget.adminUid,
              ),
              icon: const Icon(
                Icons.check_circle_outline_rounded,
                size: 16,
              ),
              label: const Text('Aprovar'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
              ),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final note = await _promptReason(
                  title: 'Solicitar alterações',
                  label: 'Quais ajustes o lojista deve fazer?',
                  confirmLabel: 'Enviar solicitação',
                );
                if (note != null) {
                  await _repo.requestChanges(
                    submission: sub,
                    adminUid: widget.adminUid,
                    note: note,
                  );
                }
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: tokens.title,
                side: BorderSide(color: tokens.border),
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Icons.edit_note_rounded, size: 16),
              label: const Text('Solicitar ajustes'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final reason = await _promptReason(
                  title: 'Rejeitar inscrição',
                  label: 'Justificativa da rejeição',
                  confirmLabel: 'Confirmar rejeição',
                );
                if (reason != null) {
                  await _repo.rejectSubmission(
                    submission: sub,
                    adminUid: widget.adminUid,
                    reason: reason,
                  );
                }
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: tokens.isDark
                    ? const Color(0xFFFDA4AF)
                    : const Color(0xFFE11D48),
                side: BorderSide(
                  color: (tokens.isDark
                          ? const Color(0xFFFDA4AF)
                          : const Color(0xFFE11D48))
                      .withValues(alpha: 0.45),
                ),
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Icons.close_rounded, size: 16),
              label: const Text('Rejeitar'),
            ),
            TextButton.icon(
              onPressed: () => _repo.removeProductFromSeason(submission: sub),
              style: TextButton.styleFrom(
                foregroundColor: tokens.muted,
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Icons.delete_outline_rounded, size: 16),
              label: const Text('Remover'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _thumbFallback(WizardThemeTokens tokens) => Container(
    color: tokens.softGreenBg,
    alignment: Alignment.center,
    child: Icon(
      Icons.inventory_2_outlined,
      color: tokens.brandGreen,
    ),
  );
}

class _ReviewGroup {
  _ReviewGroup({
    required this.key,
    required this.seasonId,
    required this.seasonTitle,
    required this.storeName,
    required this.items,
  });

  final String key;
  final String seasonId;
  final String seasonTitle;
  final String storeName;
  final List<SeasonSubmission> items;

  int get pendingCount =>
      items.where((s) => s.status == SubmissionStatus.pending).length;
}
