import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:r8ed/services/consent_service.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get authChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<User> _createAccount(String email, String password) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return cred.user!;
  }

  Map<String, dynamic> _userData({
    required String role,
    String? firstName,
    String? lastName,
  }) {
    return {
      'role': role,
      'first_name': firstName?.trim(),
      'last_name': lastName?.trim(),
      'created_at': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> _privateUserData({
    required String email,
    String? phone,
    DateTime? birthDate,
  }) {
    return {
      'email': email.trim(),
      'phone': phone?.trim(),
      'birth_date': birthDate == null ? null : Timestamp.fromDate(birthDate),
    };
  }

  Future<void> registerWorker({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phone,
    required DateTime birthDate,
  }) async {
    final user = await _createAccount(email, password);
    final uid = user.uid;
    final qr = _db.collection('qr_codes').doc().id;
    try {
      final batch = _db.batch();
      batch.set(
        _db.doc('users/$uid'),
        _userData(
          role: 'worker',
          firstName: firstName,
          lastName: lastName,
        ),
      );
      batch.set(
        _db.doc('private_users/$uid'),
        _privateUserData(email: email, phone: phone, birthDate: birthDate),
      );
      batch.set(_db.doc('workers/$uid'), {
        'first_name': firstName.trim(),
        'last_name': lastName.trim(),
        'qr_code': qr,
        'stars': 0.0,
        'created_at': FieldValue.serverTimestamp(),
      });
      batch.set(_db.doc('qr_codes/$qr'), {'worker_id': uid});
      ConsentService.addToBatch(batch, uid: uid, role: 'worker');
      await batch.commit();
    } catch (e) {
      await user.delete();
      rethrow;
    }
  }

  Future<void> registerEmployer({
    required String email,
    required String password,
    required String company,
    required String companyPhone,
    required String vatNumber,
    required String address,
    bool anonymous = false,
    String? firstName,
    String? lastName,
    String? phone,
    DateTime? birthDate,
  }) async {
    final vat = vatNumber.trim();
    final user = await _createAccount(email, password);
    final uid = user.uid;
    final personalQr = _db.collection('qr_codes').doc().id;
    final companyQr = _db.collection('qr_codes').doc().id;
    try {
      await _db.runTransaction((tx) async {
        final vatRef = _db.doc('vat_numbers/$vat');
        final vatSnap = await tx.get(vatRef);
        if (vatSnap.exists) {
          throw AuthException('Partita IVA già registrata');
        }
        tx.set(
          _db.doc('users/$uid'),
          _userData(
            role: 'employer',
            firstName: firstName,
            lastName: lastName,
          ),
        );
        tx.set(
          _db.doc('private_users/$uid'),
          _privateUserData(email: email, phone: phone, birthDate: birthDate),
        );
        tx.set(_db.doc('employers/$uid'), {
          'company': company.trim(),
          'company_phone': companyPhone.trim(),
          'vat_number': vat,
          'first_name': firstName?.trim() ?? '',
          'last_name': lastName?.trim() ?? '',
          'created_at': FieldValue.serverTimestamp(),
          'anonymous': anonymous,
          'partner': false,
          'trust_score': 0.0,
          'personal_qr_code': personalQr,
          'company_qr_code': companyQr,
          // Kept for compatibility with existing company QR references.
          'qr_code': companyQr,
        });
        tx.set(_db.doc('private_employers/$uid'), {
          'address': address.trim(),
        });
        tx.set(vatRef, {'employer_id': uid});
        tx.set(_db.doc('qr_codes/$personalQr'), {
          'employer_id': uid,
        });
        tx.set(_db.doc('qr_codes/$companyQr'), {
          'employer_id': uid,
        });
        ConsentService.addToTransaction(tx, uid: uid, role: 'employer');
      });
    } catch (e) {
      await user.delete();
      rethrow;
    }
  }

  Future<void> registerCustomer({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phone,
    required DateTime birthDate,
  }) async {
    final user = await _createAccount(email, password);
    try {
      final batch = _db.batch();
      batch.set(
        _db.doc('users/${user.uid}'),
        _userData(
          role: 'customer',
          firstName: firstName,
          lastName: lastName,
        ),
      );
      batch.set(
        _db.doc('private_users/${user.uid}'),
        _privateUserData(email: email, phone: phone, birthDate: birthDate),
      );
      await batch.commit();
    } catch (e) {
      await user.delete();
      rethrow;
    }
  }

  Future<void> registerAnonymousCustomer({
    required String firstName,
    required String lastName,
  }) async {
    final existingUser = _auth.currentUser;
    final user = existingUser ??
        (await _auth.signInAnonymously()).user;
    if (user == null) {
      throw AuthException('Impossibile creare il profilo cliente');
    }

    try {
      await _db.doc('users/${user.uid}').set({
        'role': 'customer',
        'first_name': firstName.trim(),
        'last_name': lastName.trim(),
        'created_at': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      await user.delete();
      rethrow;
    }
  }

  Future<String> login({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final role = await readRole(cred.user!.uid);
    if (role == null) {
      await _auth.signOut();
      throw AuthException('Profilo non trovato');
    }
    return role;
  }

  Future<String?> readRole(String uid) async {
    final snap = await _db.doc('users/$uid').get();
    if (!snap.exists) return null;
    return snap.data()!['role'] as String?;
  }

  Future<void> logout() => _auth.signOut();

  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  static String errorMessage(Object e) {
    if (e is AuthException) return e.message;
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'email-already-in-use':
          return 'Email già registrata';
        case 'invalid-email':
          return 'Email non valida';
        case 'weak-password':
          return 'Password troppo debole (minimo 6 caratteri)';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Email o password errate';
        case 'too-many-requests':
          return 'Troppi tentativi, riprova più tardi';
        case 'network-request-failed':
          return 'Errore di rete';
        case 'operation-not-allowed':
        case 'admin-restricted-operation':
          return 'Registrazione anonima disabilitata su Firebase';
      }
    }
    if (e is FirebaseException) {
      switch (e.code) {
        case 'permission-denied':
          return 'Permesso negato da Firebase. Verifica le regole Firestore';
        case 'unavailable':
          return 'Servizio Firebase non disponibile. Riprova';
      }
    }
    return 'Errore imprevisto';
  }
}
