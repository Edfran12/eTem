import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/account_access_dialog.dart';
import '../../../../core/widgets/adaptive_logo_box.dart';
import '../../../../core/widgets/step_wizard_sheet.dart';
import '../../../authentication/data/auth_gateway.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../data/repositories/admin_store_provisioning_service.dart';
import '../../data/repositories/store_repository.dart';
import '../../domain/entities/store_account_profile.dart';
import '../widgets/admin_create_store_wizard_sheet.dart';
import 'store_management_page.dart';

class AdminUsersStoresPage extends StatefulWidget {
  const AdminUsersStoresPage({
    this.firestore,
    this.storeRepository,
    this.provisioningGateway,
    this.accountsStream,
    this.storeProfilesStream,
    this.productsStream,
    super.key,
  });

  final FirebaseFirestore? firestore;
  final StoreManagementRepository? storeRepository;
  final AdminStoreProvisioningGateway? provisioningGateway;
  final Stream<List<ManagedAccount>>? accountsStream;
  final Stream<Map<String, StoreAccountProfile>>? storeProfilesStream;
  final Stream<List<Product>>? productsStream;

  @override
  State<AdminUsersStoresPage> createState() => _AdminUsersStoresPageState();
}

class _AdminUsersStoresPageState extends State<AdminUsersStoresPage> {
  String _search = '';
  bool _isProvisioningCampaignStores = false;
  late Stream<List<ManagedAccount>> _accountsStream;
  late Stream<Map<String, StoreAccountProfile>> _storesStream;
  late Stream<List<Product>> _productsStream;

  @override
  void initState() {
    super.initState();
    _initStreams();
  }

