import 'package:cloud_firestore/cloud_firestore.dart';

class ConsentService {
  static const termsVersion = '1.0';
  static const privacyVersion = '1.0';

  static DocumentReference<Map<String, dynamic>> _acceptanceRef(String uid) {
    return FirebaseFirestore.instance
        .collection('consents')
        .doc(uid)
        .collection('acceptances')
        .doc();
  }

  static Map<String, dynamic> _acceptanceData({
    required String uid,
    required String role,
  }) {
    if (role != 'worker' && role != 'employer') {
      throw ArgumentError.value(role, 'role', 'Ruolo non supportato');
    }
    return {
      'userId': uid,
      'role': role,
      'termsVersion': termsVersion,
      'privacyVersion': privacyVersion,
      'acceptedAt': FieldValue.serverTimestamp(),
    };
  }

  static void addToBatch(
    WriteBatch batch, {
    required String uid,
    required String role,
  }) {
    batch.set(
      _acceptanceRef(uid),
      _acceptanceData(uid: uid, role: role),
    );
  }

  static void addToTransaction(
    Transaction transaction, {
    required String uid,
    required String role,
  }) {
    transaction.set(
      _acceptanceRef(uid),
      _acceptanceData(uid: uid, role: role),
    );
  }
}
