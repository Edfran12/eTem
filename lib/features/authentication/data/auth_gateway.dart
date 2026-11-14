import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

enum AccountType {
  customer('customer', 'Cliente'),
  advertiser('advertiser', 'Lojista / anunciante');

  const AccountType(this.role, this.label);

  final String role;
  final String label;
}

class AuthenticatedUser {
  const AuthenticatedUser({
    required this.uid,
    required this.email,
    required this.displayName,
  });

  final String uid;
  final String email;
  final String displayName;
}

class ManagedAccount {
  const ManagedAccount({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.role,
  });

  final String uid;
  final String email;
  final String displayName;
  final String role;
}

abstract interface class AuthGateway {
  String? get currentUid;

  Stream<AuthenticatedUser?> get authStateChanges;

  Future<AuthenticatedUser> signIn({
    required String email,
    required String password,
  });

  Future<AuthenticatedUser> register({
    required String name,
    required String email,
    required String password,
    required AccountType accountType,
  });

  Future<String> roleFor(String uid);

  Future<List<ManagedAccount>> listAdvertisers();

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();
}

class FirebaseAuthGateway implements AuthGateway {
  FirebaseAuthGateway({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  static final instance = FirebaseAuthGateway();

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  Future<void>? _profileCreationInProgress;

  @override
  String? get currentUid => _auth.currentUser?.uid;

  AuthenticatedUser _mapUser(User user) => AuthenticatedUser(
    uid: user.uid,
    email: user.email ?? '',
    displayName: user.displayName ?? '',
  );

  @override
  Stream<AuthenticatedUser?> get authStateChanges => _auth
      .authStateChanges()
      .map((user) => user == null ? null : _mapUser(user));

  @override
  Future<AuthenticatedUser> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) throw StateError('O Firebase não retornou o usuário.');
    return _mapUser(user);
  }

  @override
  Future<AuthenticatedUser> register({
    required String name,
    required String email,
    required String password,
    required AccountType accountType,
  }) async {
    final profileCreated = Completer<void>();
    final profileCreation = profileCreated.future;
    _profileCreationInProgress = profileCreation;
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) throw StateError('O Firebase não retornou o usuário.');

      final displayName = name.trim();
      try {
        await user.updateDisplayName(displayName);
        await user.reload();
        await _firestore.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'email': user.email,
          'displayName': displayName,
          'role': accountType.role,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } on Object catch (error, stackTrace) {
        try {
          await user.delete();
        } on Object catch (cleanupError) {
          throw StateError(
            'O perfil não foi criado e não foi possível remover a conta '
            '${user.uid} automaticamente. Erro original: $error. '
            'Erro ao remover a conta: $cleanupError.',
          );
        }
        Error.throwWithStackTrace(error, stackTrace);
      }

      final refreshedUser = _auth.currentUser;
      if (refreshedUser == null) {
        throw StateError('A conta foi criada, mas a sessão não está ativa.');
      }
      return _mapUser(refreshedUser);
    } finally {
      if (identical(_profileCreationInProgress, profileCreation)) {
        _profileCreationInProgress = null;
      }
      profileCreated.complete();
    }
  }

  @override
  Future<String> roleFor(String uid) async {
    // Auth state can emit before the Firestore profile write completes.
    final profileCreation = _profileCreationInProgress;
    if (profileCreation != null) await profileCreation;

    final snapshot = await _firestore.collection('users').doc(uid).get();
    if (!snapshot.exists) {
      throw StateError('O perfil desta conta não foi encontrado.');
    }
    final role = snapshot.data()?['role'];
    if (role is! String ||
        !{'admin', 'customer', 'advertiser'}.contains(role)) {
      throw StateError('O perfil desta conta tem um papel inválido.');
    }
    return role;
  }

  @override
  Future<List<ManagedAccount>> listAdvertisers() async {
    final snapshot = await _firestore
        .collection('users')
        .where('role', isEqualTo: 'advertiser')
        .get();
    final accounts =
        snapshot.docs.map((document) {
          final data = document.data();
          return ManagedAccount(
            uid: document.id,
            email: data['email'] as String? ?? '',
            displayName: data['displayName'] as String? ?? '',
            role: data['role'] as String? ?? 'advertiser',
          );
        }).toList()..sort(
          (first, second) => first.displayName.toLowerCase().compareTo(
            second.displayName.toLowerCase(),
          ),
        );
    final currentUser = _auth.currentUser;
    if (currentUser != null &&
        accounts.every((account) => account.uid != currentUser.uid)) {
      final profile = await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .get();
      if (profile.data()?['role'] == 'admin') {
        accounts.insert(
          0,
          ManagedAccount(
            uid: currentUser.uid,
            email: currentUser.email ?? '',
            displayName: currentUser.displayName ?? 'Admin',
            role: 'admin',
          ),
        );
      }
    }
    return accounts;
  }

  @override
  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  @override
  Future<void> signOut() => _auth.signOut();
}

String authenticationErrorMessage(Object error) {
  if (error is FirebaseAuthException) {
    return switch (error.code) {
      'invalid-email' => 'O e-mail informado é inválido.',
      'user-disabled' => 'Esta conta foi desativada.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'E-mail ou senha incorretos.',
      'email-already-in-use' => 'Já existe uma conta com este e-mail.',
      'weak-password' => 'A senha precisa ter pelo menos 6 caracteres.',
      'operation-not-allowed' =>
        'Ative o login por e-mail e senha no Firebase Authentication.',
      'network-request-failed' =>
        'Falha de conexão. Verifique sua internet e tente novamente.',
      'too-many-requests' =>
        'Muitas tentativas. Aguarde um pouco e tente novamente.',
      _ => 'Não foi possível autenticar: ${error.message ?? error.code}',
    };
  }
  return 'Não foi possível concluir a operação: $error';
}
