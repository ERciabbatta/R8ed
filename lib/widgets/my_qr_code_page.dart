import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';

class MyQrCodePage extends StatelessWidget {
  final String collection;
  final String title;
  final String codeField;
  final String targetField;
  final String targetType;
  final String? legacyCodeField;

  const MyQrCodePage({
    super.key,
    required this.collection,
    required this.title,
    this.codeField = 'qr_code',
    this.targetField = 'worker_id',
    this.targetType = 'worker',
    this.legacyCodeField,
  });

  static const _bg = Color(0xFFF4F5F8);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFE6B84E);
  static const _grey = Color(0xFF7A8499);

  Future<String?> _loadCode() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    final db = FirebaseFirestore.instance;
    final profileRef = db.collection(collection).doc(uid);
    final snapshot = await profileRef.get();
    final profile = snapshot.data() ?? <String, dynamic>{};
    final existing = profile[codeField] as String? ??
        (legacyCodeField == null ? null : profile[legacyCodeField] as String?);
    if (existing != null && existing.isNotEmpty) {
      final qrSnapshot = await db.collection('qr_codes').doc(existing).get();
      final qrData = qrSnapshot.data();
      if (qrData?[targetField] == uid) return existing;
    }

    final code = db.collection('qr_codes').doc().id;
    final batch = db.batch();
    batch.set(profileRef, {codeField: code}, SetOptions(merge: true));
    batch.set(db.collection('qr_codes').doc(code), {
      targetField: uid,
      'target_type': targetType,
    });
    await batch.commit();
    return code;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: Text(
          title,
          style: GoogleFonts.montserrat(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        backgroundColor: _navy,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<String?>(
        future: _loadCode(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _gold),
            );
          }
          if (snapshot.hasError) {
            return _message('Impossibile caricare il QR code');
          }
          final code = snapshot.data;
          if (code == null || code.isEmpty) {
            return _message('QR code non disponibile');
          }
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(
                    'Mostra questo codice per essere scansionato',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.montserrat(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: _navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Il codice identifica in modo univoco il tuo profilo.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.montserrat(
                      fontSize: 12,
                      color: _grey,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x140B1A3A),
                          blurRadius: 18,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: QrImageView(
                      data: code,
                      size: 260,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: _navy,
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: _navy,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    code,
                    style: GoogleFonts.montserrat(
                      fontSize: 11,
                      color: _grey,
                      letterSpacing: 1,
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

  Widget _message(String message) {
    return Center(
      child: Text(
        message,
        style: GoogleFonts.montserrat(color: _grey),
      ),
    );
  }
}
