import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/adaptive_logo_box.dart';
import '../../../../core/widgets/step_wizard_sheet.dart';
import '../../data/repositories/supplier_repository.dart';
import '../../domain/entities/supplier.dart';
import '../widgets/supplier_wizard_sheet.dart';
import 'supplier_profile_page.dart';

/// Tela administrativa para cadastrar em etapas, visualizar e gerenciar **Fornecedores**.
class AdminSuppliersPage extends StatefulWidget {
  const AdminSuppliersPage({
    this.repository,
    this.urlLauncher,
    super.key,
  });

  final SupplierDataSource? repository;
  final Future<bool> Function(Uri uri)? urlLauncher;

  @override
  State<AdminSuppliersPage> createState() => _AdminSuppliersPageState();
}

class _AdminSuppliersPageState extends State<AdminSuppliersPage> {
  late final SupplierDataSource _repo;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SupplierRepository();
  }

  Future<void> _openWizard([Supplier? existing]) async {
    final saved = await SupplierWizardSheet.show(context, existing: existing);
    if (saved == null) return;
    try {
      await _repo.saveSupplier(saved);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Fornecedor salvo com sucesso.'),
            backgroundColor: AppColors.darkTeal,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao salvar fornecedor: $error'),
            backgroundColor: const Color(0xFFE11D48),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    return Scaffold(
      backgroundColor: tokens.sheetBg,
      appBar: AppBar(
        title: Text(
          'Gestão de Fornecedores',
          style: TextStyle(color: tokens.title, fontWeight: FontWeight.w800),
        ),
        backgroundColor: tokens.headerBg,
        foregroundColor: tokens.title,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: tokens.border),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openWizard(),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Novo fornecedor',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: StreamBuilder<List<Supplier>>(
        stream: _repo.watchSuppliers(),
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
          final suppliers = snapshot.data ?? const [];
          if (suppliers.isEmpty) {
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
                        color: tokens.softGreenBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.factory_outlined,
                        size: 34,
                        color: tokens.brandGreen,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Nenhum fornecedor cadastrado',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: tokens.title,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Cadastre fornecedores com vídeos, história institucional e responsáveis.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: tokens.muted),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: suppliers.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final supplier = suppliers[index];
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tokens.cardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: supplier.isActive
                        ? tokens.brandGreen.withValues(alpha: 0.45)
                        : tokens.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AdaptiveLogoBox(
                          imageUrl: supplier.logoUrl,
                          size: 52,
                          borderRadius: 12,
                          borderColor: tokens.border,
                          fallbackIcon: Icons.factory_outlined,
                          fallbackIconColor: tokens.brandGreen,
                          fallbackBackgroundColor: tokens.softGreenBg,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                supplier.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.title,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                [
                                  supplier.segment,
                                  supplier.formattedLocation,
                                ].where((e) => e.isNotEmpty).join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: tokens.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value: supplier.isActive,
                          activeTrackColor: AppColors.primaryGreen,
                          onChanged: (v) =>
                              _repo.toggleSupplierActive(supplier.id, v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${supplier.videos.length} vídeo(s) · ${supplier.milestones.length} marco(s) · ${supplier.leaders.length} responsável(is)',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: tokens.muted,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Visualizar perfil',
                          icon: Icon(
                            Icons.visibility_outlined,
                            color: tokens.brandGreen,
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => SupplierProfilePage(
                                  supplier: supplier,
                                  onEditSupplier: () {
                                    Navigator.of(context).pop();
                                    _openWizard(supplier);
                                  },
                                  urlLauncher: widget.urlLauncher,
                                ),
                              ),
                            );
                          },
                        ),
                        IconButton(
                          tooltip: 'Editar fornecedor',
                          icon: Icon(Icons.edit_outlined, color: tokens.title),
                          onPressed: () => _openWizard(supplier),
                        ),
                        IconButton(
                          tooltip: 'Excluir fornecedor',
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: Color(0xFFE11D48),
                          ),
                          onPressed: () => _repo.deleteSupplier(supplier.id),
                        ),
                      ],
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
