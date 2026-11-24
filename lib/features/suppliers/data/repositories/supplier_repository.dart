import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../domain/entities/supplier.dart';

abstract interface class SupplierDataSource {
  Stream<List<Supplier>> watchSuppliers({bool activeOnly = false});

  Future<void> saveSupplier(Supplier supplier);

  Future<void> toggleSupplierActive(String supplierId, bool isActive);

  Future<void> deleteSupplier(String supplierId);
}

class SupplierRepository implements SupplierDataSource {
  SupplierRepository({FirebaseFirestore? firestore}) : _customFirestore = firestore;

  static const _collection = 'suppliers';
  final FirebaseFirestore? _customFirestore;

  FirebaseFirestore? get _db {
    if (_customFirestore != null) return _customFirestore;
    if (Firebase.apps.isEmpty) return null;
    return FirebaseFirestore.instance;
  }

  /// Fornecedores de demonstração exibidos quando o ambiente ainda não possui
  /// conexão Firebase ativa ou registros próprios cadastrados.
  static const List<Supplier> demoSuppliers = [
    Supplier(
      id: 'demo-distribuidora-norte',
      name: 'Distribuidora Norte Atacado',
      segment: 'Moda, Calçados & Acessórios',
      headline:
          'Abastecimento ágil para lojistas regionais com curadoria sazonal.',
      description:
          'Fornecedora especializada em coleções urbanas e esportivas para lojas locais, com reposição semanal e atendimento consultivo.',
      institutionalStory:
          'Fundada em 2016 no polo comercial da região, a Distribuidora Norte nasceu com o propósito de aproximar grandes marcas e fábricas nacionais do varejo local. Hoje atende mais de 180 lojistas com centro de distribuição próprio, controle rigoroso de qualidade e entrega programada em até 48 horas.',
      foundedYear: '2016',
      primaryColorValue: 0xFF15B976,
      secondaryColorValue: 0xFF073B3A,
      phone: '(75) 3221-4400',
      whatsapp: '5575999001122',
      email: 'comercial@distribuidoranorte.com.br',
      websiteUrl: 'https://etem.app/fornecedores/distribuidora-norte',
      postalCode: '44001-130',
      address: 'Av. José Falcão da Silva, 820',
      neighborhood: 'Centro',
      city: 'Feira de Santana',
      state: 'BA',
      latitude: -12.2669,
      longitude: -38.9667,
      minimumOrder: 'R\$ 450,00',
      deliveryTimeLabel: 'Entrega em 24h a 48h',
      operatingHours: 'Seg à Sex · 08:00 às 18:00',
      servedCategories: ['Moda', 'Calçados', 'Esportes', 'Acessórios'],
      differentials: [
        'Pronta entrega regional em até 48h',
        'Grade flexível para lojistas e parceiros',
        'Suporte pós-venda e troca garantida',
      ],
      videos: [
        SupplierVideo(
          id: 'vid-norte-1',
          title: 'Conheça nosso Centro de Distribuição',
          description:
              'Veja como funciona a separação automatizada de pedidos e controle de qualidade antes do envio para sua loja.',
          videoUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
          durationLabel: '02:35',
          sourceType: SupplierVideoSource.externalLink,
        ),
      ],
      milestones: [
        SupplierMilestone(
          year: '2016',
          title: 'Início das operações',
          description:
              'Primeiro galpão no Centro atendendo 15 lojas parceiras da região.',
        ),
        SupplierMilestone(
          year: '2020',
          title: 'Expansão logística',
          description:
              'Ampliação da frota própria e catálogo multissetorial com entregas expressas.',
        ),
        SupplierMilestone(
          year: '2025',
          title: 'Integração digital eTem',
          description:
              'Canal direto para lojistas acompanharem lançamentos e condições especiais.',
        ),
      ],
      leaders: [
        SupplierLeader(
          name: 'Marcos Vinícius Almeida',
          role: 'Diretor Comercial',
          department: 'Atacado & Expansão',
          bio: '14 anos conectando indústrias de calçados ao comércio local.',
          phone: '(75) 99900-1122',
          email: 'marcos@distribuidoranorte.com.br',
        ),
        SupplierLeader(
          name: 'Carla Menezes Santos',
          role: 'Gerente de Relacionamento',
          department: 'Atendimento ao Lojista',
          bio: 'Responsável por crédito, trocas e campanhas sazonais.',
          phone: '(75) 99911-3344',
          email: 'carla@distribuidoranorte.com.br',
        ),
      ],
      displayOrder: 0,
    ),
  ];

  @override
  Stream<List<Supplier>> watchSuppliers({bool activeOnly = false}) {
    final db = _db;
    if (db == null) {
      return Stream.value(
        demoSuppliers.where((s) => !activeOnly || s.isActive).toList(),
      );
    }

    return db.collection(_collection).orderBy('displayOrder').snapshots().map((
      snapshot,
    ) {
      final list = snapshot.docs
          .map((doc) => Supplier.fromMap(doc.id, doc.data()))
          .where((supplier) => !activeOnly || supplier.isActive)
          .toList()
        ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
      return list;
    });
  }

  @override
  Future<void> saveSupplier(Supplier supplier) async {
    final db = _db;
    if (db == null) {
      throw StateError('Firebase não inicializado para salvar fornecedor.');
    }
    final collection = db.collection(_collection);
    final ref = supplier.id.trim().isEmpty
        ? collection.doc()
        : collection.doc(supplier.id.trim());
    final nextSupplier = supplier.id.trim().isEmpty
        ? supplier.copyWith(id: ref.id)
        : supplier;
    await ref.set({
      ...nextSupplier.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
      if (supplier.id.trim().isEmpty) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> toggleSupplierActive(String supplierId, bool isActive) async {
    final db = _db;
    if (db == null) return;
    await db.collection(_collection).doc(supplierId).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteSupplier(String supplierId) async {
    final db = _db;
    if (db == null) return;
    await db.collection(_collection).doc(supplierId).delete();
  }
}