  @override
  void didUpdateWidget(covariant AdminUsersStoresPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.firestore != widget.firestore ||
        oldWidget.storeRepository != widget.storeRepository ||
        oldWidget.accountsStream != widget.accountsStream ||
        oldWidget.storeProfilesStream != widget.storeProfilesStream ||
        oldWidget.productsStream != widget.productsStream) {
      _initStreams();
    }
  }

  void _initStreams() {
    final db = _db;
    _accountsStream =
        widget.accountsStream ??
        (db == null
            ? Stream.value(const <ManagedAccount>[])
            : db.collection('users').snapshots().map(
                (snapshot) => snapshot.docs.map((doc) {
                  final d = doc.data();
                  return ManagedAccount(
                    uid: doc.id,
                    email: d['email'] as String? ?? '',
                    displayName: d['displayName'] as String? ?? '',
                    role: d['role'] as String? ?? 'customer',
                  );
                }).toList(),
              ));
    _storesStream =
        widget.storeProfilesStream ??
        (db == null
            ? Stream.value(const <String, StoreAccountProfile>{})
            : StoreRepository(firestore: db).watchStoreProfiles());
    final repo = _storeRepo;
    _productsStream =
        widget.productsStream ??
        (repo == null
            ? Stream.value(const <Product>[])
            : repo.watchPublishedProducts());
  }

  FirebaseFirestore? get _db {
    if (widget.firestore != null) return widget.firestore;
    if (Firebase.apps.isEmpty) return null;
    return FirebaseFirestore.instance;
  }

  AdminStoreProvisioningGateway? get _provisioning {
    if (widget.provisioningGateway != null) return widget.provisioningGateway;
    final db = _db;
    if (db == null) return null;
    return FirebaseAdminStoreProvisioningService(firestore: db);
  }

  StoreManagementRepository? get _storeRepo {
    if (widget.storeRepository != null) return widget.storeRepository;
    final db = _db;
    if (db == null) return null;
    return StoreRepository(firestore: db);
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : AppColors.darkTeal,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _updateUserRole(ManagedAccount account, String newRole) async {
    final db = _db;
    if (db == null || account.role == newRole) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Alterar permissão do usuário?'),
        content: Text(
          'Alterar papel de "${account.displayName.isEmpty ? account.email : account.displayName}" '
          'de "${account.role}" para "$newRole"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await db.collection('users').doc(account.uid).update({
      'role': newRole,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    _showSnack('Papel atualizado para $newRole.');
  }

  Future<void> _openCreateStoreWizard() async {
    final gateway = _provisioning;
    if (gateway == null) {
      _showSnack('Serviço de criação indisponível sem Firebase.', isError: true);
      return;
    }
    final result = await AdminCreateStoreWizardSheet.show(
      context,
      provisioningGateway: gateway,
    );
    if (result == null || !mounted) return;
    _showSnack(
      'Loja "${result.profile.name}" criada (${result.account.email}) com ${result.publishedCount} produto(s)!',
    );
  }

  Future<void> _provisionCuratedCampaignStores(
    List<AdminCampaignStoreSeedTemplate> pending,
  ) async {
    final gateway = _provisioning;
    if (gateway == null) {
      _showSnack('Serviço de criação indisponível sem Firebase.', isError: true);
      return;
    }
    if (pending.isEmpty || _isProvisioningCampaignStores) return;

    setState(() => _isProvisioningCampaignStores = true);
    final created = <({String storeName, String email})>[];
    final errors = <String>[];

    try {
      for (final template in pending) {
        try {
          final initialProducts = template.products
              .asMap()
              .entries
              .map(
                (entry) => entry.value.toProduct(
                  ownerUid: '',
                  store: template.profile,
                  sortOrder: entry.key,
                ),
              )
              .toList();
          final account = await gateway.createStoreAccount(
            accountName: template.profile.name,
            email: template.email,
            password: AdminCampaignStoreTemplates.campaignDefaultPassword,
            profile: template.profile,
            initialProducts: initialProducts,
          );
          created.add((storeName: template.profile.name, email: account.email));
        } catch (e) {
          errors.add('${template.profile.name}: $e');
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isProvisioningCampaignStores = false);
      }
    }

    if (!mounted) return;
    if (created.isNotEmpty) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('${created.length} conta(s) de loja criada(s)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'As lojas abaixo agora possuem conta e login reais no Firebase Auth e produtos publicados:',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                ...created.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.storeName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                        SelectableText(
                          'Login: ${item.email}',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(),
                const SelectableText(
                  'Senha padrão: ${AdminCampaignStoreTemplates.campaignDefaultPassword}',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
                if (errors.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Avisos (${errors.length}):\n${errors.join('\n')}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Colors.orange.shade800,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Entendi'),
            ),
          ],
        ),
      );
    } else if (errors.isNotEmpty) {
      _showSnack(
        'Não foi possível criar as contas: ${errors.first}',
        isError: true,
      );
    }
  }

  Future<void> _openStoreAccessDialog({
    required String ownerUid,
    required StoreAccountProfile store,
    ManagedAccount? account,
  }) async {
    final gateway = _provisioning;
    if (gateway == null) {
      _showSnack('Serviço de acesso indisponível sem Firebase.', isError: true);
      return;
    }

    await showAccountAccessDialog(
      context,
      ownerUid: ownerUid,
      entityLabel: store.name,
      account: account,
      gateway: gateway,
      onMessage: _showSnack,
    );
  }

  Future<void> _openBatchProductsSheet({
    required String ownerUid,
    required StoreAccountProfile store,
  }) async {
    final gateway = _provisioning;
    if (gateway == null) {
      _showSnack('Serviço de catálogo indisponível sem Firebase.', isError: true);
      return;
    }

    var selectedSegmentId = AdminCatalogTemplates.segments.first.id;
    var selectedIndices = <int>{0, 1, 2, 3, 4};
    var busy = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setSheetState) {
          final tokens = WizardThemeTokens.of(context);
          final segment = AdminCatalogTemplates.byId(selectedSegmentId);
          final safeIndices = selectedIndices
              .where((i) => i < segment.products.length)
              .toSet();

          return Material(
            color: tokens.sheetBg,
            clipBehavior: Clip.antiAlias,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(24),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                14,
                18,
                MediaQuery.paddingOf(context).bottom + 16,
              ),
              child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: tokens.brandGreen),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Gerar Produtos · ${store.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: tokens.title,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: busy ? null : () => Navigator.pop(sheetCtx),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Escolha um segmento e publique vários produtos prontos de uma só vez:',
                  style: TextStyle(fontSize: 12.5, color: tokens.muted),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 150),
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: AdminCatalogTemplates.segments.map((item) {
                        final selected = item.id == selectedSegmentId;
                        return ChoiceChip(
                          label: Text(item.label),
                          selected: selected,
                          onSelected: busy
                              ? null
                              : (_) => setSheetState(() {
                                  selectedSegmentId = item.id;
                                  selectedIndices = {
                                    for (
                                      var i = 0;
                                      i < item.products.length;
                                      i++
                                    )
                                      i,
                                  };
                                }),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 260),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: segment.products.length,
                      itemBuilder: (_, index) {
                        final prod = segment.products[index];
                        final checked = safeIndices.contains(index);
                        return CheckboxListTile(
                          dense: true,
                          value: checked,
                          activeColor: AppColors.primaryGreen,
                          onChanged: busy
                              ? null
                              : (v) => setSheetState(() {
                                  if (v == true) {
                                    selectedIndices.add(index);
                                  } else {
                                    selectedIndices.remove(index);
                                  }
                                }),
                          title: Text(
                            prod.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: tokens.title,
                            ),
                          ),
                          subtitle: Text(
                            '${prod.category} · ${prod.price} (antes ${prod.oldPrice})',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: tokens.muted,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: busy || safeIndices.isEmpty
                      ? null
                      : () async {
                          setSheetState(() => busy = true);
                          try {
                            final chosen = safeIndices.toList()..sort();
                            final products = chosen
                                .map(
                                  (idx) => segment.products[idx].toProduct(
                                    ownerUid: ownerUid,
                                    store: store,
                                    sortOrder: idx,
                                  ),
                                )
                                .toList();
                            final count = await gateway.publishProductsBatch(
                              ownerUid: ownerUid,
                              storeProfile: store,
                              products: products,
                            );
                            if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                            _showSnack(
                              '$count produto(s) publicados em ${store.name}!',
                            );
                          } on Object catch (e) {
                            _showSnack(
                              'Erro ao publicar lote: $e',
                              isError: true,
                            );
                          } finally {
                            if (sheetCtx.mounted) {
                              setSheetState(() => busy = false);
                            }
                          }
                        },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.publish_rounded),
                  label: Text(
                    busy
                        ? 'Publicando...'
                        : 'Publicar ${safeIndices.length} produto(s)',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
          );
        },
      ),
    );
  }

  void _openStoreManager(String ownerUid, StoreAccountProfile store) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StoreManagementPage(
          ownerUid: ownerUid,
          accountName: store.name,
          repository: _storeRepo,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final db = _db;
    final tokens = WizardThemeTokens.of(context);
    final hasAnySource =
        db != null ||
        widget.accountsStream != null ||
        widget.storeProfilesStream != null;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: tokens.sheetBg,
        appBar: AppBar(
          title: Text(
            'Usuários e Lojas',
            style: TextStyle(
              color: tokens.title,
              fontWeight: FontWeight.w800,
            ),
          ),
          backgroundColor: tokens.headerBg,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          actions: [
            if (hasAnySource)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: TextButton.icon(
                  onPressed: _openCreateStoreWizard,
                  icon: const Icon(Icons.add_business_rounded, size: 18),
                  label: const Text('Nova Loja'),
                ),
              ),
          ],
          bottom: TabBar(
            labelColor: tokens.brandGreen,
            unselectedLabelColor: tokens.muted,
            indicatorColor: tokens.brandGreen,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800),
            tabs: const [
              Tab(text: 'Usuários'),
              Tab(text: 'Lojas Cadastradas'),
            ],
          ),
        ),
        floatingActionButton: hasAnySource
            ? FloatingActionButton.extended(
                onPressed: _openCreateStoreWizard,
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_business_rounded),
                label: const Text(
                  'Nova Loja',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              )
            : null,
        body: !hasAnySource
            ? const Center(child: Text('Firebase não inicializado.'))
            : Column(
                children: [
                  Container(
                    color: tokens.headerBg,
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: TextField(
                      onChanged: (v) =>
                          setState(() => _search = v.trim().toLowerCase()),
                      decoration: wizardInputDecoration(
                        context,
                        label: 'Filtrar por nome, e-mail, bairro ou CEP...',
                        prefixIcon: const Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                  Expanded(
                    child: StreamBuilder<List<ManagedAccount>>(
                      stream: _accountsStream,
                      builder: (context, accountsSnap) {
                        return StreamBuilder<Map<String, StoreAccountProfile>>(
                          stream: _storesStream,
                          builder: (context, storesSnap) {
                            return StreamBuilder<List<Product>>(
                              stream: _productsStream,
                              builder: (context, productsSnap) {
                                return TabBarView(
                                  children: [
                                    _buildUsersTab(accountsSnap, tokens),
                                    _buildStoresTab(
                                      accountsSnap,
                                      storesSnap,
                                      productsSnap,
                                      tokens,
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildUsersTab(
    AsyncSnapshot<List<ManagedAccount>> snapshot,
    WizardThemeTokens tokens,
  ) {
    if (snapshot.hasError) {
      return Center(
        child: Text('Erro ao listar usuários: ${snapshot.error}'),
      );
    }
    if (!snapshot.hasData &&
        snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    final accounts =
        (snapshot.data ?? const <ManagedAccount>[]).where((a) {
          if (_search.isEmpty) return true;
          return a.displayName.toLowerCase().contains(_search) ||
              a.email.toLowerCase().contains(_search) ||
              a.role.toLowerCase().contains(_search);
        }).toList()..sort(
          (a, b) => a.displayName.toLowerCase().compareTo(
            b.displayName.toLowerCase(),
          ),
        );

    if (accounts.isEmpty) {
      return const Center(child: Text('Nenhum usuário encontrado.'));
    }

    return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
          itemCount: accounts.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final acc = accounts[index];
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: tokens.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: tokens.border),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: tokens.softGreenBg,
                    child: Icon(
                      acc.role == 'admin'
                          ? Icons.shield_outlined
                          : (acc.role == 'advertiser'
                              ? Icons.storefront_rounded
                              : (acc.role == 'sponsor'
                                  ? Icons.workspace_premium_outlined
                                  : Icons.person_outline_rounded)),
                      color: tokens.brandGreen,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          acc.displayName.isEmpty
                              ? 'Sem nome'
                              : acc.displayName,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: tokens.title,
                          ),
                        ),
                        Text(
                          acc.email,
                          style: TextStyle(fontSize: 12, color: tokens.muted),
                        ),
                      ],
                    ),
                  ),
                  if (_provisioning != null && acc.email.trim().isNotEmpty)
                    IconButton(
                      tooltip: 'Configurar acesso / senha',
                      onPressed: () => _openStoreAccessDialog(
                        ownerUid: acc.uid,
                        store: StoreAccountProfile(
                          name: acc.displayName.isEmpty
                              ? acc.email
                              : acc.displayName,
                        ),
                        account: acc,
                      ),
                      icon: Icon(
                        Icons.vpn_key_outlined,
                        size: 19,
                        color: tokens.brandGreen,
                      ),
                    ),
                  DropdownButton<String>(
                    value: {
                          'customer',
                          'advertiser',
                          'sponsor',
                          'admin',
                        }.contains(acc.role)
                        ? acc.role
                        : 'customer',
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(
                        value: 'customer',
                        child: Text('Cliente'),
                      ),
                      DropdownMenuItem(
                        value: 'advertiser',
                        child: Text('Lojista'),
                      ),
                      DropdownMenuItem(
                        value: 'sponsor',
                        child: Text('Patrocinador'),
                      ),
                      DropdownMenuItem(value: 'admin', child: Text('Admin')),
                    ],
                    onChanged: (nextRole) {
                      if (nextRole != null) _updateUserRole(acc, nextRole);
                    },
                  ),
                ],
              ),
            );
          },
        );
  }

  Widget _buildStoresTab(
    AsyncSnapshot<List<ManagedAccount>> accountsSnap,
    AsyncSnapshot<Map<String, StoreAccountProfile>> snapshot,
    AsyncSnapshot<List<Product>> productsSnap,
    WizardThemeTokens tokens,
  ) {
    final accountsByUid = <String, ManagedAccount>{
      for (final acc in accountsSnap.data ?? const <ManagedAccount>[])
        acc.uid: acc,
    };
    final countsByUid = <String, int>{};
    for (final p in productsSnap.data ?? const <Product>[]) {
      if (p.ownerUid.trim().isNotEmpty) {
        countsByUid[p.ownerUid] = (countsByUid[p.ownerUid] ?? 0) + 1;
      }
    }
    if (!snapshot.hasData &&
        snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    final entries =
        (snapshot.data ?? const <String, StoreAccountProfile>{}).entries.where((
          e,
        ) {
          if (_search.isEmpty) return true;
          final email = accountsByUid[e.key]?.email.toLowerCase() ?? '';
          return e.value.name.toLowerCase().contains(_search) ||
              e.value.city.toLowerCase().contains(_search) ||
              e.value.neighborhood.toLowerCase().contains(_search) ||
              e.value.postalCode.toLowerCase().contains(_search) ||
              email.contains(_search);
                        })
                        .toList()
                      ..sort(
                        (a, b) => a.value.name.toLowerCase().compareTo(
                          b.value.name.toLowerCase(),
                        ),
                      );

    final existingEmails = accountsByUid.values
        .map((a) => a.email.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toSet();
    final existingStoreNames = (snapshot.data ?? const <String, StoreAccountProfile>{})
        .values
        .map((s) => s.name.trim().toLowerCase())
        .where((n) => n.isNotEmpty)
        .toSet();
    final pendingCampaignStores = AdminCampaignStoreTemplates
        .conscienciaNegraStores
        .where(
          (tpl) =>
              !existingEmails.contains(tpl.email.toLowerCase()) &&
              !existingStoreNames.contains(tpl.profile.name.toLowerCase()),
        )
        .toList();

    Widget? campaignStoresBanner;
    if (pendingCampaignStores.isNotEmpty && _provisioning != null) {
      campaignStoresBanner = Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: tokens.softGreenBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: tokens.brandGreen.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.storefront_rounded,
                  color: tokens.brandGreen,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Lojas da Consciência Negra sem conta (${pendingCampaignStores.length})',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: tokens.title,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Crie contas e logins reais para ${pendingCampaignStores.map((e) => e.profile.name).join(', ')} (senha padrão: ${AdminCampaignStoreTemplates.campaignDefaultPassword}).',
              style: TextStyle(fontSize: 12, color: tokens.muted, height: 1.3),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _isProvisioningCampaignStores
                  ? null
                  : () => _provisionCuratedCampaignStores(pendingCampaignStores),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
              ),
              icon: _isProvisioningCampaignStores
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.vpn_key_rounded, size: 17),
              label: Text(
                _isProvisioningCampaignStores
                    ? 'Criando contas e logins...'
                    : 'Criar contas e logins (${pendingCampaignStores.length})',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      );
    }

    if (entries.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
        children: [
          ?campaignStoresBanner,
          const SizedBox(height: 40),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Nenhuma loja encontrada.',
                  style: TextStyle(color: tokens.muted),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _openCreateStoreWizard,
                  icon: const Icon(Icons.add_business_rounded),
                  label: const Text('Criar primeira loja'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
      itemCount: entries.length + (campaignStoresBanner != null ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (campaignStoresBanner != null && index == 0) {
          return campaignStoresBanner;
        }
        final entry = entries[campaignStoresBanner != null ? index - 1 : index];
                    final ownerUid = entry.key;
                    final store = entry.value;
                    final account = accountsByUid[ownerUid];
                    final productCount = countsByUid[ownerUid] ?? 0;
                    final locationLine = [
                      if (store.address.trim().isNotEmpty) store.address.trim(),
                      if (store.neighborhood.trim().isNotEmpty)
                        store.neighborhood.trim(),
                      if (store.city.trim().isNotEmpty) store.city.trim(),
                      if (store.postalCode.trim().isNotEmpty)
                        'CEP ${store.postalCode.trim()}',
                    ].join(' · ');

                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: tokens.cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: tokens.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              AdaptiveLogoBox(
                                imageUrl: store.logoUrl,
                                size: 48,
                                borderRadius: 12,
                                borderColor: tokens.border,
                                fallbackIcon: Icons.storefront_rounded,
                                fallbackIconColor: tokens.brandGreen,
                                fallbackBackgroundColor: tokens.softGreenBg,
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
                                            store.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: tokens.title,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: tokens.softGreenBg,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          child: Text(
                                            '$productCount prod.',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: tokens.brandGreen,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (locationLine.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        locationLine,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: tokens.muted,
                                        ),
                                      ),
                                    ],
                                    if (account != null &&
                                        account.email.trim().isNotEmpty) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        'Login: ${account.email}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: tokens.brandGreen,
                                        ),
                                      ),
                                    ] else ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        'Sem login vinculado — toque em "Acesso (E-mail/Senha)"',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.amber.shade700,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => _openStoreAccessDialog(
                                  ownerUid: ownerUid,
                                  store: store,
                                  account: account,
                                ),
                                icon: const Icon(
                                  Icons.vpn_key_outlined,
                                  size: 16,
                                ),
                                label: const Text('Acesso (E-mail/Senha)'),
                                style: OutlinedButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  side: BorderSide(color: tokens.border),
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _openBatchProductsSheet(
                                  ownerUid: ownerUid,
                                  store: store,
                                ),
                                icon: const Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 16,
                                ),
                                label: const Text('Gerar produtos'),
                                style: OutlinedButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  side: BorderSide(color: tokens.border),
                                ),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () =>
                                    _openStoreManager(ownerUid, store),
                                icon: const Icon(
                                  Icons.inventory_2_outlined,
                                  size: 16,
                                ),
                                label: const Text('Gerenciar loja'),
                                style: FilledButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  backgroundColor: tokens.softGreenBg,
                                  foregroundColor: tokens.brandGreen,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
  }
}
