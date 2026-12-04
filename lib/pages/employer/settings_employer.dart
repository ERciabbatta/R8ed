import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/contacts_details.dart';
import 'package:r8ed/pages/documents_page.dart';
import 'package:r8ed/pages/privacy_policy.dart';
import 'package:r8ed/pages/reset_password.dart';
import 'package:r8ed/pages/terms_and_condition.dart';
import '../../widgets/logout_widget.dart';
import '../../widgets/my_qr_code_page.dart';

class SettingsEmployer extends StatelessWidget {
  const SettingsEmployer({super.key});

  static const _bg = Color(0xFFEFF2F9);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFFFB800);
  static const _grey = Color(0xFF6B7385);
  static const _line = Color(0xFFD5D9E4);
  static const _muted = Color(0xFFB4BED3);
  static const _border = Color(0xFF9AA0B5);
  static const _chip = Color(0xFFE3E6EE);
  static const _red = Color(0xFFD64545);

  Widget _logo() {
    final base = GoogleFonts.montserrat(
      fontSize: 38,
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
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 24, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.chevron_left_rounded,
                    color: _muted,
                    size: 34,
                  ),
                ),
                const Spacer(),
                _logo(),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 16, top: 4),
              child: Text(
                'Impostazioni',
                style: GoogleFonts.montserrat(
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
      child: Text(
        title,
        style: GoogleFonts.montserrat(
          fontSize: 19,
          fontWeight: FontWeight.w800,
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
          padding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 15,
          ),
          child: Row(
            children: [
              Icon(icon, color: tint, size: 24),
              const SizedBox(width: 18),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.montserrat(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w500,
                    color: tint,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: _navy,
                size: 24,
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
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140B1A3A),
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
              const Divider(
                height: 1,
                indent: 60,
                endIndent: 18,
                color: _line,
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final confirmController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          'Elimina account',
          style: GoogleFonts.montserrat(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: _navy,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Questa azione è irreversibile. Verranno eliminati:',
              style: GoogleFonts.montserrat(
                fontSize: 13,
                color: _navy,
              ),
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
                  style: GoogleFonts.montserrat(
                    fontSize: 13,
                    color: _grey,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Scrivi "ELIMINA" per confermare:',
              style: GoogleFonts.montserrat(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _navy,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: confirmController,
              autocorrect: false,
              decoration: InputDecoration(
                hintText: 'ELIMINA',
                filled: true,
                fillColor: _chip,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Annulla',
              style: GoogleFonts.montserrat(color: _grey),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(
              ctx,
              confirmController.text.trim() == 'ELIMINA',
            ),
            child: Text(
              'Elimina definitivamente',
              style: GoogleFonts.montserrat(
                fontWeight: FontWeight.w800,
                color: _red,
              ),
            ),
          ),
        ],
      ),
    );

    confirmController.dispose();

    if (confirmed != true) return;

    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    Object? deletionError;
    Object? signOutError;

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        throw Exception('Utente non autenticato');
      }

      await FirebaseFunctions.instance
          .httpsCallable('deleteAccount')
          .call();
    } catch (e) {
      deletionError = e;
    }

    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      signOutError = e;
    }

    if (!context.mounted) return;
    navigator.pushNamedAndRemoveUntil('/', (route) => false);
    if (deletionError != null || signOutError != null) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(
            deletionError != null
                ? 'Eliminazione non riuscita: $deletionError'
                : 'Impossibile chiudere la sessione: $signOutError',
          ),
          backgroundColor: _red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: Column(
        children: [
          _header(context),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(32),
                ),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(32),
                ),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: [
                    _sectionTitle('Dati personali'),
                    _group([
                      _row(
                        icon: Icons.qr_code_2_rounded,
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
                        icon: Icons.phone_rounded,
                        label: 'Dati di contatto',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ContactDetailsPage(),
                          ),
                        ),
                      ),
                      _row(
                        icon: Icons.description_rounded,
                        label: 'Documenti',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DocumentsPage(isWorker: false),
                          ),
                        ),
                      ),
                    ]),
                    _sectionTitle('Sicurezza e password'),
                    _group([
                      _row(
                        icon: Icons.lock_rounded,
                        label: 'Reimposta Password',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ResetPassword(),
                          ),
                        ),
                      ),
                    ]),
                    _sectionTitle('Notifiche'),
                    _group([
                      _row(
                        icon: Icons.notifications_rounded,
                        label: 'Preferenze notifiche',
                      ),
                    ]),
                    _sectionTitle('Privacy'),
                    _group([
                      _row(
                        icon: Icons.visibility_rounded,
                        label: 'Gestione privacy',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PrivacyPolicy(),
                          ),
                        ),
                      ),
                      _row(
                        icon: Icons.shield_rounded,
                        label: 'Termini e Condizioni',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const TermsAndCondition(),
                          ),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 24),
                    _group([
                      const LogoutWidget(rowStyle: true),
                      _row(
                        icon: Icons.delete_rounded,
                        label: 'Elimina account',
                        color: _red,
                        onTap: () => _deleteAccount(context),
                      ),
                    ]),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
