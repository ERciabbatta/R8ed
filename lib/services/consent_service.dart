import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class ConsentService {
  static const termsVersion = '1.0';
  static const privacyVersion = '1.0';

  static Future<bool> record({required String role}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;

    try {
      await FirebaseFirestore.instance
          .collection('consents')
          .doc(uid)
          .collection('acceptances')
          .add({
        'userId': uid,
        'role': role,
        'termsVersion': termsVersion,
        'privacyVersion': privacyVersion,
        'acceptedAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      debugPrint('errore salvataggio consenso: $e');
      return false;
    }
  }
}