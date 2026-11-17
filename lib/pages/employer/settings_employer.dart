import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../widgets/logout_widget.dart';
import '../../widgets/my_qr_code_page.dart';

class SettingsEmployer extends StatelessWidget {
  const SettingsEmployer({super.key});

  static const _bg = Color(0xFFF4F5F8);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFE6B84E);
  static const _grey = Color(0xFF7A8499);
  static const _line = Color(0xFFE3E6EE);
  static const _red = Color(0xFFD33A3A);

  Widget _logo() {
    final base = GoogleFonts.montserrat(
      fontSize: 26,
      fontWeight: FontWeight.w800,
      color: Colors.white,
      height: 1,
    );
    return RichText(
      text: TextSpan(
        style: base,
        children: [
          const TextSpan(text: 'R'),
          TextSpan(text: '8', style: base.copyWith(color: _gold)),
          const TextSpan(text: 'ed'),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      width: double.infinity,
      color: _navy,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const Spacer(),
                _logo(),
              ],
            ),
            const SizedBox(height: 22),
            Text(
              'Impostazioni',
              style: GoogleFonts.montserrat(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(
        title,
        style: GoogleFonts.montserrat(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: _navy,
        ),
      ),
    );
  }

  Widget _row({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
    Color? color,
  }) {
    final tint = color ?? _navy;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, color: tint, size: 20),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.montserrat(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: tint,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: _grey,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _group(List<Widget> rows) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0B1A3A),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i != rows.length - 1)
              const Divider(height: 1, indent: 52, color: _line),
          ],
        ],
      ),
    );
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final confirmController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Elimina account',
          style: GoogleFonts.montserrat(fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Questa azione è irreversibile. Verranno eliminati:',
              style: GoogleFonts.montserrat(fontSize: 13),
            ),
            const SizedBox(height: 8),
            ...[
              'Il tuo profilo azienda e QR code',
              'Tutti i job pubblicati e candidati',
              'Ingaggi, chat e notifiche',
              'L\'account Firebase Authentication',
            ].map(
                  (s) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• $s',
                  style: GoogleFonts.montserrat(fontSize: 13, color: _grey),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Scrivi "ELIMINA" per confermare:',
              style: GoogleFonts.montserrat(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextField(
              controller: confirmController,
              decoration: InputDecoration(
                hintText: 'ELIMINA',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annulla'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(
              ctx,
              confirmController.text.trim() == 'ELIMINA',
            ),
            child: const Text('Elimina definitivamente'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw Exception('Utente non autenticato');

      final db = FirebaseFirestore.instance;
      final batch = db.batch();

      final jobsSnap = await db
          .collection('jobs')
          .where('employer_id', isEqualTo: uid)
          .get();
      for (final jobDoc in jobsSnap.docs) {
        final jobId = jobDoc.id;
        batch.delete(jobDoc.reference);

        final matchesSnap = await db
            .collection('job_matches')
            .where('job_id', isEqualTo: jobId)
            .get();
        for (final doc in matchesSnap.docs) {
          batch.delete(doc.reference);
        }

        final proposalsSnap = await db
            .collection('proposals')
            .where('job_id', isEqualTo: jobId)
            .get();
        for (final doc in proposalsSnap.docs) {
          batch.delete(doc.reference);
        }

        final engagementsSnap = await db
            .collection('engagements')
            .where('job_id', isEqualTo: jobId)
            .get();
        for (final doc in engagementsSnap.docs) {
          batch.delete(doc.reference);
        }
      }

      batch.delete(db.collection('employers').doc(uid));
      batch.delete(db.collection('users').doc(uid));

      await batch.commit();
      await FirebaseFunctions.instance.httpsCallable('deleteAccount').call();

      navigator.pushNamedAndRemoveUntil('/', (route) => false);
    } catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text('Errore: $e'), backgroundColor: _red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _bg,
      child: Column(
        children: [
          _header(context),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  _sectionTitle('Dati personali'),
                  _group([
                    _row(
                      icon: Icons.qr_code_rounded,
                      label: 'QR code personale',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MyQrCodePage(
                            collection: 'employers',
                            title: 'QR code personale',
                            codeField: 'personal_qr_code',
                            targetField: 'employer_id',
                          ),
                        ),
                      ),
                    ),
                    _row(
                      icon: Icons.business_rounded,
                      label: 'QR code aziendale',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MyQrCodePage(
                            collection: 'employers',
                            title: 'QR code aziendale',
                            codeField: 'company_qr_code',
                            targetField: 'employer_id',
                            legacyCodeField: 'qr_code',
                          ),
                        ),
                      ),
                    ),
                    _row(
                      icon: Icons.phone_outlined,
                      label: 'Dati di contatto',
                    ),
                    _row(
                      icon: Icons.home_outlined,
                      label: 'Indirizzo e residenza',
                    ),
                    _row(
                      icon: Icons.description_outlined,
                      label: 'Documenti',
                    ),
                  ]),
                  _sectionTitle('Sicurezza e password'),
                  _group([
                    _row(
                      icon: Icons.lock_outline_rounded,
                      label: 'Reimposta Password',
                    ),
                  ]),
                  _sectionTitle('Notifiche'),
                  _group([
                    _row(
                      icon: Icons.notifications_none_rounded,
                      label: 'Preferenze notifiche',
                    ),
                    _row(
                      icon: Icons.mail_outline_rounded,
                      label: 'Notifiche via email',
                    ),
                  ]),
                  _sectionTitle('Privacy'),
                  _group([
                    _row(
                      icon: Icons.visibility_outlined,
                      label: 'Gestione privacy',
                    ),
                    _row(
                      icon: Icons.shield_outlined,
                      label: 'Dati e consenso',
                    ),
                  ]),
                  const SizedBox(height: 18),
                  _group([
                    const LogoutWidget(rowStyle: true),
                    _row(
                      icon: Icons.delete_outline_rounded,
                      label: 'Elimina account',
                      color: _red,
                      onTap: () => _deleteAccount(context),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}