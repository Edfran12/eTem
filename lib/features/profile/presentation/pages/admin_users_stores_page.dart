import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../authentication/data/auth_gateway.dart';
import '../../data/repositories/store_repository.dart';
import '../../domain/entities/store_account_profile.dart';

class AdminUsersStoresPage extends StatefulWidget {
  const AdminUsersStoresPage({this.firestore, super.key});

  final FirebaseFirestore? firestore;

  @override
  State<AdminUsersStoresPage> createState() => _AdminUsersStoresPageState();
}

class _AdminUsersStoresPageState extends State<AdminUsersStoresPage> {
  String _search = '';

  FirebaseFirestore? get _db {
    if (widget.firestore != null) return widget.firestore;
    if (Firebase.apps.isEmpty) return null;
    return FirebaseFirestore.instance;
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
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Papel atualizado para $newRole.'),
          backgroundColor: AppColors.darkTeal,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = _db;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          title: const Text(
            'Usuários e Lojas',
            style: TextStyle(
              color: AppColors.darkTeal,
              fontWeight: FontWeight.w800,
            ),
          ),
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          bottom: const TabBar(
            labelColor: AppColors.primaryGreen,
            unselectedLabelColor: Color(0xFF64748B),
            indicatorColor: AppColors.primaryGreen,
            labelStyle: TextStyle(fontWeight: FontWeight.w800),
            tabs: [
              Tab(text: 'Usuários'),
              Tab(text: 'Lojas Cadastradas'),
            ],
          ),
        ),
        body: db == null
            ? const Center(child: Text('Firebase não inicializado.'))
            : Column(
                children: [
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: TextField(
                      onChanged: (v) =>
                          setState(() => _search = v.trim().toLowerCase()),
                      decoration: InputDecoration(
                        hintText: 'Filtrar por nome, e-mail ou cidade...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Color(0xFFE2E8F0),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [_buildUsersTab(db), _buildStoresTab(db)],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildUsersTab(FirebaseFirestore db) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.collection('users').snapshots(),
      builder: (context, snapshot) {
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
            (snapshot.data?.docs ?? const []).map((doc) {
              final d = doc.data();
              return ManagedAccount(
                uid: doc.id,
                email: d['email'] as String? ?? '',
                displayName: d['displayName'] as String? ?? '',
                role: d['role'] as String? ?? 'customer',
              );
            }).where((a) {
              if (_search.isEmpty) return true;
              return a.displayName.toLowerCase().contains(_search) ||
                  a.email.toLowerCase().contains(_search) ||
                  a.role.toLowerCase().contains(_search);
            }).toList()
              ..sort(
                (a, b) => a.displayName.toLowerCase().compareTo(
                  b.displayName.toLowerCase(),
                ),
              );

        if (accounts.isEmpty) {
          return const Center(child: Text('Nenhum usuário encontrado.'));
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: accounts.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final acc = accounts[index];
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: const Color(0xFFE6F7F0),
                    child: Icon(
                      acc.role == 'admin'
                          ? Icons.shield_outlined
                          : (acc.role == 'advertiser'
                              ? Icons.storefront_rounded
                              : Icons.person_outline_rounded),
                      color: AppColors.primaryGreen,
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
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.darkTeal,
                          ),
                        ),
                        Text(
                          acc.email,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  DropdownButton<String>(
                    value: {'customer', 'advertiser', 'admin'}.contains(acc.role)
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
      },
    );
  }

  Widget _buildStoresTab(FirebaseFirestore db) {
    return StreamBuilder<Map<String, StoreAccountProfile>>(
      stream: StoreRepository(firestore: db).watchStoreProfiles(),
      builder: (context, snapshot) {
        if (!snapshot.hasData &&
            snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final entries =
            (snapshot.data ?? const <String, StoreAccountProfile>{}).entries
                .where((e) {
                  if (_search.isEmpty) return true;
                  return e.value.name.toLowerCase().contains(_search) ||
                      e.value.city.toLowerCase().contains(_search) ||
                      e.value.neighborhood.toLowerCase().contains(_search);
                })
                .toList()
              ..sort((a, b) => a.value.name.compareTo(b.value.name));

        if (entries.isEmpty) {
          return const Center(child: Text('Nenhuma loja encontrada.'));
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: entries.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final entry = entries[index];
            final store = entry.value;
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: store.logoUrl.trim().isNotEmpty
                        ? Image.network(store.logoUrl, fit: BoxFit.contain)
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
                          store.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.darkTeal,
                          ),
                        ),
                        Text(
                          [
                            if (store.neighborhood.isNotEmpty) store.neighborhood,
                            if (store.city.isNotEmpty) store.city,
                            'UID: ${entry.key}',
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
