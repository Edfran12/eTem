import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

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
    this.photoUrl = '',
  });

  final String uid;
  final String email;
  final String displayName;
  final String photoUrl;

  AuthenticatedUser copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? photoUrl,
  }) {
    return AuthenticatedUser(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }
}

/// Notificador reativo para refletir imediatamente alterações de nome/foto do
/// perfil sem precisar reiniciar a sessão do Firebase Auth.
abstract final class UserProfileSync {
  static final ValueNotifier<AuthenticatedUser?> notifier =
      ValueNotifier<AuthenticatedUser?>(null);

  static AuthenticatedUser? resolve(AuthenticatedUser? base) {
    final override = notifier.value;
    if (override == null) return base;
    if (base == null || override.uid == base.uid) return override;
    return base;
  }

  static void clear() {
    notifier.value = null;
  }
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

  Future<AuthenticatedUser> updateProfile({
    String? displayName,
    String? photoUrl,
  });

  Future<String> profilePhotoUrlFor(String uid);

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
  bool _suppressAuthEmissions = false;

  @override
  String? get currentUid => _auth.currentUser?.uid;

  AuthenticatedUser _mapUser(User user) => AuthenticatedUser(
    uid: user.uid,
    email: user.email ?? '',
    displayName: user.displayName ?? '',
    photoUrl: user.photoURL ?? '',
  );

  @override
  Stream<AuthenticatedUser?> get authStateChanges => _auth
      .userChanges()
      .where((_) => !_suppressAuthEmissions)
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
    var mapped = _mapUser(user);
    if (mapped.displayName.trim().isEmpty) {
      try {
        final snapshot = await _firestore
            .collection('users')
            .doc(user.uid)
            .get();
        final fsName = (snapshot.data()?['displayName'] as String? ?? '')
            .trim();
        final fsPhoto = (snapshot.data()?['photoUrl'] as String? ?? '').trim();
        if (fsName.isNotEmpty) {
          await user.updateDisplayName(fsName);
          await user.reload();
          mapped = mapped.copyWith(
            displayName: fsName,
            photoUrl: fsPhoto.isNotEmpty ? fsPhoto : mapped.photoUrl,
          );
          UserProfileSync.notifier.value = mapped;
        }
      } catch (_) {}
    }
    return mapped;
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
    _suppressAuthEmissions = true;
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

      final createdUser = AuthenticatedUser(
        uid: user.uid,
        email: user.email ?? email.trim(),
        displayName: displayName,
        photoUrl: user.photoURL ?? '',
      );

      // Encerra a sessão automática do cadastro para direcionar o usuário ao login.
      await _auth.signOut();
      UserProfileSync.clear();
      return createdUser;
    } finally {
      _suppressAuthEmissions = false;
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
    final data = snapshot.data();
    final role = data?['role'];
    if (role is! String ||
        !{'admin', 'customer', 'advertiser', 'sponsor'}.contains(role)) {
      throw StateError('O perfil desta conta tem um papel inválido.');
    }

    // Garante que o nome salvo no cadastro prevaleça mesmo se o token inicial
    // do Firebase Auth ainda estiver sem displayName.
    final currentUser = _auth.currentUser;
    final fsDisplayName = (data?['displayName'] as String? ?? '').trim();
    final fsPhotoUrl = (data?['photoUrl'] as String? ?? '').trim();
    if (currentUser != null && currentUser.uid == uid) {
      final authName = (currentUser.displayName ?? '').trim();
      final effectiveName = fsDisplayName.isNotEmpty ? fsDisplayName : authName;
      if (effectiveName.isNotEmpty) {
        UserProfileSync.notifier.value = AuthenticatedUser(
          uid: currentUser.uid,
          email: currentUser.email ?? (data?['email'] as String? ?? ''),
          displayName: effectiveName,
          photoUrl: fsPhotoUrl.isNotEmpty
              ? fsPhotoUrl
              : (currentUser.photoURL ?? ''),
        );
        if (authName.isEmpty && fsDisplayName.isNotEmpty) {
          unawaited(currentUser.updateDisplayName(fsDisplayName));
        }
      }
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
  Future<AuthenticatedUser> updateProfile({
    String? displayName,
    String? photoUrl,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Nenhuma conta autenticada para atualizar.');
    }

    final trimmedName = displayName?.trim();
    final trimmedPhoto = photoUrl?.trim();

    if (trimmedName != null && trimmedName.isNotEmpty) {
      await user.updateDisplayName(trimmedName);
    }
    if (trimmedPhoto != null) {
      await user.updatePhotoURL(trimmedPhoto.isEmpty ? null : trimmedPhoto);
    }

    final updates = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (trimmedName != null && trimmedName.isNotEmpty) {
      updates['displayName'] = trimmedName;
    }
    if (trimmedPhoto != null) {
      updates['photoUrl'] = trimmedPhoto;
    }
    try {
      await _firestore.collection('users').doc(user.uid).update(updates);
    } catch (_) {
      // Ignora caso o documento ainda não possua metadados para merge simples.
    }

    try {
      await user.reload();
    } catch (_) {}

    final refreshed = _auth.currentUser ?? user;
    final updated = AuthenticatedUser(
      uid: refreshed.uid,
      email: refreshed.email ?? user.email ?? '',
      displayName: (trimmedName != null && trimmedName.isNotEmpty)
          ? trimmedName
          : (refreshed.displayName ?? ''),
      photoUrl: trimmedPhoto ?? (refreshed.photoURL ?? ''),
    );
    UserProfileSync.notifier.value = updated;
    return updated;
  }

  @override
  Future<String> profilePhotoUrlFor(String uid) async {
    final current = _auth.currentUser;
    if (current != null &&
        current.uid == uid &&
        (current.photoURL ?? '').trim().isNotEmpty) {
      return current.photoURL!.trim();
    }
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      final raw = doc.data()?['photoUrl'];
      if (raw is String && raw.trim().isNotEmpty) {
        return raw.trim();
      }
    } catch (_) {}
    return '';
  }

  @override
  Future<void> signOut() async {
    UserProfileSync.clear();
    await _auth.signOut();
  }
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
